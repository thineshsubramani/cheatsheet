if vim.g.loaded_quick_sheet then return end
vim.g.loaded_quick_sheet = true
local function command(name,fn)
  vim.api.nvim_create_user_command(name,function(o) fn(require("sheet"),o.args) end,{nargs="*"})
end
command("Sheet",function(m,q) m.toggle(q) end)
command("SheetFloat",function(m,q) m.layout("float",nil,q) end)
command("SheetRight",function(m,q) m.layout("sidebar","right",q) end)
command("SheetLeft",function(m,q) m.layout("sidebar","left",q) end)
command("SheetFocus",function(m) m.focus() end)
vim.keymap.set("n","<Plug>(SheetToggle)",function() require("sheet").toggle() end)
if vim.fn.maparg("<M-f>","n") == "" then
  vim.keymap.set("n","<M-f>","<cmd>Sheet<cr>",{desc="Toggle Sheet"})
end
