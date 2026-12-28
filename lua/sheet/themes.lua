local api = vim.api
local M = { names = {} }
-- name, panel, card, heading, text, hint, accent, keyword, string, literal
local palettes = {
  {"sage",     "202924","29352F","384D41","EBEFE7","B6C7BC","AEDDC0","D3BFE2","CFDCA2","EFC394"},
  {"fog",      "252B32","303840","414D5A","EBEEF0","BCC8D4","B4D7EF","D3C8E3","BBD9CC","E6CCAE"},
  {"oat",      "2D2926","38332E","50463A","F5EDDF","D1C3B3","EAD0A8","EABEA9","C6D7AB","DEBDDD"},
  {"graphite", "232427","2C2E32","414449","F0F0F1","BFC1C6","DCE2EB","C7CFE0","CAD6CD","E0D4C9"},
  {"lavender", "282537","332F45","49415F","F2ECFF","C9BFDF","D2BBFF","F3BADD","B5DFD3","F9D1A0"},
  {"rose",     "30252D","3C2D37","593F4C","FFF0F4","DCBDCB","FFC0D2","E1BDF7","C4E3CC","FFD299"},
  {"lagoon",   "112C32","193940","20535B","E1F7FA","A8CDD2","82EFE1","A4D5FF","C5EBA4","FFC399"},
  {"ember",    "2C211F","392C27","563B31","FFF0E3","D9BDB2","FFB78C","FFAAA8","D6E6A4","FFD37C"},
  {"ocean",    "15263E","1C3350","28496D","E9F3FF","B3C8DB","91D8FF","C6B6FF","91E2BF","FFD294"},
  {"midnight", "090D14","101722","1A2639","E0E7F1","A5B5CC","79DFCA","BEACFF","ADD99C","F2D598"},
  {"linen",    "F1EADD","FFFAEF","E8DCC7","39332D","695F51","265F55","803D5D","436828","93470E"},
  {"ice",      "E8F0F7","F8FCFF","D3E4F4","22364C","4C6076","145779","63399A","19604F","99450F"},
  {"carbon",   "050505","101010","242424","F2F2F2","B3B6BE","DCE6F0","C9C1EE","BED9D1","EFD1AC"},
  {"amber",    "080604","120E09","302315","FFF3DF","C9BCA8","FFD185","FFA99B","C0E79D","F0B9FF"},
  {"orchid",   "070509","100D15","281F35","F5EEFF","BFB4CE","CFAFFF","FFABCF","94E8D2","FFDA91"},
  {"glacier",  "020508","081018","162A3D","EBF5FF","AFBDCF","86D9FF","BFB3FF","95E6B3","FFC384"},
  {"jade",     "020604","08110E","163027","EAFBF2","A9C3B8","7DE8BA","A1CEFF","E0EFA3","FFB69A"},
  {"onyx",     "000000","09090B","1B1C22","F4F4F5","AEB4C1","8AE7FA","D1ADFF","ABE6A2","FFC581"},
  {"onyx-sand","000000","09090B","1B1C22","C3A98D","968779","D0A078","C68D9F","A4B687","B29DCF"},
  {"onyx-lilac","000000","09090B","1B1C22","B4A3CC","9086A5","C099D8","8FAADD","85B8A9","D0A17E"},
  {"onyx-mint","000000","09090B","1B1C22","91BAAA","789891","74C1B5","AC9CD0","B2BA83","D79B82"},
  {"onyx-blue","000000","09090B","1B1C22","96B2CE","798FA7","79B5CF","AE9AD1","84B69A","C9A17D"},
  {"glacier-sand","020508","081018","162A3D","C3A98D","968779","D0A078","C68D9F","A4B687","B29DCF"},
  {"glacier-lilac","020508","081018","162A3D","B4A3CC","9086A5","C099D8","8FAADD","85B8A9","D0A17E"},
  {"glacier-mint","020508","081018","162A3D","91BAAA","789891","74C1B5","AC9CD0","B2BA83","D79B82"},
  {"glacier-blue","020508","081018","162A3D","96B2CE","798FA7","79B5CF","AE9AD1","84B69A","C9A17D"},
}
local by_name = {}
for i,p in ipairs(palettes) do
  M.names[i], by_name[p[1]] = p[1], i
end

function M.resolve(name, step)
  local i = assert(by_name[name], "Unknown Sheet theme. Choose "..table.concat(M.names,", "))
  return M.names[(i-1+(step or 0)) % #M.names + 1]
end

-- Separate the search and preview backgrounds without touching the editor.
local search = api.nvim_create_namespace("sheet.search")
local preview = api.nvim_create_namespace("sheet.colors")
function M.apply(name, prompt, results)
  local _, panel, card, heading, text, hint, accent, keyword, str, literal = unpack(palettes[by_name[name]])
  local function paint(ns, groups, fg, bg, bold)
    for group in groups:gmatch("%S+") do
      api.nvim_set_hl(ns,group,{fg=fg and "#"..fg, bg=bg and "#"..bg, bold=bold})
    end
  end
  for _,ns in ipairs({search,preview}) do
    local input = ns == search
    paint(ns,"Normal NormalNC NormalFloat",input and accent or text,input and heading or panel,input)
    paint(ns,"FloatBorder FloatTitle WinSeparator",accent,panel)
  end
  paint(preview,"SheetHeading",text,heading,true)
  paint(preview,"SheetSelected",accent,heading,true)
  paint(preview,"SheetCard",nil,card)
  paint(preview,"SheetNumber",accent,nil,true)
  paint(preview,"SheetMatch",literal,nil,true)
  paint(preview,"SheetHint Comment",hint)
  paint(preview,"Identifier",text)
  paint(preview,"Function Type Special",accent)
  paint(preview,"Keyword Statement Conditional Repeat Operator PreProc",keyword)
  paint(preview,"String Character",str)
  paint(preview,"Constant Number Boolean Float",literal)
  api.nvim_win_set_hl_ns(prompt,search)
  api.nvim_win_set_hl_ns(results,preview)
end

return M
