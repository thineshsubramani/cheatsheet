-- Run via tests/nvim.lua. Measure editor-side updates, excluding open and sync.
local sheet = require("sheet")
local api = vim.api
for _,width in ipairs({35,29}) do
  sheet.setup({width=width})
  for _,cmd in ipairs({"SheetLeft","SheetRight","SheetFloat","SheetRight","SheetLeft"}) do
    vim.cmd(cmd)
    if cmd ~= "SheetFloat" then
      local count = 0
      for _,win in ipairs(api.nvim_tabpage_list_wins(0)) do
        if vim.bo[api.nvim_win_get_buf(win)].filetype == "sheet" then
          assert(api.nvim_win_get_width(win) == width,cmd.." lost configured width")
          count = count+1
        end
      end
      assert(count == 2)
    end
  end
  sheet.toggle()
end
local queries = {"go f","go for","go for co","go for cond","go for cond struct","go map get"}
local samples = { plain = {}, cards = {} }
for round = 1,4 do
  local cards = round == 2 or round == 3
  sheet.setup({cards=cards})
  vim.cmd("SheetRight go for cond struct")
  local input = api.nvim_get_current_buf()
  local ns = api.nvim_get_namespaces()["sheet.preview"]
  local headers = 0
  for _,win in ipairs(api.nvim_list_wins()) do
    local buf = api.nvim_win_get_buf(win)
    for _,m in ipairs(api.nvim_buf_get_extmarks(buf,ns,0,-1,{details=true})) do
      if m[4].line_hl_group == "SheetHeading" then headers = headers+1 end
    end
  end
  assert(headers == (cards and 3 or 0), "unexpected card count "..headers)
  local times = cards and samples.cards or samples.plain
  for i=1,132 do
    local text = queries[(i-1)%#queries+1]
    local start = vim.loop.hrtime()
    api.nvim_buf_set_lines(input,0,-1,false,{text})
    api.nvim_exec_autocmds("TextChangedI",{buffer=input})
    vim.cmd("redraw")
    if i>12 then times[#times+1] = (vim.loop.hrtime()-start)/1e6 end
  end
  sheet.toggle()
end
sheet.setup({cards=true})
for key,times in pairs(samples) do
  table.sort(times)
  print(("Sheet %s n=%d median=%.3f ms p95=%.3f ms"):format(
    key,#times,times[#times/2],times[math.ceil(#times*0.95)]))
end
