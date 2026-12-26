local ok, err = pcall(function()
  vim.opt.rtp:prepend(vim.fn.getcwd())
  vim.cmd("runtime plugin/sheet.lua")
  local sheet = require("sheet")
  local function check(q,want)
    local rows = sheet.lookup(q)
    local out = {}
    for _,c in ipairs(rows) do table.insert(out,c.name) end
    assert(table.concat(out," ")==want,q.." got "..table.concat(out," "))
  end
  check("go for cond struct","for cond struct")
  check("go for cond struct func","for cond struct")
  check("go map get arr sort","map-get arr-sort")
  check("go arr,sort","arr sort")
  check("rs borrow","borrow")
  check("bash loop","for while")
  check("go for for cond","for cond")
  for _,l in ipairs({"go","rs","py","bash","cpp","c","js","node","tf","ansible"}) do
    check(l.." map get","map-get")
    for i=1,6 do
      local hits = sheet.lookup(l.." l"..i)
      assert(#hits >= 1 and #hits <= 3)
    end
  end
  vim.api.nvim_buf_set_lines(0,0,-1,false,{"original text"})
  vim.api.nvim_win_set_cursor(0,{1,4})
  local win = vim.api.nvim_get_current_win()
  vim.cmd("Sheet go for cond struct")
  assert(#vim.api.nvim_list_wins()==3)
  vim.api.nvim_buf_set_lines(0,0,-1,false,{"rs borrow"})
  vim.cmd("doautocmd TextChangedI")
  local output = false
  for _,w in ipairs(vim.api.nvim_list_wins()) do
    local b = vim.api.nvim_win_get_buf(w)
    local text = table.concat(vim.api.nvim_buf_get_lines(b,0,-1,false)," ")
    if text:find("fn inspect",1,true) then output=true end
  end
  assert(output,"live preview failed")
  sheet.toggle()
  assert(vim.api.nvim_get_current_win()==win and #vim.api.nvim_list_wins()==1)
  assert(vim.api.nvim_get_current_line()=="original text" and vim.api.nvim_win_get_cursor(0)[2]==4)
  sheet.toggle()
  assert(vim.api.nvim_get_current_line()=="rs borrow")
  sheet.toggle()
  print("Standalone lookup passed")
end)
if not ok then print(err); vim.cmd("cquit 1") end
vim.cmd("qa!")
