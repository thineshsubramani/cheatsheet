if vim.g.loaded_quick_sheet then return end
vim.g.loaded_quick_sheet = true
vim.api.nvim_create_user_command("Sheet", function(opts)
  require("sheet").toggle(opts.args)
end, { nargs = "*" })
vim.keymap.set("n", "<Plug>(SheetToggle)", function() require("sheet").toggle() end)
