local view = require("sheet.view")
local cards = {
  {name="go / struct",topic="golang",comparison=true,syntax='type Foo struct {\n  URL string // service URL\n}'},
  {name="rs / struct",comparison=true,syntax="struct Foo {\n    url: String,\n}"},
}
local lines = {}
local heads,hints = view.cards(lines,cards,96,0)
assert(#heads == 1 and #hints == 1 and lines[1]:find("│") and lines[2]:find("struct Foo"))
lines = {}
heads,hints = view.cards(lines,cards,35,0)
assert(#heads == 2 and #hints == 1 and lines[4] == "  // service URL")
lines = {}
view.cards(lines,cards,96,0,2)
assert(not table.concat(lines):find("service URL") and table.concat(lines):find("url: String"))
lines = {}
view.cards(lines,{{name="test",syntax='echo "a # b"  # hint\ncurl https://example.org'}},35,0)
assert(lines[2]=='  echo "a # b"' and lines[3]=='  # hint' and lines[4]:find("https://"))
lines = {}
view.cards(lines,{{name="exec",topic="kubernetes",syntax="kubectl exec api -- ls /  # list\n.foo // .bar"}},35,0)
assert(lines[2]=="  kubectl exec api -- ls /" and lines[3]=="  # list" and lines[4]=="  .foo // .bar")
