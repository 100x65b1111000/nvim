local M = {}
local states = require("ui.states")

---Retrieves effective highlight colors for a given highlight group, resolving reverse.
---@param hl_name string The name of the highlight group.
---@return vim.api.keyset.get_hl_info The highlight information.
M.get_highlight = function(hl_name)
	local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = hl_name, link = false })
	if not ok or type(hl) ~= "table" then
		return {}
	end
	if hl.reverse then
		local resolved = vim.tbl_extend("force", {}, hl)
		local fg, bg = hl.fg, hl.bg
		if hl_name ~= "Normal" and (fg == nil or bg == nil) then
			local normal = M.get_highlight("Normal")
			fg = fg or normal.fg
			bg = bg or normal.bg
		end
		resolved.fg, resolved.bg = bg, fg
		resolved.reverse = nil
		return resolved
	end
	return hl
end

---@param color integer 24-bit RGB color
---@return number luminance in [0, 1]
local function color_luminance(color)
	local r = math.floor(color / 0x10000) % 0x100
	local g = math.floor(color / 0x100) % 0x100
	local b = color % 0x100
	return (0.299 * r + 0.587 * g + 0.114 * b) / 255
end

---@param bg_int integer
---@param fg_a integer?
---@param fg_b integer?
---@param default_dark integer
---@param default_light integer
---@return integer
local function pick_contrasting_fg(bg_int, fg_a, fg_b, default_dark, default_light)
	local bg_lum = color_luminance(bg_int)
	if fg_a and fg_b then
		local best = math.abs(color_luminance(fg_a) - bg_lum) >= math.abs(color_luminance(fg_b) - bg_lum) and fg_a
			or fg_b
		if math.abs(color_luminance(best) - bg_lum) >= 0.2 then
			return best
		end
	elseif fg_a then
		if math.abs(color_luminance(fg_a) - bg_lum) >= 0.2 then
			return fg_a
		end
	end
	return bg_lum > 0.5 and default_dark or default_light
end

---Finds the index of a value in a table.
---@param tbl integer[] The table to search.
---@param n integer The value to find.
---@return integer The index of the value, or 1 if not found.
M.find_index = function(tbl, n)
	for i, v in ipairs(tbl) do
		if v == n then
			return i
		end
	end
	return 1
end

local DEFAULT_INIT_FILES = {
	["init.lua"] = true,
}

local function normalize_tail(path)
	local normalized = path ~= "/" and path:gsub("/+$", "") or path
	return normalized, vim.fn.fnamemodify(normalized, ":t")
end

---Returns a set of tail filenames that appear more than once in `paths`.
---@param paths string[]
---@return table<string, boolean>
M.find_duplicate_names = function(paths)
	local seen = {}
	local duplicates = {}
	for _, path in ipairs(paths) do
		if path ~= "" then
			local _, short = normalize_tail(path)
			if short ~= "" then
				if seen[short] then
					duplicates[short] = true
				else
					seen[short] = true
				end
			end
		end
	end
	return duplicates
end

---Formats a file path into a short tab label, adding the parent directory for init or duplicate filenames.
---@param path string
---@param duplicates? table<string, boolean>
---@param init_files? table<string, boolean>
---@return string
M.format_short_name = function(path, duplicates, init_files)
	if path == "" then
		return ""
	end
	local normalized, short = normalize_tail(path)
	if short == "" then
		return normalized
	end
	local init_set = init_files or DEFAULT_INIT_FILES
	if init_set[short] or (duplicates and duplicates[short]) then
		return string.format("%s/%s", vim.fn.fnamemodify(normalized, ":h:t"), short)
	end
	return short
end

--------------------------------------------------------------------------------
-- Color Space Conversion Helpers
--------------------------------------------------------------------------------

--- Converts RGB color values to HSL.
-- @local
-- @param r integer Red component (0-255).
-- @param g integer Green component (0-255).
-- @param b integer Blue component (0-255).
-- @return number Hue (0-360), Saturation (0-1), Lightness (0-1).
local function rgb_to_hsl(r, g, b)
	r, g, b = r / 255, g / 255, b / 255
	local max, min = math.max(r, g, b), math.min(r, g, b)
	local h, s, l

	l = (max + min) / 2

	if max == min then
		h, s = 0, 0 -- achromatic (grayscale)
	else
		local d = max - min
		s = l > 0.5 and d / (2 - max - min) or d / (max + min)
		if max == r then
			h = (g - b) / d + (g < b and 6 or 0)
		elseif max == g then
			h = (b - r) / d + 2
		else -- max == b
			h = (r - g) / d + 4
		end
		h = h * 60
	end

	return h, s, l
end

