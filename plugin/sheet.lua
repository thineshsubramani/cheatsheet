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
command("SheetColor",function(m) m.color() end)
command("SheetToggleFloat",function(m) m.toggle_layout("float") end)
command("SheetToggleSidebar",function(m) m.toggle_layout("sidebar") end)

local function shortcut(key,cmd)
  for _,mode in ipairs({"n","i"}) do
    if vim.fn.maparg(key,mode) == "" then
      vim.keymap.set(mode,key,"<cmd>"..cmd.."<cr>",{desc=cmd})
    end
  end
end
shortcut("<M-f>","SheetToggleSidebar")
shortcut("<M-m>","SheetToggleFloat")

vim.api.nvim_create_user_command("SheetLimit",function(o)
  local n = require("sheet").limit(o.args)
  vim.notify(("Sheet · %d cards per page"):format(n))
end,{nargs="?"})

vim.api.nvim_create_user_command("SheetTheme",function(o)
  local name = require("sheet").theme(o.args)
  vim.api.nvim_echo({{"Sheet · "..name}},false,{})
end,{nargs="?",complete=function(prefix)
  return vim.tbl_filter(function(name)
    return name:sub(1,#prefix) == prefix
  end,require("sheet.themes").names)
end})

vim.api.nvim_create_user_command("SheetSuggestions",function(o)
  local value = require("sheet").suggestions(o.args)
  vim.notify("Sheet · suggestions "..tostring(value))
end,{nargs="?",complete=function() return {"fill"} end})
