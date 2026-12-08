local M = {}

---@param s function snippet node
---@param i function insert node
---@param fmt function
M.make_rust_snippets = function(s, i, fmt)
	return {
		s(
			"fn",
			fmt("fn {}({}) -> {} {{\n\t{}\n}}", { i(1, "name"), i(2, "args"), i(3, "ret"), i(4, "// do something") })
		),
		s("let", fmt("let {} = {};", { i(1, "name"), i(2, "value") })),
		s("letmut", fmt("let mut {} = {};", { i(1, "name"), i(2, "value") })),
		s("if", fmt("if {} {{\n\t{}\n}}", { i(1, "condition"), i(2, "// do this") })),
		s(
			"ifelse",
			fmt("if {} {{\n\t{}\n}} else {{\n\t{}\n}}", { i(1, "condition"), i(2, "// do this"), i(3, "// else this") })
		),
		s("else", fmt("else {{\n\t{}\n}}", i(1, "// else this"))),
		s("iflet", fmt("if let {} = {} {{\n\t{}\n}}", { i(1, "Some(val)"), i(2, "expr"), i(3, "// do this") })),
		s("for", fmt("for {} in {} {{\n\t{}\n}}", { i(1, "i"), i(2, "iter"), i(3, "// do something") })),
		s("while", fmt("while {} {{\n\t{}\n}}", { i(1, "condition"), i(2, "// do something") })),
		s("main", fmt("fn main() {{\n\t{}\n}}", { i(1, "// do something") })),
		s("println", fmt('println!("{}");', { i(1, "message") })),
		s("struct", fmt("struct {} {{\n\t{}: {},\n}}", { i(1, "Name"), i(2, "field"), i(3, "Type") })),
		s("enum", fmt("enum {} {{\n\t{},\n}}", { i(1, "Name"), i(2, "Variant") })),
		s("impl", fmt("impl {} {{\n\t{}\n}}", { i(1, "Type"), i(2, "// methods") })),
		s(
			"match",
			fmt(
				"match {} {{\n\t{} => {},\n\t_ => {},\n}}",
				{ i(1, "expr"), i(2, "pattern"), i(3, "todo!()"), i(4, "todo!()") }
			)
		),
		s("derive", fmt("#[derive({})]", i(1, "Debug"))),
		s("test", fmt("#[test]\nfn {}() {{\n\t{}\n}}", { i(1, "test_name"), i(2, "assert!(true);") })),
	}
end

return M