--- Converts HSL color values to RGB.
-- @local
-- @param h number Hue (0-360).
-- @param s number Saturation (0-1).
-- @param l number Lightness (0-1).
-- @return integer Red, Green, and Blue components (0-255).
local function hsl_to_rgb(h, s, l)
	local r, g, b

	if s == 0 then
		r, g, b = l, l, l -- achromatic
	else
		local function hue_to_rgb(p, q, t)
			if t < 0 then
				t = t + 1
			end
			if t > 1 then
				t = t - 1
			end
			if t < 1 / 6 then
				return p + (q - p) * 6 * t
			end
			if t < 1 / 2 then
				return q
			end
			if t < 2 / 3 then
				return p + (q - p) * (2 / 3 - t) * 6
			end
			return p
		end

		local q = l < 0.5 and l * (1 + s) or l + s - l * s
		local p = 2 * l - q
		h = h / 360
		r = hue_to_rgb(p, q, h + 1 / 3)
		g = hue_to_rgb(p, q, h)
		b = hue_to_rgb(p, q, h - 1 / 3)
	end

	-- Round to nearest integer
	return math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
end

--------------------------------------------------------------------------------
-- Core Logic
--------------------------------------------------------------------------------

--- Alters the lightness of a hex color string by a given percentage.
-- @local
-- @param hex string The hex color string (e.g., "#rrggbb", "#rgb", "#rrggbbaa").
-- @param percentage number The percentage to alter the lightness by.
-- @return string|nil The altered hex color string, or nil if an error occurred.
-- @return string|nil An error message if the input was invalid.
local function alter_hex(hex, brightness, saturation)
	-- 1. --- Input Validation ---
	if type(hex) ~= "string" or type(brightness) ~= "number" then
		return nil, "Invalid argument types: expected (string, number)."
	end

	-- 2. --- Parsing and Normalization ---
	local clean_hex = hex:gsub("#", "")
	local len = #clean_hex
	local r_hex, g_hex, b_hex, a_hex

	if len == 3 then -- Shorthand hex: #rgb -> #rrggbb
		r_hex, g_hex, b_hex = clean_hex:sub(1, 1):rep(2), clean_hex:sub(2, 2):rep(2), clean_hex:sub(3, 3):rep(2)
	elseif len == 4 then -- Shorthand hex with alpha: #rgba -> #rrggbbaa
		r_hex, g_hex, b_hex, a_hex =
			clean_hex:sub(1, 1):rep(2),
			clean_hex:sub(2, 2):rep(2),
			clean_hex:sub(3, 3):rep(2),
			clean_hex:sub(4, 4):rep(2)
	elseif len == 6 then -- Standard hex: #rrggbb
		r_hex, g_hex, b_hex = clean_hex:sub(1, 2), clean_hex:sub(3, 4), clean_hex:sub(5, 6)
	elseif len == 8 then -- Standard hex with alpha: #rrggbbaa
		r_hex, g_hex, b_hex, a_hex = clean_hex:sub(1, 2), clean_hex:sub(3, 4), clean_hex:sub(5, 6), clean_hex:sub(7, 8)
	else
		error("Invalid hex string format. Must be 3, 4, 6, or 8 characters (excluding '#').")
	end

	local r, g, b = tonumber(r_hex, 16), tonumber(g_hex, 16), tonumber(b_hex, 16)
	if not (r and g and b) then
		error("Invalid characters found in hex string.")
	end

	-- 3. --- Color Alteration via HSL ---
	-- Convert to HSL, modify lightness, and convert back to RGB.
	local h, s, l = rgb_to_hsl(r, g, b)

	-- Adjust lightness by the percentage.
	if brightness and brightness > 0 then
		l = l + (1 - l) * (brightness / 100)
	else
		l = l + l * (brightness / 100)
	end

	if saturation then
		if saturation > 0 then
			s = s + (1 - s) * (saturation / 100)
		else
			s = s + s * (saturation / 100)
		end
		s = math.max(0, math.min(1, s))
	end

	l = math.max(0, math.min(1, l)) -- Clamp lightness between 0 and 1.

	local new_r, new_g, new_b = hsl_to_rgb(h, s, l)

	-- 4. --- Reformatting ---
	if a_hex then
		return string.format("#%02x%02x%02x%s", new_r, new_g, new_b, a_hex)
	else
		return string.format("#%02x%02x%02x", new_r, new_g, new_b)
	end
end

--------------------------------------------------------------------------------
-- Public API
--------------------------------------------------------------------------------

--- Darkens a hex color by a given percentage.
---@param hex string The hex color string (e.g., "#rrggbb").
---@param percentage number The percentage to darken by (0-100).
---@return string|nil The darkened hex color string, or nil on error.
---@return string|nil An error message if the input was invalid.
M.darken = function(hex, percentage)
	return alter_hex(hex, -math.abs(percentage))
end

--- Lightens a hex color by a given percentage.
---@param hex string The hex color string (e.g., "#rrggbb").
---@param percentage number The percentage to lighten by (0-100).
---@return string|nil The lightened hex color string, or nil on error.
---@return string|nil An error message if the input was invalid.
M.lighten = function(hex, percentage)
	return alter_hex(hex, math.abs(percentage))
end

