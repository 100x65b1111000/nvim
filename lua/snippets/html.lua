local M = {}

---@param s function snippet node
---@param i function insert node
---@param fmt function
M.make_html_snippets = function(s, i, fmt)
	return {
		s(
			"!doctype",
			fmt(
				'<!DOCTYPE html>\n<html lang="en">\n<head>\n\t<meta charset="UTF-8">\n\t<title>{}</title>\n</head>\n<body>\n\t{}\n</body>\n</html>',
				{ i(1, "Title"), i(2) }
			)
		),
		s("div", fmt("<div>\n\t{}\n</div>", i(1))),
		s("p", fmt("<p>{}</p>", i(1))),
		s("a", fmt('<a href="{}">{}</a>', { i(1, "url"), i(2, "text") })),
		s("img", fmt('<img src="{}" alt="{}">', { i(1, "src"), i(2, "alt") })),
		s("link", fmt('<link rel="stylesheet" href="{}">', i(1, "style.css"))),
		s("script", fmt('<script src="{}"></script>', i(1, "app.js"))),
		s("ul", fmt("<ul>\n\t<li>{}</li>\n</ul>", i(1))),
		s("li", fmt("<li>{}</li>", i(1))),
		s("form", fmt('<form action="{}" method="{}">\n\t{}\n</form>', { i(1, "/submit"), i(2, "post"), i(3) })),
		s("input", fmt('<input type="{}" name="{}" placeholder="{}">', { i(1, "text"), i(2, "name"), i(3) })),
		s("button", fmt('<button type="{}">{}</button>', { i(1, "button"), i(2, "Click") })),
		s("span", fmt("<span>{}</span>", i(1))),
	}
end

return M
