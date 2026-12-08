local M = {}

---@param s function snippet node
---@param i function insert node
---@param fmt function
M.make_cpp_snippets = function(s, i, fmt)
	return {
		s("include", fmt("#include <{}>", i(1, "iostream"))),
		s("main", fmt("int main() {{\n\t{}\n\treturn 0;\n}}", i(1, "// do something"))),
		s("cout", fmt("std::cout << {} << std::endl;", i(1, '"Hello, World!"'))),
		s(
			"for",
			fmt(
				"for (int {} = 0; {} < {}; ++{}) {{\n\t{}\n}}",
				{ i(1, "i"), i(1), i(2, "n"), i(1), i(3, "// do something") },
				{ repeat_duplicates = true }
			)
		),
		s(
			"forr",
			fmt("for (const auto& {} : {}) {{\n\t{}\n}}", { i(1, "item"), i(2, "container"), i(3, "// do something") })
		),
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
			"class",
			fmt("class {} {{\npublic:\n\t{}({});\n\nprivate:\n\t{}\n}};", {
				i(1, "MyClass"),
				i(1),
				i(2),
				i(3, "// members"),
			}, { repeat_duplicates = true })
		),
		s("struct", fmt("struct {} {{\n\t{}\n}};", { i(1, "MyStruct"), i(2, "// fields") })),
		s("vec", fmt("std::vector<{}> {}({});", { i(1, "int"), i(2, "vec"), i(3) })),
		s(
			"ns",
			fmt(
				"namespace {} {{\n\n{}\n\n}} // namespace {}",
				{ i(1, "name"), i(2), i(1) },
				{ repeat_duplicates = true }
			)
		),
		s("lambda", fmt("[{}]({}) {{\n\t{}\n}}", { i(1, "&"), i(2), i(3, "// body") })),
	}
end

return M