--- Alters the color of a hex string by a given percentage.
-- A positive `val` lightens the color, a negative `val` darkens it.
---@param hex string The hex color string (e.g., "#rrggbb").
---@param brightness integer The percentage to alter the color by.
---@return string|nil The altered hex color string, or nil on error.
---@return string|nil An error message if the input was invalid.
M.alter_hex_color = function(hex, brightness, saturation)
	return alter_hex(hex, brightness, saturation)
end
---Generates a highlight group.
---@param source_fg string The source highlight group for fg.
---@param source_bg string The source highlight group for bg.
---@param opts table Additional highlight options.
---@param brightness_bg integer Brightness value.
---@param brightness_fg integer Brightness value.
---@param prefix? string The hl_group name's prefix
---@param suffix? string The hl_group name's suffix
---@param new_name? string The new highlight group name.
---@param extra_opts? {use_fg_for_bg?: boolean, use_bg_for_fg?: boolean, saturation_bg?: number, saturation_fg?: number} Extra opts for misc purposes
---@return string The name of the generated highlight group.
M.generate_highlight = function(
	source_fg,
	source_bg,
	opts,
	brightness_bg,
	brightness_fg,
	prefix,
	suffix,
	new_name,
	extra_opts
)
	if new_name and states.cache.highlights[new_name] then
		return new_name
	end
	opts = opts or {}
	local source_hl_fg_info = M.get_highlight(source_fg)
	local source_hl_bg_info = M.get_highlight(source_bg)
	local source_hl_fg = (extra_opts and extra_opts.use_bg_for_fg and source_hl_fg_info.bg) or source_hl_fg_info.fg
	local source_hl_bg = (extra_opts and extra_opts.use_fg_for_bg and source_hl_bg_info.fg) or source_hl_bg_info.bg
	local fallback_hl = M.get_highlight("Normal")
	local default_dark = 0x1c1c1c
	local default_light = 0xdcd7ba
	local default_bg = vim.o.background == "light" and 0xe4e4e4 or 0x1e1e2e
	local bg_int = source_hl_bg or fallback_hl.bg or default_bg
	local fg_int = source_hl_fg
		or pick_contrasting_fg(bg_int, fallback_hl.fg, fallback_hl.bg, default_dark, default_light)

	-- Darken light backgrounds instead of washing them out toward white
	local bg_lum = color_luminance(bg_int)
	local effective_brightness_bg = brightness_bg
	if bg_lum > 0.5 and brightness_bg > 0 then
		effective_brightness_bg = -brightness_bg
	end

	-- Lighten dark foregrounds on light backgrounds when dimming instead of darkening them further
	local effective_brightness_fg = brightness_fg
	if bg_lum > 0.5 and brightness_fg < 0 and color_luminance(fg_int) < bg_lum then
		effective_brightness_fg = -brightness_fg
	end

	local fg = "#" .. string.format("%06x", fg_int)
	local bg = "#" .. string.format("%06x", bg_int)

	local sat_bg = extra_opts and extra_opts.saturation_bg or nil
	local sat_fg = math.floor(effective_brightness_fg * 1.75) + (extra_opts and extra_opts.saturation_fg or 0)
	bg = M.alter_hex_color(bg, effective_brightness_bg, sat_bg)
	fg = M.alter_hex_color(fg, effective_brightness_fg, sat_fg)
	if not (extra_opts and extra_opts.use_bg_for_fg) then
		local final_bg_int = tonumber(bg:sub(2), 16) or bg_int
		local final_bg_lum = color_luminance(final_bg_int)
		local final_fg_int = tonumber(fg:sub(2), 16) or fg_int
		if math.abs(color_luminance(final_fg_int) - final_bg_lum) < 0.18 then
			local adjusted = M.alter_hex_color(fg, final_bg_lum > 0.5 and -45 or 45)
			local adj_int = adjusted and tonumber(adjusted:sub(2), 16)
			if adj_int and math.abs(color_luminance(adj_int) - final_bg_lum) >= 0.18 then
				fg = adjusted
			else
				fg = string.format("#%06x", final_bg_lum > 0.5 and default_dark or default_light)
			end
		end
	end
	suffix = suffix or ""
	prefix = prefix or ""
	local hl_opts = vim.tbl_extend("force", { fg = fg, bg = bg, reverse = false }, opts)
	local hl_group = new_name or prefix .. (source_fg or source_bg) .. suffix
	if not states.cache.highlights[hl_group] then
		vim.api.nvim_set_hl(0, hl_group, hl_opts)
		states.cache.highlights[hl_group] = true
	end
	return hl_group
end

local TAB_STATE_SPECS = {
	[states.tabline_states.BufferStates.ACTIVE] = { "Active", 10, 0 },
	[states.tabline_states.BufferStates.INACTIVE] = { "Inactive", 5, -25, { saturation_bg = -10, saturation_fg = -10 } },
	[states.tabline_states.BufferStates.NONE] = { "None", 0, -25 },
	[states.tabline_states.BufferStates.MISC] = { "None", 6, 0, { saturation_bg = -10, saturation_fg = -10 } },
	[states.tabline_states.BufferStates.HOVER] = { "Hover", 12, 0 },
}

