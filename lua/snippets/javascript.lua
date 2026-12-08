local M = {}

---@param s function snippet node
---@param i function insert node
---@param fmt function
M.make_javascript_snippets = function(s, i, fmt)
	return {
		s("log", fmt("console.log({});", i(1, "message"))),
		s("func", fmt("function {}({}) {{\n\t{}\n}}", { i(1, "name"), i(2, "args"), i(3, "// do something") })),
		s("arrow", fmt("const {} = ({}) => {{\n\t{}\n}};", { i(1, "name"), i(2, "args"), i(3, "// do something") })),
		s("async", fmt("async function {}({}) {{\n\t{}\n}}", { i(1, "name"), i(2, "args"), i(3, "// do something") })),
		s("if", fmt("if ({}) {{\n\t{}\n}}", { i(1, "condition"), i(2, "// do this") })),
		s(
			"ifelse",
			fmt(
				"if ({}) {{\n\t{}\n}} else {{\n\t{}\n}}",
				{ i(1, "condition"), i(2, "// do this"), i(3, "// else this") }
			)
		),
		s("else", fmt("else {{\n\t{}\n}}", i(1, "// else this"))),
		s(
			"for",
			fmt(
				"for (let {} = 0; {} < {}; {}++) {{\n\t{}\n}}",
				{ i(1, "i"), i(1), i(2, "n"), i(1), i(3, "// do something") },
				{ repeat_duplicates = true }
			)
		),
		s(
			"forof",
			fmt("for (const {} of {}) {{\n\t{}\n}}", { i(1, "item"), i(2, "iterable"), i(3, "// do something") })
		),
		s("while", fmt("while ({}) {{\n\t{}\n}}", { i(1, "condition"), i(2, "// do something") })),
		s(
			"trycatch",
			fmt(
				"try {{\n\t{}\n}} catch ({}) {{\n\t{}\n}}",
				{ i(1, "// try"), i(2, "err"), i(3, "console.error(err);") }
			)
		),
		s("import", fmt('import {} from "{}";', { i(1, "name"), i(2, "module") })),
		s("export", fmt("export default {};", i(1, "name"))),
	}
end

return M
