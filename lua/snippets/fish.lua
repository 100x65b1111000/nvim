local M = {}

---@param s function snippet node
---@param i function insert node
---@param fmt function
M.make_fish_snippets = function(s, i, fmt)
	return {
		s("shebang", fmt("#!/usr/bin/env fish\n{}", i(1))),
		s("if", fmt("if {}\n\t{}\nend", { i(1, "condition"), i(2, "## do this") })),
		s(
			"ifelse",
			fmt("if {}\n\t{}\nelse\n\t{}\nend", { i(1, "condition"), i(2, "## do this"), i(3, "## else this") })
		),
		s("elseif", fmt("else if {}\n\t{}", { i(1, "condition"), i(2, "## do this") })),
		s("else", fmt("else\n\t{}", i(1, "## else this"))),
		s("for", fmt("for {} in {}\n\t{}\nend", { i(1, "i"), i(2, "list"), i(3, "## do something") })),
		s("while", fmt("while {}\n\t{}\nend", { i(1, "condition"), i(2, "## do something") })),
		s("func", fmt("function {}\n\t{}\nend", { i(1, "name"), i(2, "## do something") })),
		s(
			"switch",
			fmt("switch ${}\n\tcase {}\n\t\t{}\n\tcase '*'\n\t\t{}\nend", {
				i(1, "var"),
				i(2, "pattern"),
				i(3, "## do something"),
				i(4, "## default"),
			})
		),
		s("set", fmt("set -l {} {}", { i(1, "name"), i(2, "value") })),
	}
end

return M