---Generates a highlight group for tabline/winbar items from a BufferStates value.
---@param source_fg string
---@param state integer
---@param opts? table
---@param prefix? string
---@param new_name? string
---@param extra_opts? table
---@param suffix_to_new_name? boolean When true, appends state suffix to `new_name`.
---@return string
M.generate_tab_highlight = function(source_fg, state, opts, prefix, new_name, extra_opts, suffix_to_new_name)
	local spec = TAB_STATE_SPECS[state]
	local suffix, brightness_bg, brightness_fg, state_extra = spec[1], spec[2], spec[3], spec[4]
	if new_name and suffix_to_new_name then
		new_name = new_name .. suffix
	end
	if new_name and states.cache.highlights[new_name] then
		return new_name
	end
	if state_extra then
		extra_opts = vim.tbl_extend("force", extra_opts or {}, state_extra)
	end
	return M.generate_highlight(
		source_fg,
		"TabLineFill",
		opts,
		brightness_bg,
		brightness_fg,
		prefix,
		suffix,
		new_name,
		extra_opts
	)
end

---@return boolean
M.has_mouse_moved = function()
	return states.hover.has_mouse_moved
end

---Registers a shared `<MouseMove>` callback and enables `mousemoveevent`.
---@param name string
---@param callback fun(pos: vim.fn.getmousepos.ret)
M.register_hover_handler = function(name, callback)
	states.hover.handlers[name] = callback
	vim.o.mousemoveevent = true
	if states.hover.ns then
		return
	end
	local mousemove = vim.keycode("<MouseMove>")
	states.hover.ns = vim.api.nvim_create_namespace("CustomUIHover")
	vim.on_key(function(key, typed)
		if key ~= mousemove and typed ~= mousemove then
			return
		end
		states.hover.has_mouse_moved = true
		local pos = vim.fn.getmousepos()
		for _, cb in pairs(states.hover.handlers) do
			cb(pos)
		end
		return ""
	end, states.hover.ns)
end

---Unregisters a `<MouseMove>` callback and tears down `vim.on_key` when idle.
---@param name string
M.unregister_hover_handler = function(name)
	states.hover.handlers[name] = nil
	if next(states.hover.handlers) == nil and states.hover.ns then
		vim.on_key(nil, states.hover.ns)
		states.hover.ns = nil
		states.hover.has_mouse_moved = false
	end
end

---Finds the hovered item and close icon for a 1-based tab column.
---@param regions { bufnr: integer, start_col: integer, close_start_col: integer, end_col: integer }[]
---@param col integer
---@return integer? hovered_buf
---@return integer? hovered_close_buf
M.hit_test_hover_regions = function(regions, col)
	for _, region in ipairs(regions) do
		if col >= region.start_col and col <= region.end_col then
			return region.bufnr, (col >= region.close_start_col) and region.bufnr or nil
		end
	end
	return nil, nil
end

---Builds left/right overflow indicator strings and their evaluated widths.
---@param left_dist integer
---@param right_dist integer
---@return string left_str
---@return integer left_len
---@return string right_str
---@return integer right_len
M.format_overflow_indicators = function(left_dist, right_dist)
	local icons = states.tabline_states.icons
	local left_str, left_len = "", 0
	local right_str, right_len = "", 0
	if left_dist > 0 then
		left_str = string.format(
			"%s%s%s %d %%#TabLineFill# ",
			"%#TabLineOverflowIndicator#",
			icons.left_overflow_indicator,
			"%#TabLineOverflowCount#",
			left_dist
		)
		left_len = vim.api.nvim_eval_statusline(left_str, { use_tabline = true }).width
	end
	if right_dist > 0 then
		right_str = string.format(
			" %s %d %s%s%%#TabLineFill#",
			"%#TabLineOverflowCount#",
			right_dist,
			"%#TabLineOverflowIndicator#",
			icons.right_overflow_indicator
		)
		right_len = vim.api.nvim_eval_statusline(right_str, { use_tabline = true }).width
	end
	return left_str, left_len, right_str, right_len
end

