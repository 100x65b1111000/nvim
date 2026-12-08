--- Custom lazy-loading wrapper around Neovim's built-in `vim.pack`.
local M = {}

local api = vim.api
local uv = vim.uv

---@class PackPluginSpec
---@field [1]? string Repo shorthand ("owner/repo") or full git URL
---@field src? string Repo shorthand ("owner/repo") or full git URL
---@field name? string Explicit plugin directory name
---@field version? string|vim.VersionRange Git branch/tag/commit or semver range
---@field enabled? boolean|fun():boolean Whether plugin is active in vim.pack (default true)
---@field cond? boolean|fun():boolean Whether plugin should load in this session (default true)
---@field lazy? boolean Force lazy/eager loading (default: true when triggers are set, else false)
---@field priority? number Load order for eager plugins; higher loads first (default 50)
---@field dependencies? (string|PackPluginSpec)[] Plugins loaded before this plugin
---@field event? string|table|(string|table)[] Autocmd event(s) or "VeryLazy"
---@field ft? string|string[] FileType pattern(s)
---@field cmd? string|string[] User command(s) triggering load
---@field keys? (string|table)[] Keymap spec(s) triggering load
---@field colorscheme? string|string[] Colorscheme pattern(s) triggering load via ColorSchemePre
---@field main? string Lua module name used when auto-calling setup(opts)
---@field opts? table|fun(plugin: table):table Options passed to config or setup()
---@field config? boolean|fun(plugin: table, opts: table) Setup function or true for require(main).setup(opts)
---@field init? fun(plugin: table) Startup hook run before loading triggers attach
---@field build? string|fun(ev: table) PackChanged install/update hook (shell cmd, ":ExCmd", or fn)

---@type table<string, table>
M.plugins = {}
---@type string[]
M.order = {}

local lazy_group = api.nvim_create_augroup("core_pack_lazy", { clear = true })
local build_group = api.nvim_create_augroup("core_pack_build", { clear = true })
local commands_registered = false

---@param val any
---@param default boolean
---@return boolean
local function eval_bool(val, default)
	if val == nil then
		return default
	end
	if type(val) == "function" then
		return val() == true
	end
	return val == true
end

---@param val any
---@return table
local function to_list(val)
	if val == nil then
		return {}
	end
	if type(val) == "table" and vim.islist(val) then
		return val
	end
	return { val }
end

---@param src string
---@return string
local function normalize_src(src)
	if src:find("://", 1, true) or src:match("^[/.~]") or src:match("^(file:|git@|ssh:|gh:|cb:)") then
		return src
	end
	return "https://github.com/" .. src
end

---@param spec table
---@return string
local function resolve_name(spec)
	local src = spec.src or spec[1]
	local raw = spec.name or (src and src:gsub("%.git$", "")) or ""
	local name = raw:match("[^/]+$") or ""
	assert(name ~= "", "core.pack: plugin spec requires `src`/`[1]` or `name`")
	return name
end

---@param name string
---@return string
local function derive_main(name)
	return (name:gsub("%.nvim$", ""):gsub("%-nvim$", ""):gsub("%.lua$", ""))
end

local SPEC_FIELDS = {
	"src",
	"name",
	"version",
	"enabled",
	"cond",
	"lazy",
	"priority",
	"dependencies",
	"event",
	"ft",
	"cmd",
	"keys",
	"colorscheme",
	"main",
	"opts",
	"config",
	"init",
	"build",
}

