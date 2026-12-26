-- Pure Lua lookup. The data directory ships with this plugin.
local M, api = {}, vim.api
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/data/"
local manifest, cache, active, last = nil, {}, nil, ""

local function read(name)
  assert(name:match("^[%w_-]+$"), "Invalid topic")
  return vim.json.decode(table.concat(vim.fn.readfile(root .. name .. ".json"), "\n"))
end

local function topic(name)
  if cache[name] then return cache[name] end
  local t = { rows = read(name), keys = {} }
  for _, c in ipairs(t.rows) do
    t.keys[c.name:lower()] = c
    for _, alias in ipairs(c.alias or {}) do t.keys[alias:lower()] = c end
  end
  cache[name] = t
  return t
end

-- Exact matches first. Commas force separate cards. Partial keys match prefixes.
function M.lookup(query)
  manifest = manifest or read("index")
  local lang, rest = query:lower():match("^%s*(%S+)%s*(.*)$")
  local name = manifest[lang]
  if not name then return {}, "Type a topic and keys    go for cond struct    rust borrow    bash loop" end
  local t, hits, seen, missing = topic(name), {}, {}, {}
  local function add(c)
    if seen[c.name] then return end
    seen[c.name] = true
    if c.include then
      for _, k in ipairs(c.include) do add(t.keys[k:lower()]) end
    else
      hits[#hits+1] = c
    end
  end
  if rest == "" or rest == "help" then
    local keys = {}
    for _, c in ipairs(t.rows) do keys[#keys+1] = c.name end
    return {}, table.concat(keys, "   ")
  end
  for part in rest:gmatch("[^,]+") do
    local words = vim.split(vim.trim(part), "%s+")
    local i = 1
    while i <= #words do
      local k = words[i]
      local pair = words[i+1] and t.keys[k .. " " .. words[i+1]]
      if pair then
        add(pair)
        i = i + 1
      elseif t.keys[k] then
        add(t.keys[k])
      else
        local found = false
        for _, c in ipairs(t.rows) do
          if vim.startswith(c.name, k) then add(c); found = true end
        end
        if not found then missing[#missing+1] = k end
      end
      i = i + 1
    end
  end
  local note = #hits > 3 and ("Showing 3 of " .. #hits .. " • narrow your query") or ""
  if #missing > 0 then note = note .. "  Unknown: " .. table.concat(missing, ", ") end
  return {hits[1], hits[2], hits[3]}, note
end

local function close()
  local s = active
  if not s then return end
  active = nil
  if api.nvim_buf_is_valid(s.input) then last = api.nvim_buf_get_lines(s.input, 0, 1, false)[1] or "" end
  if api.nvim_get_current_win() == s.prompt then vim.cmd("stopinsert") end
  for _, w in ipairs({s.results, s.prompt}) do
    if api.nvim_win_is_valid(w) then api.nvim_win_close(w, true) end
  end
end

function M.toggle(query)
  if active then
    close()
    if not query or query == "" then return end
  end
  local width = math.min(94, vim.o.columns - 6)
  local height = math.min(28, vim.o.lines - 10)
  if width < 22 or height < 3 then return vim.notify("Sheet needs a larger window") end
  local top = math.max(0, math.floor((vim.o.lines-height-6)/2))
  local function float(row, h, title, enter)
    local b = api.nvim_create_buf(false, true)
    vim.bo[b].bufhidden = "wipe"
    local w = api.nvim_open_win(b, enter, {
      relative="editor", row=row, col=math.floor((vim.o.columns-width-2)/2),
      width=width, height=h, style="minimal", border="rounded", focusable=enter,
      title=title:sub(1,width-2), title_pos="left"
    })
    vim.wo[w].wrap = not enter
    return b,w
  end
  local s = {}
  s.output,s.results = float(top+3,height," Results   Ctrl-D/B scroll   Esc close ",false)
  s.input,s.prompt = float(top,1," Sheet   Ctrl-U clear   Ctrl-G toggle ",true)
  active = s
  local line = query and query ~= "" and query or last
  api.nvim_buf_set_lines(s.input,0,-1,false,{line})
  local function render()
    if active ~= s then return end
    local q = api.nvim_buf_get_lines(s.input,0,1,false)[1] or ""
    local ok,cards,note = pcall(M.lookup,q)
    if not ok then note,cards = tostring(cards),{} end
    local lines,heads = {},{}
    if note ~= "" then lines[1] = note end
    for i,c in ipairs(cards) do
      if #lines > 0 then lines[#lines+1] = "" end
      heads[#heads+1] = #lines
      lines[#lines+1] = ("  %d  /  %s"):format(i,c.name)
      vim.list_extend(lines, vim.split(c.syntax:gsub("\n+$",""),"\n"))
    end
    api.nvim_buf_set_lines(s.output,0,-1,false,lines)
    api.nvim_buf_clear_namespace(s.output,-1,0,-1)
    for _,row in ipairs(heads) do api.nvim_buf_add_highlight(s.output,-1,"Title",row,0,-1) end
    api.nvim_win_set_cursor(s.results,{1,0})
  end
  local function bind(key,fn)
    vim.keymap.set({"i","n"},key,fn,{buffer=s.input,nowait=true,silent=true})
  end
  for _,key in ipairs({"<Esc>","<C-g>","<CR>","<C-c>"}) do bind(key,close) end
  bind("<C-u>",function() api.nvim_buf_set_lines(s.input,0,-1,false,{""}); render() end)
  for key,cmd in pairs({["<C-d>"]="normal! \004",["<C-b>"]="normal! \021",["<PageUp>"]="normal! \021",["<PageDown>"]="normal! \004"}) do
    bind(key,function() api.nvim_win_call(s.results,function() vim.cmd(cmd) end) end)
  end
  api.nvim_create_autocmd({"TextChangedI","TextChanged"}, {buffer=s.input,callback=render})
  api.nvim_create_autocmd("WinLeave",{buffer=s.input,once=true,callback=function()
    vim.schedule(function() if active == s then close() end end)
  end})
  render()
  api.nvim_win_set_cursor(s.prompt,{1,#line})
  vim.cmd("startinsert!")
end

return M