---Selects a contiguous slice around `active_idx` fitting within `max_width`.
---@generic T
---@param items T[]
---@param active_idx integer
---@param max_width integer
---@param get_width fun(item: T): integer
---@return integer start_idx
---@return integer end_idx
---@return string left_str
---@return integer left_len
---@return string right_str
---@return integer right_len
M.trim_overflow_items = function(items, active_idx, max_width, get_width)
	local count = #items
	if count == 0 then
		return 1, 0, "", 0, "", 0
	end

	local total_width = 0
	for _, item in ipairs(items) do
		total_width = total_width + get_width(item)
	end
	if total_width <= max_width or count == 1 then
		return 1, count, "", 0, "", 0
	end

	active_idx = math.max(1, math.min(count, active_idx or 1))
	local start_idx, end_idx = active_idx, active_idx
	local left_str, left_len, right_str, right_len = "", 0, "", 0

	for _ = 1, 3 do
		local avail = max_width - left_len - right_len
		start_idx, end_idx = active_idx, active_idx
		local occupied = get_width(items[active_idx])
		local left_space, right_space = 0, 0

		while occupied <= avail do
			local left_w = start_idx > 1 and get_width(items[start_idx - 1]) or 0
			local right_w = end_idx < count and get_width(items[end_idx + 1]) or 0
			local can_left = left_w > 0 and (occupied + left_w <= avail)
			local can_right = right_w > 0 and (occupied + right_w <= avail)

			if can_left and (not can_right or left_space <= right_space) then
				start_idx = start_idx - 1
				left_space = left_space + left_w
				occupied = occupied + left_w
			elseif can_right then
				end_idx = end_idx + 1
				right_space = right_space + right_w
				occupied = occupied + right_w
			else
				break
			end
		end

		local n_left_str, n_left_len, n_right_str, n_right_len =
			M.format_overflow_indicators(start_idx - 1, count - end_idx)
		if n_left_len == left_len and n_right_len == right_len then
			left_str, left_len, right_str, right_len = n_left_str, n_left_len, n_right_str, n_right_len
			break
		end
		left_str, left_len, right_str, right_len = n_left_str, n_left_len, n_right_str, n_right_len
	end

	return start_idx, end_idx, left_str, left_len, right_str, right_len
end

---@param hex string
---@return integer
local function hex_to_int(hex)
	return tonumber(hex:sub(2), 16) or 0
end

---@param fg_hex string
---@param bg_int integer
---@param fallback_hex string
---@return string
local function ensure_contrasting_fg(fg_hex, bg_int, fallback_hex)
	local bg_lum = color_luminance(bg_int)
	if math.abs(color_luminance(hex_to_int(fg_hex)) - bg_lum) >= 0.2 then
		return fg_hex
	end
	local adjusted = M.alter_hex_color(fg_hex, bg_lum > 0.5 and -45 or 45)
	if adjusted and math.abs(color_luminance(hex_to_int(adjusted)) - bg_lum) >= 0.2 then
		return adjusted
	end
	return fallback_hex
end

---@param candidates string[]
---@param fallback_hex string
---@return string
local function first_fg_hex(candidates, fallback_hex)
	for _, name in ipairs(candidates) do
		local hl = M.get_highlight(name)
		if hl.fg then
			return string.format("#%06x", hl.fg)
		end
	end
	return fallback_hex
end