---@param raw string|table
---@param default_lazy? boolean
---@return table
local function normalize_spec(raw, default_lazy)
	local tbl = type(raw) == "string" and { src = raw } or vim.deepcopy(raw)
	tbl.src = tbl.src or tbl[1]
	if tbl.src then
		tbl.src = normalize_src(tbl.src)
	end

	local name = resolve_name(tbl)
	local deps = {}
	for _, dep in ipairs(to_list(tbl.dependencies)) do
		deps[#deps + 1] = dep
	end

	local spec = {
		name = name,
		src = tbl.src,
		version = tbl.version,
		enabled = tbl.enabled,
		cond = tbl.cond,
		lazy = tbl.lazy,
		priority = tbl.priority or 50,
		dependencies = deps,
		event = to_list(tbl.event),
		ft = to_list(tbl.ft),
		cmd = to_list(tbl.cmd),
		keys = to_list(tbl.keys),
		colorscheme = to_list(tbl.colorscheme),
		main = tbl.main,
		opts = tbl.opts,
		config = tbl.config,
		init = tbl.init,
		build = tbl.build,
		_default_lazy = default_lazy,
		_autocmds = {},
		_cmds = {},
		_stub_keys = {},
		_triggers = {},
	}
	return spec
end

---@param existing table
---@param incoming table
local function merge_spec(existing, incoming)
	for _, field in ipairs(SPEC_FIELDS) do
		local val = incoming[field]
		if type(val) == "table" and vim.islist(val) then
			if #val > 0 then
				existing[field] = val
			end
		elseif val ~= nil then
			existing[field] = val
		end
	end
	if incoming._default_lazy == false then
		existing._default_lazy = false
	end
end

---@param raw string|table
---@param default_lazy? boolean
---@return string
local function register_spec(raw, default_lazy)
	local spec = normalize_spec(raw, default_lazy)
	local prev = M.plugins[spec.name]
	if prev then
		merge_spec(prev, spec)
	else
		M.plugins[spec.name] = spec
		M.order[#M.order + 1] = spec.name
	end

	local resolved_deps = {}
	for _, dep in ipairs(spec.dependencies) do
		if type(dep) == "table" or (type(dep) == "string" and dep:find("/", 1, true)) then
			resolved_deps[#resolved_deps + 1] = register_spec(dep, true)
		else
			resolved_deps[#resolved_deps + 1] = dep
		end
	end
	M.plugins[spec.name].dependencies = resolved_deps
	return spec.name
end

---@param item any
---@param out table[]
local function flatten_input(item, out)
	if not item then
		return
	end
	if type(item) == "string" then
		if item:find("/", 1, true) or item:find("://", 1, true) then
			out[#out + 1] = item
		else
			local dir = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", (item:gsub("%.", "/")))
			local files = {}
			for fname, ftype in vim.fs.dir(dir) do
				if ftype == "file" and fname:sub(-4) == ".lua" then
					files[#files + 1] = fname:sub(1, -5)
				end
			end
			table.sort(files)
			for _, stem in ipairs(files) do
				flatten_input(require(item .. "." .. stem), out)
			end
		end
		return
	end

	if type(item) ~= "table" then
		return
	end

	if item.import then
		flatten_input(item.import, out)
		return
	end

	if item.src or item.name or type(item[1]) == "string" then
		out[#out + 1] = item
		return
	end

	if vim.islist(item) then
		for _, sub in ipairs(item) do
			flatten_input(sub, out)
		end
	end
end

---@param p table
local function cleanup_triggers(p)
	for _, id in ipairs(p._autocmds) do
		pcall(api.nvim_del_autocmd, id)
	end
	p._autocmds = {}

	for _, cmd_name in ipairs(p._cmds) do
		pcall(api.nvim_del_user_command, cmd_name)
	end
	p._cmds = {}

	for _, km in ipairs(p._stub_keys) do
		pcall(vim.keymap.del, km[1], km[2])
	end
	p._stub_keys = {}
end

--- Add a registered plugin to `runtimepath` and source its `plugin/` + `after/plugin/`
--- scripts without invoking its `config` / `setup()`.
---@param name string
---@return boolean
function M.packadd(name)
	local p = M.plugins[name]
	if not p or not p.installed or p.packadded then
		return p ~= nil and p.packadded == true
	end
	p.packadded = true

	vim.cmd.packadd({ vim.fn.escape(name, " "), magic = { file = false } })
	if vim.v.vim_did_enter == 1 and p.path then
		local after_paths = vim.fn.glob(p.path .. "/after/plugin/**/*.{vim,lua}", false, true)
		for _, path in ipairs(after_paths) do
			vim.cmd.source({ path, magic = { file = false } })
		end
	end
	return true
end

--- Load a registered plugin (dependencies first), run its `config`/`setup(opts)`.
---@param name string
---@param trigger? string
---@return boolean
function M.load(name, trigger)
	local p = M.plugins[name]
	if not p then
		vim.notify(("core.pack: unknown plugin '%s'"):format(name), vim.log.levels.WARN)
		return false
	end
	if p.loaded or p.loading or not p.active then
		return p.loaded == true
	end
	if not p.installed then
		return false
	end

	p.loading = true
	cleanup_triggers(p)

	local t0 = uv.hrtime()
	for _, dep in ipairs(p.dependencies) do
		M.load(dep, "dependency of " .. name)
	end

	local ok, err = xpcall(function()
		M.packadd(name)

		local opts = type(p.opts) == "function" and p.opts(p) or p.opts
		if type(p.config) == "function" then
			p.config(p, opts or {})
		elseif p.config == true or p.opts ~= nil then
			local mod = p.main or derive_main(name)
			require(mod).setup(opts or {})
		end
	end, debug.traceback)

	p.loading = false
	if not ok then
		p.err = err
		vim.notify(("core.pack: failed loading %s:\n%s"):format(name, err), vim.log.levels.ERROR)
		return false
	end

	p.loaded = true
	p.load_ms = (uv.hrtime() - t0) / 1e6
	p.loaded_by = trigger or "manual"
	return true
end

---@param p table
local function attach_events(p)
	for _, ev_spec in ipairs(p.event) do
		if ev_spec == "VeryLazy" then
			p._triggers[#p._triggers + 1] = "event:VeryLazy"
			p._autocmds[#p._autocmds + 1] = api.nvim_create_autocmd("UIEnter", {
				group = lazy_group,
				once = true,
				callback = function()
					vim.schedule(function()
						M.load(p.name, "VeryLazy")
					end)
				end,
			})
		else
			local ev_name, pat
			if type(ev_spec) == "table" then
				ev_name = ev_spec.event or ev_spec[1]
				pat = ev_spec.pattern
			elseif type(ev_spec) == "string" then
				local first, rest = ev_spec:match("^(%S+)%s+(.+)$")
				ev_name = first or ev_spec
				pat = rest
			end
			if ev_name then
				p._triggers[#p._triggers + 1] = "event:"
					.. (type(ev_name) == "table" and table.concat(ev_name, ",") or ev_name)
				p._autocmds[#p._autocmds + 1] = api.nvim_create_autocmd(ev_name, {
					group = lazy_group,
					pattern = pat,
					once = true,
					callback = function()
						M.load(p.name, "event:" .. tostring(ev_name))
					end,
				})
			end
		end
	end
end

---@param p table
local function attach_ft(p)
	if #p.ft == 0 then
		return
	end
	p._triggers[#p._triggers + 1] = "ft:" .. table.concat(p.ft, ",")
	p._autocmds[#p._autocmds + 1] = api.nvim_create_autocmd("FileType", {
		group = lazy_group,
		pattern = p.ft,
		once = true,
		callback = function(ev)
			M.load(p.name, "ft:" .. (ev.match or ""))
			if api.nvim_buf_is_valid(ev.buf) then
				pcall(api.nvim_exec_autocmds, "FileType", { buffer = ev.buf, modeline = false })
			end
		end,
	})
end

---@param p table
local function attach_colorscheme(p)
	if #p.colorscheme == 0 then
		return
	end
	p._triggers[#p._triggers + 1] = "colorscheme:" .. table.concat(p.colorscheme, ",")
	p._autocmds[#p._autocmds + 1] = api.nvim_create_autocmd("ColorSchemePre", {
		group = lazy_group,
		pattern = p.colorscheme,
		once = true,
		callback = function(ev)
			M.load(p.name, "colorscheme:" .. (ev.match or ""))
		end,
	})
end

---@param p table
local function attach_cmds(p)
	for _, cmd_name in ipairs(p.cmd) do
		p._triggers[#p._triggers + 1] = "cmd:" .. cmd_name
		p._cmds[#p._cmds + 1] = cmd_name
		api.nvim_create_user_command(cmd_name, function(args)
			M.load(p.name, "cmd:" .. cmd_name)
			local cmd = {
				cmd = cmd_name,
				bang = args.bang,
				mods = args.smods,
				args = args.args ~= "" and args.fargs or nil,
			}
			if args.range == 1 then
				cmd.range = { args.line1 }
			elseif args.range == 2 then
				cmd.range = { args.line1, args.line2 }
			end
			vim.cmd(cmd)
		end, { nargs = "*", range = true, bang = true, desc = "Lazy-load " .. p.name })
	end
end

---@param p table
local function attach_keys(p)
	for _, k in ipairs(p.keys) do
		local spec = type(k) == "string" and { k } or k
		local lhs = spec[1]
		local rhs = spec[2]
		local mode = spec.mode or "n"
		local km_opts = {
			desc = spec.desc,
			silent = spec.silent,
			expr = spec.expr,
			remap = spec.remap,
			nowait = spec.nowait,
		}
		p._triggers[#p._triggers + 1] = "key:" .. lhs

		if rhs == nil then
			p._stub_keys[#p._stub_keys + 1] = { mode, lhs }
			vim.keymap.set(mode, lhs, function()
				M.load(p.name, "key:" .. lhs)
				local term = api.nvim_replace_termcodes(lhs, true, false, true)
				api.nvim_feedkeys(term, "m", false)
			end, km_opts)
		else
			vim.keymap.set(mode, lhs, function()
				if not p.loaded then
					M.load(p.name, "key:" .. lhs)
				end
				if type(rhs) == "function" then
					return rhs()
				end
				local term = api.nvim_replace_termcodes(rhs, true, false, true)
				api.nvim_feedkeys(term, "n", false)
			end, km_opts)
		end
	end
end

---@param name string
---@param path? string
---@param ev? table
---@return boolean
local function run_build(name, path, ev)
	local p = M.plugins[name]
	if not p or not p.build then
		return false
	end
	local build_path = path or p.path
	local ok, err = pcall(function()
		if type(p.build) == "function" then
			p.build(ev or {
				data = {
					spec = { name = name },
					path = build_path,
					kind = "build",
					active = p.packadded == true,
				},
			})
		elseif type(p.build) == "string" then
			if vim.startswith(p.build, ":") then
				M.load(name, "build")
				vim.cmd(p.build:sub(2))
			else
				local res = vim.system({ "sh", "-c", p.build }, { cwd = build_path }):wait()
				if res.code ~= 0 then
					error(res.stderr ~= "" and res.stderr or ("build exited with " .. res.code))
				end
			end
		end
	end)
	if not ok then
		vim.schedule(function()
			vim.notify(("core.pack build failed for %s: %s"):format(name, err), vim.log.levels.WARN)
		end)
	end
	return ok
end

--- Run `build` hook for one plugin (or all installed plugins with a `build` hook).
---@param name? string
---@return boolean
function M.build(name)
	if not name then
		local all_ok = true
		for _, n in ipairs(M.order) do
			local p = M.plugins[n]
			if p.installed and p.build then
				all_ok = run_build(n, p.path) and all_ok
			end
		end
		return all_ok
	end

	local p = M.plugins[name]
	if not p then
		vim.notify(("core.pack: unknown plugin '%s'"):format(name), vim.log.levels.WARN)
		return false
	end
	if not p.installed then
		vim.notify(("core.pack: plugin '%s' is not installed"):format(name), vim.log.levels.WARN)
		return false
	end
	if not p.build then
		vim.notify(("core.pack: plugin '%s' has no build hook"):format(name), vim.log.levels.INFO)
		return false
	end
	return run_build(name, p.path)
end

local function register_build_hooks()
	api.nvim_create_autocmd("PackChanged", {
		group = build_group,
		callback = function(ev)
			local name, kind = ev.data.spec.name, ev.data.kind
			if kind ~= "install" and kind ~= "update" then
				return
			end
			local p = M.plugins[name]
			if not p or not p.build then
				return
			end
			p.path = ev.data.path
			p.installed = true
			run_build(name, ev.data.path, ev)
		end,
	})
end

--- Open a floating status report of loaded vs deferred plugins.
function M.status()
	local loaded, pending, skipped = {}, {}, {}
	local total_ms = 0

	for _, name in ipairs(M.order) do
		local p = M.plugins[name]
		if p.loaded then
			local ms = p.load_ms or 0
			total_ms = total_ms + ms
			loaded[#loaded + 1] = ("  [x] %-24s %6.2f ms  (%s)"):format(name, ms, p.loaded_by or "startup")
		elseif p.active and p.installed then
			local trig = #p._triggers > 0 and table.concat(p._triggers, ", ") or "lazy/dependency"
			pending[#pending + 1] = ("  [ ] %-24s -> %s"):format(name, trig)
		else
			local reason = not p.enabled_resolved and "disabled"
				or (not p.cond_resolved and "cond=false" or "not installed")
			skipped[#skipped + 1] = ("  [-] %-24s (%s)"):format(name, reason)
		end
	end

	local lines = {
		("core.pack: %d loaded, %d deferred, %d inactive | %.2f ms"):format(#loaded, #pending, #skipped, total_ms),
		"",
		"Loaded:",
	}
	vim.list_extend(lines, #loaded > 0 and loaded or { "  (none)" })
	lines[#lines + 1] = ""
	lines[#lines + 1] = "Deferred (not on runtimepath):"
	vim.list_extend(lines, #pending > 0 and pending or { "  (none)" })
	if #skipped > 0 then
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Inactive:"
		vim.list_extend(lines, skipped)
	end

	local buf = api.nvim_create_buf(false, true)
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"

	local width = math.min(vim.o.columns - 4, 88)
	local height = math.min(vim.o.lines - 4, #lines + 1)
	local win = api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - width) / 2),
		style = "minimal",
		border = "single",
		title = " PackStatus ",
		title_pos = "center",
	})
	vim.keymap.set("n", "q", function()
		if api.nvim_win_is_valid(win) then
			api.nvim_win_close(win, true)
		end
	end, { buf = buf, nowait = true })
	vim.keymap.set("n", "<Esc>", function()
		if api.nvim_win_is_valid(win) then
			api.nvim_win_close(win, true)
		end
	end, { buf = buf, nowait = true })
end

local function register_commands()
	if commands_registered then
		return
	end
	commands_registered = true

	api.nvim_create_user_command("PackStatus", function()
		M.status()
	end, { desc = "Show core.pack plugin load status" })

	api.nvim_create_user_command("PackLoad", function(args)
		for _, name in ipairs(args.fargs) do
			M.load(name, "PackLoad")
		end
	end, {
		nargs = "+",
		desc = "Load lazy plugin(s) immediately",
		complete = function(arg_lead)
			local out = {}
			for _, name in ipairs(M.order) do
				local p = M.plugins[name]
				if p.active and not p.loaded and vim.startswith(name, arg_lead) then
					out[#out + 1] = name
				end
			end
			return out
		end,
	})

	api.nvim_create_user_command("PackUpdate", function(args)
		vim.pack.update(#args.fargs > 0 and args.fargs or nil)
	end, {
		nargs = "*",
		desc = "Update plugins via vim.pack",
		complete = function(arg_lead)
			return vim.tbl_filter(function(n)
				return vim.startswith(n, arg_lead)
			end, M.order)
		end,
	})

	api.nvim_create_user_command("PackBuild", function(args)
		if #args.fargs == 0 then
			M.build()
			return
		end
		for _, name in ipairs(args.fargs) do
			M.build(name)
		end
	end, {
		nargs = "*",
		desc = "Run build hook for plugin(s)",
		complete = function(arg_lead)
			local out = {}
			for _, name in ipairs(M.order) do
				local p = M.plugins[name]
				if p.installed and p.build and vim.startswith(name, arg_lead) then
					out[#out + 1] = name
				end
			end
			return out
		end,
	})
end

--- Register plugin specs with `vim.pack` and configure eager/lazy loading.
---@param input string|table|(string|table)[]
---@param opts? { confirm?: boolean }
function M.setup(input, opts)
	opts = opts or {}
	M.plugins = {}
	M.order = {}

	local raw_specs = {}
	flatten_input(input, raw_specs)
	for _, raw in ipairs(raw_specs) do
		register_spec(raw, nil)
	end

	local pack_specs = {}
	for _, name in ipairs(M.order) do
		local p = M.plugins[name]
		p.enabled_resolved = eval_bool(p.enabled, true)
		p.cond_resolved = p.enabled_resolved and eval_bool(p.cond, true)
		p.active = p.enabled_resolved and p.cond_resolved
		if p.enabled_resolved and p.src then
			pack_specs[#pack_specs + 1] = {
				src = p.src,
				name = p.name,
				version = p.version,
			}
		end
	end

	register_build_hooks()
	register_commands()

	if #pack_specs > 0 then
		vim.pack.add(pack_specs, {
			confirm = opts.confirm,
			load = function(data)
				local p = M.plugins[data.spec.name]
				if p then
					p.path = data.path
					p.installed = true
				end
			end,
		})
	end

	local eager = {}
	for idx, name in ipairs(M.order) do
		local p = M.plugins[name]

		if p.active and p.installed then
			if type(p.init) == "function" then
				p.init(p)
			end

			local has_triggers = #p.event > 0 or #p.ft > 0 or #p.cmd > 0 or #p.keys > 0 or #p.colorscheme > 0
			local is_lazy = p.lazy
			if is_lazy == nil then
				is_lazy = has_triggers or (p._default_lazy == true)
			end

			if is_lazy then
				attach_events(p)
				attach_ft(p)
				attach_colorscheme(p)
				attach_cmds(p)
				attach_keys(p)
			else
				eager[#eager + 1] = { name = name, priority = p.priority, idx = idx }
			end
		end
	end

	table.sort(eager, function(a, b)
		if a.priority ~= b.priority then
			return a.priority > b.priority
		end
		return a.idx < b.idx
	end)

	for _, item in ipairs(eager) do
		M.load(item.name, "startup")
	end
end

return M