---Defines custom UI highlight groups derived from the active colorscheme's standard groups.
M.setup_highlights = function()
	local raw_stl = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false })
	local raw_stl_nc = vim.api.nvim_get_hl(0, { name = "StatusLineNC", link = false })
	local raw_tlf = vim.api.nvim_get_hl(0, { name = "TabLineFill", link = false })
	local normal_hl = M.get_highlight("Normal")
	local statusline_hl = M.get_highlight("StatusLine")
	local tabline_hl = M.get_highlight("TabLineFill")
	local default_dark = 0x1c1c1c
	local default_light = 0xdcd7ba
	local default_bg = vim.o.background == "light" and 0xe4e4e4 or 0x1e1e2e

	local bar_bg_int = statusline_hl.bg or normal_hl.bg or default_bg
	local bar_fg_int = statusline_hl.fg
		or pick_contrasting_fg(bar_bg_int, normal_hl.fg, normal_hl.bg, default_dark, default_light)
	local bar_bg = string.format("#%06x", bar_bg_int)
	local bar_fg = string.format("#%06x", bar_fg_int)
	local bar_pill_bg = M.alter_hex_color(bar_bg, color_luminance(bar_bg_int) > 0.5 and 12 or -18) or bar_bg
	local contrast_fallback = color_luminance(bar_bg_int) > 0.5 and "#1c1c1c" or "#dcd7ba"

	local tab_bg_int = tabline_hl.bg or bar_bg_int
	local tab_fg_int = tabline_hl.fg
		or pick_contrasting_fg(tab_bg_int, normal_hl.fg, normal_hl.bg, default_dark, default_light)
	local tab_bg = string.format("#%06x", tab_bg_int)
	local tab_fg = string.format("#%06x", tab_fg_int)
	local tab_count_bg = M.alter_hex_color(tab_bg, color_luminance(tab_bg_int) > 0.5 and -18 or 18) or tab_bg
	local tab_count_bg_int = hex_to_int(tab_count_bg)
	local tab_contrast_fallback = color_luminance(tab_count_bg_int) > 0.5 and "#1c1c1c" or "#dcd7ba"

	local blue = first_fg_hex({ "Function", "Directory" }, "#7e9cd8")
	local violet = first_fg_hex({ "Statement", "Keyword" }, "#957fb8")
	local special = first_fg_hex({ "Special", "Operator" }, "#938aa9")
	local yellow = first_fg_hex({ "DiagnosticWarn", "WarningMsg" }, "#ff9e3b")
	local orange = first_fg_hex({ "Constant", "Number" }, "#ffa066")
	local pink = first_fg_hex({ "PreProc", "Type" }, "#d27e99")
	local red = first_fg_hex({ "DiagnosticError", "ErrorMsg" }, "#e46876")
	local green = first_fg_hex({ "DiagnosticOk", "String", "DiffAdd" }, "#98bb6c")
	local cyan = first_fg_hex({ "DiagnosticInfo", "Identifier" }, "#7fb4ca")
	local search_icon = first_fg_hex({ "Identifier", "DiagnosticInfo" }, "#7fb4ca")
	local hint = first_fg_hex({ "DiagnosticHint", "Type", "Special" }, "#6a9589")
	local aqua = first_fg_hex({ "Type", "Special", "Function" }, "#6a9589")

	local function bar_text(fg_hex)
		return ensure_contrasting_fg(fg_hex, bar_bg_int, bar_fg ~= bar_bg and bar_fg or contrast_fallback)
	end

	local function pill_fg(pill_bg_hex, preferred_hex, preferred_int, alt_fg_int)
		local pill_bg_int = hex_to_int(pill_bg_hex)
		if math.abs(color_luminance(hex_to_int(preferred_hex)) - color_luminance(pill_bg_int)) >= 0.2 then
			return preferred_hex
		end
		local fallback_fg = pick_contrasting_fg(pill_bg_int, preferred_int, alt_fg_int, default_dark, default_light)
		return string.format("#%06x", fallback_fg)
	end

	local function stl_pill_fg(pill_bg_hex)
		return pill_fg(pill_bg_hex, bar_pill_bg, bar_fg_int, normal_hl.bg)
	end

	local function tab_pill_fg(pill_bg_hex)
		return pill_fg(pill_bg_hex, tab_bg, tab_fg_int, normal_hl.bg)
	end

	local groups = {
		StatusLineTerm = { link = "StatusLine" },
		StatusLineTermNC = { link = "StatusLineNC" },
		StatusLineHl = { fg = bar_fg, bg = bar_bg, reverse = false },
		StatusLineNormalMode = { fg = stl_pill_fg(blue), bg = blue, bold = true, reverse = false },
		StatusLineVisualMode = { fg = stl_pill_fg(violet), bg = violet, bold = true, reverse = false },
		StatusLineOperatorMode = { fg = stl_pill_fg(special), bg = special, bold = true, reverse = false },
		StatusLineTerminalMode = { fg = stl_pill_fg(yellow), bg = yellow, bold = true, reverse = false },
		StatusLineReplaceMode = { fg = stl_pill_fg(orange), bg = orange, bold = true, reverse = false },
		StatusLineSelectMode = { fg = stl_pill_fg(pink), bg = pink, bold = true, reverse = false },
		StatusLineConfirmMode = { fg = stl_pill_fg(cyan), bg = cyan, bold = true, reverse = false },
		StatusLineShellMode = { fg = stl_pill_fg(red), bg = red, bold = true, reverse = false },
		StatusLineCommandMode = { fg = stl_pill_fg(yellow), bg = yellow, bold = true, reverse = false },
		StatusLineInsertMode = { fg = stl_pill_fg(cyan), bg = cyan, bold = true, reverse = false },
		StatusLineMode = { fg = stl_pill_fg(blue), bg = blue, bold = true, reverse = false },

		StatusLineCwdIcon = { fg = bar_text(cyan), bg = bar_bg, reverse = false },
		StatusLineGitBranchIcon = { fg = bar_text(pink), bg = bar_bg, reverse = false },
		StatusLineGitInsertions = { fg = bar_text(green), bg = bar_bg, reverse = false },
		StatusLineGitDeletions = { fg = bar_text(red), bg = bar_bg, reverse = false },
		StatusLineGitUptodate = { fg = bar_text(green), bg = bar_bg, reverse = false },
		StatusLineModified = { fg = bar_text(orange), bg = bar_bg, reverse = false },
		StatusLineGitStaged = { fg = bar_text(blue), bg = bar_bg, reverse = false },
		StatusLineGitUntracked = { fg = bar_text(orange), bg = bar_bg, reverse = false },
		StatusLineDiagnosticError = { fg = bar_text(red), bg = bar_bg, reverse = false },
		StatusLineDiagnosticWarn = { fg = bar_text(yellow), bg = bar_bg, reverse = false },
		StatusLineDiagnosticInfo = { fg = bar_text(cyan), bg = bar_bg, reverse = false },
		StatusLineDiagnosticHint = { fg = bar_text(hint), bg = bar_bg, reverse = false },
		StatusLineFilePerc = { fg = bar_text(green), bg = bar_bg, reverse = false },
		StatusLineFilePercIcon = { fg = stl_pill_fg(green), bg = green, reverse = false },
		StatusLineCursorPos = { fg = bar_text(pink), bg = bar_bg, reverse = false },
		StatusLineCursorIcon = { fg = stl_pill_fg(pink), bg = pink, reverse = false },
		StatusLineLspInfo = { fg = bar_text(violet), bg = bar_bg, reverse = false },
		StatusLineLspIcon = { fg = stl_pill_fg(violet), bg = violet, reverse = false },
		StatusLineSearchStatus = { fg = bar_text(yellow), bg = bar_bg, reverse = false },
		StatusLineSearchStatusIcon = { fg = bar_text(search_icon), bg = bar_bg, reverse = false },

		TabLineTabPageIcon = { fg = tab_pill_fg(aqua), bg = aqua, reverse = false },
		TabLineTabPageActive = { fg = tab_pill_fg(yellow), bg = yellow, reverse = false },
		TabLineOverflowIndicator = { fg = tab_pill_fg(orange), bg = orange, reverse = false },
		TabLineOverflowCount = {
			fg = ensure_contrasting_fg(orange, tab_count_bg_int, tab_contrast_fallback),
			bg = tab_count_bg,
			reverse = false,
		},
		TabLineJumpChar = { fg = tab_pill_fg(red), bg = red, bold = true, reverse = false },
		TabLineCloseButtonHover = { fg = tab_pill_fg(red), bg = red, bold = true, reverse = false },
	}

	if raw_stl.reverse then
		groups.StatusLine = { fg = bar_fg, bg = bar_bg, bold = raw_stl.bold, reverse = false }
	end
	if raw_stl_nc.reverse then
		local stl_nc = M.get_highlight("StatusLineNC")
		local nc_bg_int = stl_nc.bg or normal_hl.bg or default_bg
		local nc_fg_int = stl_nc.fg
			or pick_contrasting_fg(nc_bg_int, normal_hl.fg, normal_hl.bg, default_dark, default_light)
		groups.StatusLineNC = {
			fg = string.format("#%06x", nc_fg_int),
			bg = string.format("#%06x", nc_bg_int),
			bold = raw_stl_nc.bold,
			reverse = false,
		}
	end
	if raw_tlf.reverse then
		groups.TabLineFill = { fg = tab_fg, bg = tab_bg, bold = raw_tlf.bold, reverse = false }
	end

	for name, hl_opts in pairs(groups) do
		vim.api.nvim_set_hl(0, name, hl_opts)
		states.cache.highlights[name] = true
	end
end

---Stops and closes a uv timer if open.
---@param timer uv.uv_timer_t|nil
---@return nil
M.stop_timer = function(timer)
	if timer and not timer:is_closing() then
		timer:stop()
		timer:close()
	end
	return nil
end

---@param timer uv.uv_timer_t|nil
---@param timeout integer
---@param callback function
M.timer_fn = function(timer, timeout, callback)
	M.stop_timer(timer)

	timer = vim.uv.new_timer()
	assert(timer)
	timer:start(timeout, 0, function()
		M.stop_timer(timer)
		vim.schedule(callback)
	end)
	return timer
end

---@param bufnr? integer
---@return boolean
M.buf_is_file = function(bufnr)
	local buf = bufnr or 0
	return vim.api.nvim_buf_get_name(buf) ~= "" and vim.api.nvim_get_option_value("buftype", { buf = buf }) == ""
end

---@param bufnr? integer
---@return string?
M.get_git_root = function(bufnr)
	local buf = (bufnr and bufnr ~= 0) and bufnr or vim.api.nvim_get_current_buf()
	if not M.buf_is_file(buf) then
		return nil
	end
	local cached = vim.b[buf].ui_git_root
	if cached ~= nil then
		return cached or nil
	end
	local path = vim.api.nvim_buf_get_name(buf)
	local git_parent = vim.fs.find({ ".git" }, { path = path, upward = true, stop = vim.env.HOME })[1]
	local root = git_parent and vim.fn.fnamemodify(git_parent, ":h") or false
	vim.b[buf].ui_git_root = root
	return root or nil
end

---@param parent string
---@param args string[]
---@return string[]
M.git_argv = function(parent, args)
	local argv = { "git", "--no-pager", "--no-optional-locks", "--literal-pathspecs", "-c", "gc.auto=", "-C", parent }
	for _, a in ipairs(args) do
		argv[#argv + 1] = a
	end
	return argv
end

---@param bufnr integer
---@param name string
---@param out { code: integer, stdout?: string, stderr?: string }
---@param on_done? fun()
M.set_buf_obj = function(bufnr, name, out, on_done)
	vim.schedule(function()
		if vim.api.nvim_buf_is_valid(bufnr) then
			vim.api.nvim_buf_set_var(bufnr, name, { code = out.code, stdout = out.stdout, stderr = out.stderr })
		end
		if on_done then
			on_done()
		end
	end)
end

---@param str string
---@param callback string
---@param arg? integer
---@return string
M.wrap_click = function(str, callback, arg)
	if str == "" then
		return ""
	end
	if arg ~= nil then
		return string.format("%%%d@v:lua.%s@%s%%T", arg, callback, str)
	end
	return string.format("%%@v:lua.%s@%s%%T", callback, str)
end

---@return integer winid
---@return integer bufnr
M.resolve_click_window = function()
	local mouse_win = vim.fn.getmousepos().winid
	local winid = (mouse_win and mouse_win ~= 0 and vim.api.nvim_win_is_valid(mouse_win)) and mouse_win
		or vim.api.nvim_get_current_win()
	return winid, vim.api.nvim_win_get_buf(winid)
end

---@param filetype string
---@param fallback_icon? string
---@param fallback_hl? string
---@return string icon
---@return string|nil hl
M.get_filetype_icon = function(filetype, fallback_icon, fallback_hl)
	if not package.loaded["mini.icons"] then
		return fallback_icon or "", fallback_hl
	end
	local cache = states.cache.fileicons
	if cache[filetype] == nil then
		local icon, hl = MiniIcons.get("filetype", filetype)
		cache[filetype] = { icon = icon, hl = hl }
	end
	return cache[filetype].icon, cache[filetype].hl
end

---Resolves a buffer's icon and highlight from its filetype, or filename when unloaded.
---@param bufnr integer
---@param fallback_icon? string
---@param fallback_hl? string
---@return string icon
---@return string|nil hl
M.get_buf_icon = function(bufnr, fallback_icon, fallback_hl)
	if not package.loaded["mini.icons"] or not vim.api.nvim_buf_is_valid(bufnr) then
		return fallback_icon or "", fallback_hl
	end
	local filetype = vim.api.nvim_get_option_value("filetype", { buf = bufnr })
	if filetype ~= "" then
		return M.get_filetype_icon(filetype, fallback_icon, fallback_hl)
	end
	if vim.api.nvim_get_option_value("buftype", { buf = bufnr }) == "" then
		local name = vim.api.nvim_buf_get_name(bufnr)
		if name ~= "" then
			local category = vim.fn.isdirectory(name) == 1 and "directory" or "file"
			local key = category .. ":" .. name
			local cache = states.cache.fileicons
			if cache[key] == nil then
				local icon, hl = MiniIcons.get(category, name)
				cache[key] = { icon = icon, hl = hl }
			end
			return cache[key].icon, cache[key].hl
		end
	end
	return M.get_filetype_icon("", fallback_icon, fallback_hl)
end

local function is_valid_normal_buf(buf, exclude)
	if buf == exclude or not vim.api.nvim_buf_is_valid(buf) then
		return false
	end
	if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" then
		return false
	end
	local name = vim.api.nvim_buf_get_name(buf)
	return name ~= "" and vim.fn.isdirectory(name) == 0
end

---Replaces any non-fixed windows displaying `bufnr` with the alternate or another listed normal buffer.
---@param bufnr integer
M.replace_win_buf = function(bufnr)
	local wins = vim.fn.win_findbuf(bufnr)
	if #wins == 0 then
		return
	end

	local replacement
	local alt = vim.fn.bufnr("#")
	if is_valid_normal_buf(alt, bufnr) then
		replacement = alt
	else
		local best
		for _, b in ipairs(vim.api.nvim_list_bufs()) do
			if is_valid_normal_buf(b, bufnr) then
				best = b
				if b < bufnr then
					replacement = b
				end
			end
		end
		replacement = replacement or best
	end

	if not replacement then
		replacement = vim.api.nvim_create_buf(true, false)
	end

	for _, win in ipairs(wins) do
		if vim.api.nvim_win_is_valid(win) and not vim.wo[win].winfixbuf then
			vim.api.nvim_win_set_buf(win, replacement)
		end
	end
end

---Finds a non-floating, non-winfixbuf window in the current tabpage, optionally splitting one if none exists.
---@param create_if_missing? boolean
---@return integer|nil
M.find_normal_window = function(create_if_missing)
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local cfg = vim.api.nvim_win_get_config(win)
		if cfg.relative == "" and not vim.wo[win].winfixbuf then
			return win
		end
	end
	if not create_if_missing then
		return nil
	end
	local cur_win = vim.api.nvim_get_current_win()
	if vim.api.nvim_win_get_config(cur_win).relative ~= "" then
		return nil
	end
	if cur_win == states.terminal_states.win and states.terminal_states.mode == "vertical" then
		vim.cmd("aboveleft vsplit")
	else
		vim.cmd("aboveleft split")
	end
	local new_win = vim.api.nvim_get_current_win()
	vim.wo[new_win].winfixbuf = false
	vim.wo[new_win].winbar = ""
	vim.wo[new_win].number = vim.o.number
	vim.wo[new_win].relativenumber = vim.o.relativenumber
	vim.api.nvim_win_set_buf(new_win, vim.api.nvim_create_buf(true, false))
	return new_win
end

return M
