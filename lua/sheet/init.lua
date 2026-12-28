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
    c.topic = name
    t.keys[c.name:lower()] = c
    if c.name:find("%s") then
      for _,alias in ipairs(c.alias or {}) do
        if not alias:find("%s") then c.short_key = alias; break end
      end
    end
    for _, alias in ipairs(c.alias or {}) do t.keys[alias:lower()] = c end
  end
  -- Build one menu per topic from registered keys, never from snippet text.
  t.roots, t.children, t.labels = {}, {}, {}
  local nested, owner = {}, {}
  for _,c in ipairs(t.rows) do
    local tool,verb = c.name:match("^([^-]+)%-(.+)$")
    if tool and manifest[tool] == name then t.labels[c] = verb end
    local parent = c.name:match("^(.+)%-ops$")
    if parent and t.keys[parent] and c.include then
      nested[c] = true
      local list = {}
      for _,member in ipairs(c.include) do
        local child = t.keys[member]
        local suffix = child.name:match("^[^-]+%-(.+)$")
        if suffix then
          list[#list+1] = {name=suffix,original=child}
          nested[child],owner[child] = true,t.keys[parent]
        end
      end
      t.children[t.keys[parent]] = list
    end
  end
  -- Other two-word operations use their existing aliases (e.g. linux net ip).
  for _,c in ipairs(t.rows) do
    local added = {}
    for _,alias in ipairs(c.alias or {}) do
      local key,verb = alias:match("^(%S+) (%S+)$")
      local parent = t.keys[key]
      if parent and parent ~= c and not added[parent] and not t.keys[parent.name.."-ops"] then
        local list = (owner[c] and t.children[owner[c]]) or t.children[parent] or {}
        if not owner[c] then list[#list+1] = {name=verb,original=c} end
        t.children[parent],added[parent] = list,true
        if c.name == key.."-"..verb then nested[c] = true end
      end
    end
  end
  for _,c in ipairs(t.rows) do
    if not nested[c] then t.roots[#t.roots+1] = c end
  end
  cache[name] = t
  return t
end

local themes = require("sheet.themes")
local view = require("sheet.view")
local saved
local config = { quiet = false, theme = vim.o.background == "light" and "ice" or "sage", layout = "float", side = "right", width = 48, blend = 16, color = true, cards = true, max_cards = 3, suggestions = "fill" }
function M.setup(opts)
  local next_config = vim.tbl_extend("force", config, opts or {})
  local n = next_config.max_cards
  assert(type(n) == "number" and n >= 1 and n % 1 == 0, "sheet: max_cards must be a positive integer")
  local count = next_config.suggestions
  assert(count == "fill" or (type(count) == "number" and count >= 1 and count % 1 == 0),
    "sheet: suggestions must be fill or a positive integer")
  themes.resolve(next_config.theme)
  config = next_config
  assert(config.side == "left" or config.side == "right", "sheet: invalid side")
  assert(config.layout == "float" or config.layout == "sidebar", "sheet: invalid layout")
end

-- Score short keys, never scan snippet bodies on the typing path.
local function score(key, q)
  if key == q then return 0 end
  if q == "" then return 1 end
  if vim.startswith(key, q) then return 10 + #key end
  local at = key:find(q, 1, true)
  if at then return 100 + at + #key end
  if #q < 2 then return end
  local p = 0
  for i = 1, #q do
    p = key:find(q:sub(i,i), p+1, true)
    if not p then return end
  end
  return 200 + p + #key
end

local rows_per_column = 3
local function capacity(width)
  local fit = rows_per_column * math.max(1,math.floor(width/11))
  return config.suggestions == "fill" and fit or math.min(fit,config.suggestions)
end

local function rank(rows, q, limit)
  local list = {}
  for _,c in ipairs(rows) do
    local best = score(c.name:lower(), q)
    for _,a in ipairs(c.alias or {}) do
      local value = score(a:lower(), q)
      -- Prefer a command prefix over a shorter alias, retaining exact aliases.
      if value and value > 1 and value < 100 then value = value + 4 end
      if value and (not best or value < best) then best = value end
    end
    if best then
      local pos = #list+1
      while pos > 1 and list[pos-1].value > best do pos = pos-1 end
      if pos <= limit then
        table.insert(list, pos, { card=c, value=best })
        list[limit+1] = nil
      end
    end
  end
  return list
end

local langs, parents
local function languages()
  if langs then return langs end
  manifest = read("index")
  parents = read("parents")
  local by = {}
  for alias,name in pairs(manifest) do
    by[name] = by[name] or {name=name,alias={}}
    table.insert(by[name].alias,alias)
  end
  langs = vim.tbl_values(by)
  table.sort(langs,function(a,b) return a.name < b.name end)
  return langs
end

-- Build once from the manifest. Opening help never loads topic bodies.
local directory
local function topic_help(available)
  if not directory then
    local total = #available
    for _ in pairs(parents) do total = total-1 end
    local lines = {("  %d topics  ·  go help for keys"):format(total),
      "  Ctrl-D/B scroll  ·  Ctrl-U clear", ""}
    for _,row in ipairs(available) do
      if not parents[row.name] then
        local aliases = {}
        for _,alias in ipairs(row.alias) do
          if alias ~= row.name then aliases[#aliases+1] = alias end
        end
        table.sort(aliases)
        local suffix = #aliases > 0 and ("  ·  "..table.concat(aliases,", ")) or ""
        lines[#lines+1] = "  "..row.name..suffix
      end
    end
    directory = table.concat(lines,"\n")
  end
  return directory
end

local function paginate(hits,page,choices,missing)
  local size = config.max_cards
  local pages = math.max(1,math.ceil(#hits/size))
  local current = ((page or 1)-1)%pages+1
  local first = (current-1)*size
  local visible = {}
  for j=first+1,math.min(first+size,#hits) do visible[#visible+1] = hits[j] end
  local note = pages > 1 and ("  %d/%d"):format(current,pages) or ""
  if #missing > 0 then note = note.."  Unknown: "..table.concat(missing,", ") end
  return visible,note,choices,current,pages
end

-- Compare shared keys without copying snippets into a second catalog.
local function compare(rest, page, suggest, choices)
  local a,b,key = rest:match("^(%S*)%s*(%S*)%s*(.*)$")
  local left,right = manifest[a],manifest[b]
  if not left or not right then
    suggest(languages(),left and b or a,left and ("cmp "..a.." ") or "cmp ")
    return {},"cmp go rust struct",choices
  end
  if left == right then return {},"Choose different topics",choices end
  local x,y = topic(left),topic(right)
  key = key:gsub("%s+$",""):gsub("%s+"," ")
  if not x.keys[key] or not y.keys[key] then
    local common = {}
    for k in pairs(x.keys) do
      if y.keys[k] then common[#common+1] = {name=k} end
    end
    table.sort(common,function(i,j) return i.name < j.name end)
    suggest(common,key,"cmp "..a.." "..b.." ")
    return {},key == "" and "Choose a shared key" or "No shared match · Tab to complete",choices
  end
  local hits = {}
  local function side(t,label)
    local c = t.keys[key]
    for _,member in ipairs(c.include or {c.name}) do
      local item = t.keys[member]
      hits[#hits+1] = {name=label.." / "..item.name,syntax=item.syntax,comparison=true,topic=item.topic}
    end
  end
  side(x,a)
  side(y,b)
  return paginate(hits,page,choices,{})
end

-- Return preview cards, a status message and replacements for the last token.
function M.lookup(query, selection, page, width)
  local limit = capacity(width or api.nvim_win_get_width(0))
  local available = languages()
  local lang, rest = query:lower():match("^%s*(%S+)%s*(.*)$")
  if not lang or (rest == "" and (lang == "help" or lang == "list" or lang == "--help")) then
    return {},topic_help(available),{}
  end
  local name = manifest[lang]
  local choices = {}
  local function suggest(rows, q, prefix, catalog)
    for _,hit in ipairs(rank(rows,q,limit)) do
      local c = hit.card
      local label = catalog and catalog.labels[c] or c.short_key or c.name
      local key = catalog and catalog.keys[label] == c and label or c.name
      choices[#choices+1] = {label=label,match=q,text=prefix..key.." ",card=c.original or c}
    end
  end
  if lang == "compare" or lang == "cmp" then return compare(rest,page,suggest,choices) end
  if not name then
    suggest(available,lang,"")
    return {}, "Choose a topic",choices
  end
  -- Keep bare parent cards intact. A following word selects the tool.
  local tool, subquery = rest:match("^(%S+)%s+(.*)$")
  if tool and parents[tool] == name then
    lang, name, rest = lang.." "..tool, tool, subquery
  end
  local t, hits, seen, missing = topic(name), {}, {}, {}
  local function add(c)
    if seen[c.name] then return end
    seen[c.name] = true
    if c.include then
      for _,k in ipairs(c.include) do add(t.keys[k:lower()]) end
    else hits[#hits+1] = c end
  end
  if rest == "help" then
    local keys = {}
    for _,c in ipairs(t.rows) do keys[#keys+1] = c.name end
    local tools = {}
    for child,parent in pairs(parents) do
      if parent == name then tools[#tools+1] = child end
    end
    table.sort(tools)
    local hint = #tools > 0 and ("Tools · "..table.concat(tools,"  ").."\n") or ""
    return {},hint..table.concat(keys,"   "),choices
  end
  local full = t.keys[rest:gsub("%s+$","")]
  if full and full.short_key then
    add(full)
    return paginate(hits,page,choices,missing)
  end
  local words = {}
  for pos,key in rest:gmatch("()([^,%s]+)") do
    words[#words+1] = {pos=pos,key=key}
  end
  local function prefix(i)
    return lang.." "..rest:sub(1,words[i].pos-1)
  end
  local function preview()
    if #choices == 0 then return false end
    local idx = ((selection or 1)-1)%#choices+1
    add(choices[idx].card)
    return true
  end
  local function operations(k,fragment,start)
    local base = t.keys[k]
    local ops = t.children[base]
    if not ops then return end
    local offset = #choices
    suggest(ops,fragment,start)
    for j=offset+1,#choices do
      local choice = choices[j]
      if t.keys[k.." "..choice.label] ~= choice.card then
        choice.text = start:gsub("[^,%s]+%s+$","")..choice.card.name.." "
      end
    end
  end
  local i = 1
  while i <= #words do
    local k,nextword = words[i].key,words[i+1]
    local pair
    if nextword and not rest:sub(words[i].pos,nextword.pos-1):find(",") then
      pair = k.." "..nextword.key
    end
    if pair and t.keys[pair] then
      add(t.keys[pair])
      i = i+2
    elseif pair and i+1 == #words and not rest:match("[,%s]$") and
      (not t.keys[nextword.key] or #nextword.key == 1) then
      operations(k,nextword.key,prefix(i+1))
      if preview() then i = i+2 else
        if t.keys[k] then add(t.keys[k]) else missing[#missing+1] = k end
        i = i+1
      end
    else
      local exact = t.keys[k]
      if i == #words and not rest:match("[,%s]$") then
        if exact and t.children[exact] then
          operations(k,"",prefix(i)..k.." ")
          if (selection or 1) == 1 or not preview() then add(exact) end
        else
          suggest(t.rows,k,prefix(i),t)
          local first = choices[1]
          if first and #k >= 2 and t.children[first.card] and vim.startswith(first.label,k) then
            choices = {first}
            operations(first.label,"",first.text)
            while #choices > limit do table.remove(choices) end
          end
          if not preview() then missing[#missing+1] = k end
        end
      elseif exact then add(exact)
      else missing[#missing+1] = k end
      i = i+1
    end
  end
  if #words == 0 or rest:match("[,%s]$") then
    local start = lang.." "..rest
    if #words > 0 and not rest:match(",%s*$") then
      operations(words[#words].key,"",start)
    end
    if #choices == 0 then suggest(t.roots,"",start,t) end
  end
  return paginate(hits,page,choices,missing)
end

-- Reuse the two existing windows. Only two range marks per card.
local ns = api.nvim_create_namespace("sheet.preview")
local function palette()
  if active and config.cards then
    themes.apply(config.theme,active.prompt,active.results)
  end
end

function M.theme(name)
  if name and name ~= "" then
    config.theme = themes.resolve(name)
    palette()
    if active then active.chrome() end
  end
  return config.theme
end

local function cycle(step)
  local name = M.theme(themes.resolve(config.theme,step))
  api.nvim_echo({{"Sheet · "..name}},false,{})
end

local function decorate(buf,lines,heads)
  for i,row in ipairs(heads) do
    local stop = heads[i+1] and heads[i+1]-1 or #lines
    api.nvim_buf_set_extmark(buf,ns,row,0,{
      line_hl_group="SheetHeading",priority=150,
    })
    api.nvim_buf_add_highlight(buf,ns,"SheetNumber",row,0,5)
    if stop > row+1 then api.nvim_buf_set_extmark(buf,ns,row+1,0,{
      end_row=stop,end_col=0,hl_group="SheetCard",hl_eol=true,priority=50,
    }) end
  end
end

local function style(w, prompt, floating)
  local opt = vim.wo[w]
  opt.number, opt.relativenumber, opt.signcolumn = false,false,"no"
  opt.wrap, opt.foldcolumn, opt.cursorline = not prompt,"0",false
  opt.spell, opt.list, opt.colorcolumn = false,false,""
  if not prompt then
    opt.linebreak, opt.breakindent, opt.breakindentopt = true,true,"shift:2,min:8"
  end
  if floating then
    opt.winblend = config.blend
  else
    opt.winfixwidth = true
    if not config.cards then
      api.nvim_set_hl(0,"SheetDock",{bg="NONE",default=true})
      opt.winhighlight = "Normal:SheetDock,NormalNC:SheetDock,WinSeparator:FloatBorder"
    end
  end
end

-- Sidebar splits trigger 'equalalways'. Protect only live terminal windows
-- during each layout change, so a manual resize between toggles still wins.
local function preserve_heights(dock, change)
  if not dock then return change() end
  local terminals = {}
  for _,win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local buf = api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "terminal" and api.nvim_win_get_config(win).relative == "" then
      terminals[win] = {buf=buf,height=api.nvim_win_get_height(win),fixed=vim.wo[win].winfixheight}
      vim.wo[win].winfixheight = true
    end
  end
  local ok,err = pcall(change)
  for win,t in pairs(terminals) do
    if api.nvim_win_is_valid(win) then
      vim.wo[win].winfixheight = t.fixed
      if api.nvim_win_get_buf(win) == t.buf and api.nvim_win_get_height(win) ~= t.height then
        pcall(api.nvim_win_set_height,win,t.height)
      end
    end
  end
  if not ok then error(err,0) end
end

local function close()
  local s = active
  if not s then return end
  active = nil
  if api.nvim_buf_is_valid(s.input) then last = api.nvim_buf_get_lines(s.input,0,1,false)[1] or "" end
  if api.nvim_win_is_valid(s.results) then
    saved = {selected=s.selected,page=s.page,focus=s.focus,
      view=api.nvim_win_call(s.results,vim.fn.winsaveview)}
  end
  local here = api.nvim_get_current_win()
  if here == s.prompt then vim.cmd("stopinsert") end
  if (here == s.prompt or here == s.results) and api.nvim_win_is_valid(s.origin) then
    api.nvim_set_current_win(s.origin)
  end
  preserve_heights(s.dock,function()
    for _,w in ipairs({s.prompt,s.results}) do
      if api.nvim_win_is_valid(w) then
        if not pcall(api.nvim_win_close,w,true) then
          api.nvim_win_set_buf(w,api.nvim_create_buf(true,false))
        end
      end
    end
  end)
end

local function scratch()
  local b = api.nvim_create_buf(false,true)
  vim.bo[b].bufhidden = "wipe"
  vim.bo[b].filetype = "sheet"
  vim.b[b].completion = false
  return b
end

-- Use the runtime syntax files without changing filetype or starting an LSP.
local syntax = {
  golang="go", rust="rust", python="python", bash="sh", linux="sh",
  c="c", cpp="cpp", javascript="javascript", nodejs="javascript",
  ansible="yaml", terraform="terraform", git="sh", kubernetes="sh",
  docker="sh", packages="sh", postgres="sql", mongodb="javascript",
}

local function colorize(s,q)
  local lang = manifest and manifest[q:lower():match("^%s*(%S+)")]
  local target = config.color and syntax[lang] or ""
  if target == s.syntax then return end
  s.syntax = target
  vim.bo[s.output].syntax = target == "" and "OFF" or target
end

function M.color()
  config.color = not config.color
  if active then colorize(active,active.query) end
  return config.color
end

-- Fill down, then across, so Down and Tab follow the original rank order.
-- Screen cells determine padding, but highlights use byte offsets.
local function grid(choices,selected,width)
  local lines,marks = {},{}
  -- Pack complete columns and move the visible range with the selection.
  -- Long labels cost a column instead of turning into identical prefixes.
  local widths, first, last, used = {}, 1, 0, 0
  local markerWidth = vim.fn.strdisplaywidth("›")
  for start=1,#choices,rows_per_column do
    local stop = math.min(#choices,start+rows_per_column-1)
    local need = 0
    for j=start,stop do
      need = math.max(need,vim.fn.strdisplaywidth(choices[j].label)+markerWidth+1)
    end
    if used+need > width and used > 0 then
      if selected < start then break end
      widths,first,used = {},start,0
    end
    widths[#widths+1] = math.min(need,width)
    used,last = used+math.min(need,width),stop
  end
  for i=first,last do
    local item = choices[i]
    local row = (i-first)%rows_per_column+1
    local prefix = lines[row] or ""
    local cell = widths[math.floor((i-first)/rows_per_column)+1]+math.floor((width-used)/#widths)
    local marker = i == selected and "›" or string.rep(" ",markerWidth)
    local label = item.label
    local room = cell-markerWidth-1
    if room > 0 then
      if vim.fn.strdisplaywidth(label) > room then
        local tail = math.floor(room/2)
        local head = room-tail-1
        local len = vim.fn.strchars(label)
        repeat
          label = vim.fn.strcharpart(item.label,0,head).."…"..vim.fn.strcharpart(item.label,len-tail)
          if head > tail then head = head-1 else tail = tail-1 end
        until vim.fn.strdisplaywidth(label) <= room or tail < 0
      end
      local text = marker..label
      local hit = item.match ~= "" and label:lower():find(item.match,1,true)
      marks[#marks+1] = {row-1,#prefix,#prefix+#text,i,
        hit and #prefix+#marker+hit-1, #item.match}
      local pad = i+rows_per_column <= last and cell-vim.fn.strdisplaywidth(text) or 0
      lines[row] = prefix..text..string.rep(" ",pad)
    end
  end
  return lines,marks
end

local function open(query)
  local dock = config.layout == "sidebar"
  local width = math.min(96,vim.o.columns-6)
  local height = math.min(28,vim.o.lines-10)
  if width < 22 or height < 3 then return vim.notify("Sheet needs a larger window") end
  if dock and vim.o.columns < 50 then return vim.notify("Use :SheetFloat on narrow screens") end
  local s = {dock=dock,origin=api.nvim_get_current_win(), selected=1, input=scratch(), output=scratch()}
  if dock then
    local target = math.min(config.width,math.floor(vim.o.columns*0.46))
    preserve_heights(true,function()
      local side = config.side == "left" and "topleft" or "botright"
      vim.cmd("noautocmd "..side.." vertical "..target.."split")
      s.results = api.nvim_get_current_win()
      api.nvim_win_set_buf(s.results,s.output)
      vim.wo[s.results].winfixheight = false
      vim.cmd("noautocmd aboveleft 1split")
      s.prompt = api.nvim_get_current_win()
      api.nvim_win_set_buf(s.prompt,s.input)
      vim.wo[s.prompt].winfixheight = true

    end)
    -- Splitting the prompt or restoring other windows can redistribute the columns.
    -- Resize the shared column after both splits exist, before locking their width.
    if api.nvim_win_get_width(s.prompt) ~= target then
      api.nvim_win_set_width(s.prompt,target)
    end
  else
    local top = math.max(0,math.floor((vim.o.lines-height-6)/2))
    local function float(b,row,h,enter)
      return api.nvim_open_win(b,enter,{
        relative="editor",row=row,col=math.floor((vim.o.columns-width-2)/2),
        width=width,height=h,style="minimal",focusable=enter,
        border=enter and {"╭","─","╮","│","","","","│"} or {"├","─","┤","│","╯","─","╰","│"}
      })
    end
    s.results = float(s.output,top+2,height,false)
    s.prompt = float(s.input,top,1,true)
  end
  style(s.results,false,not dock)
  style(s.prompt,true,not dock)
  active = s
  palette()
  local refresh = api.nvim_create_autocmd("ColorScheme",{callback=palette})
  api.nvim_create_autocmd("BufWipeout",{buffer=s.input,once=true,callback=function()
    pcall(api.nvim_del_autocmd,refresh)
  end})
  local function chrome()
    local quiet = config.quiet
    if dock then
      vim.wo[s.prompt].statusline = quiet and " Sheet" or " Sheet    Tab complete   Alt-M ↗"
      vim.wo[s.results].statusline = quiet and " " or " Alt-Z focus  Alt-Q quiet  Esc"
    else
      api.nvim_win_set_config(s.prompt,{title=" Sheet · "..config.theme.." "})
      local hint = " Tab complete   Alt-Z focus   Alt-Q quiet   Alt-F dock   Esc close "
      api.nvim_win_set_config(s.results,{title=quiet and "" or hint:sub(1,width-2)})
    end
  end
  s.chrome = chrome
  chrome()
  local function render()
    if active ~= s then return end
    local q = api.nvim_buf_get_lines(s.input,0,1,false)[1] or ""
    if q ~= s.query then s.selected,s.query,s.page,s.focus = 1,q,1,nil end
    local width = api.nvim_win_get_width(s.results)
    s.width = width
    -- Keep a selected item reachable when docking a wide list on a narrow screen.
    local lookupWidth = math.max(width,math.ceil(s.selected/rows_per_column)*11)
    local ok,cards,note,choices,current = pcall(M.lookup,q,s.selected,s.page,lookupWidth)
    s.page = current or 1
    if not ok then note,cards,choices = tostring(cards),{},{} end
    if s.selected > #choices then s.selected = 1 end
    s.count = #cards
    if s.focus and s.focus > s.count then s.focus = nil end
    s.choices = choices
    local lines,marks = grid(choices,s.selected,width)
    local heads,hints = {},{}
    local styled = config.cards
    local header = styled and (#cards > 0 or #choices > 0)
    local headerRow = dock and #lines or 0
    if header then
      local path = (q:match("^%s*([^,%s]+)") or ""):upper()
      local second = q:match("^%s*%S+%s+([^,%s]+)")
      if second and #choices > 0 and choices[1].match == "" then path = path.." / "..second end
      if s.focus then path = path.."  ·  "..s.focus.."/"..s.count end
      table.insert(lines,headerRow+1,"  "..path..(note ~= "" and "   "..note or ""))
      if not dock then
        for _,mark in ipairs(marks) do mark[1] = mark[1]+1 end
      end
    elseif note ~= "" then
      vim.list_extend(lines,vim.split(note,"\n",{plain=true}))
    end
    local base = (s.page-1)*config.max_cards
    if styled then
      heads,hints = view.cards(lines,cards,width,base,s.focus)
    else
      for i,c in ipairs(cards) do
        if #lines > 0 then lines[#lines+1] = "" end
        heads[#heads+1] = #lines
        lines[#lines+1] = ("  %d  /  %s"):format(base+i,c.name)
        vim.list_extend(lines,vim.split(c.syntax:gsub("\n+$",""),"\n"))
      end
    end
    vim.bo[s.output].modifiable = true
    api.nvim_buf_set_lines(s.output,0,-1,false,lines)
    vim.bo[s.output].modifiable = false
    colorize(s,q)
    api.nvim_buf_clear_namespace(s.output,ns,0,-1)
    if header then api.nvim_buf_add_highlight(s.output,ns,"SheetHint",headerRow,0,-1) end
    for _,mark in ipairs(marks) do
      if mark[5] then
        api.nvim_buf_set_extmark(s.output,ns,mark[1],mark[5],{
          end_col=mark[5]+mark[6],hl_group=styled and "SheetMatch" or "Special",priority=170,hl_mode="combine"})
      end
      api.nvim_buf_add_highlight(s.output,ns,mark[4] == s.selected and (styled and "SheetSelected" or "PmenuSel") or (styled and "SheetHint" or "Comment"),mark[1],mark[2],mark[3])
    end
    if styled then
      decorate(s.output,lines,heads)
      for _,hint in ipairs(hints) do
        api.nvim_buf_set_extmark(s.output,ns,hint[1],hint[2],{
          end_col=hint[3],hl_group="SheetHint",priority=160,
        })
      end
    else
      for _,row in ipairs(heads) do api.nvim_buf_add_highlight(s.output,ns,"Title",row,0,-1) end
    end
    local line = s.focus and heads[s.focus] or 0
    api.nvim_win_call(s.results,function()
      vim.fn.winrestview({lnum=line+1,col=0,topline=line+1,skipcol=0})
    end)
  end
  s.render = render
  if dock and vim.fn.exists("##WinResized") == 1 then
    local resize = api.nvim_create_autocmd("WinResized",{callback=function()
      if active == s and api.nvim_win_is_valid(s.results) and api.nvim_win_is_valid(s.input)
          and api.nvim_win_get_width(s.results) ~= s.width then render() end
    end})
    api.nvim_create_autocmd("BufWipeout",{buffer=s.input,once=true,callback=function()
      pcall(api.nvim_del_autocmd,resize)
    end})
  end
  local function replace(text)
    api.nvim_buf_set_lines(s.input,0,-1,false,{text})
    api.nvim_win_set_cursor(s.prompt,{1,#text})
    render()
  end
  local function bind(key,fn)
    vim.keymap.set({"i","n"},key,fn,{buffer=s.input,nowait=true,silent=true})
  end
  local function resume()
    if not dock or not api.nvim_win_is_valid(s.origin) then return close() end
    vim.cmd("stopinsert")
    api.nvim_set_current_win(s.origin)
  end
  for _,key in ipairs({"<Esc>","<CR>"}) do bind(key,resume) end
  for _,key in ipairs({"<C-g>","<C-c>"}) do bind(key,close) end
  bind("<M-m>",function() M.toggle_layout("float") end)
  bind("<M-f>",function() M.toggle_layout("sidebar") end)
  bind("<M-z>",function()
    if not config.cards or s.count == 0 then return end
    s.focus = (s.focus or 0)+1
    if s.focus > s.count then s.focus = nil end
    render()
  end)
  bind("<M-q>",function() config.quiet = not config.quiet; chrome() end)
  bind("<M-c>",M.color)
  bind("<M-t>",function() cycle(1) end)
  bind("<M-y>",function() cycle(-1) end)
  bind("<C-u>",function() replace("") end)
  bind("<C-Right>",function() s.page = s.page+1; render() end)
  bind("<C-Left>",function() s.page = s.page-1; render() end)
  local function move(delta)
    s.page = 1
    if #s.choices == 0 then return end
    s.selected = (s.selected-1+delta)%#s.choices+1
    render()
  end
  for _,key in ipairs({"<Down>","<C-n>"}) do bind(key,function() move(1) end) end
  for _,key in ipairs({"<Up>","<C-p>"}) do bind(key,function() move(-1) end) end
  bind("<Tab>",function()
    render()
    local choice = s.choices[s.selected]
    if choice then replace(choice.text) end
  end)
  for key,cmd in pairs({["<C-d>"]="normal! \004",["<C-b>"]="normal! \021",["<PageUp>"]="normal! \021",["<PageDown>"]="normal! \004"}) do
    bind(key,function() api.nvim_win_call(s.results,function() vim.cmd(cmd) end) end)
  end
  api.nvim_create_autocmd({"TextChangedI","TextChanged","TextChangedP"},{buffer=s.input,callback=function()
    if api.nvim_buf_get_lines(s.input,0,1,false)[1] ~= s.query then render() end
  end})
  if not dock then
    api.nvim_create_autocmd("WinLeave",{buffer=s.input,callback=function()
      vim.schedule(function() if active == s and api.nvim_get_current_win() ~= s.prompt then close() end end)
    end})
  else
    vim.keymap.set("n","<CR>",function() M.focus() end,{buffer=s.output})
    vim.keymap.set("n","q",close,{buffer=s.output})
    api.nvim_create_autocmd("WinEnter",{buffer=s.input,callback=function()
      if active == s then vim.cmd("startinsert!") end
    end})
  end
  for _,b in ipairs({s.input,s.output}) do
    api.nvim_create_autocmd("BufWipeout",{buffer=b,once=true,callback=function()
      vim.schedule(function() if active == s then close() end end)
    end})
  end
  local restore = (not query or query == "") and saved
  if restore then
    s.query,s.selected,s.page,s.focus = last,restore.selected,restore.page,restore.focus
  end
  replace(query and query ~= "" and query or last)
  if restore then
    api.nvim_win_call(s.results,function() vim.fn.winrestview(restore.view) end)
  end
  vim.cmd("startinsert!")
end

function M.suggestions(value)
  if value ~= nil and value ~= "" then
    M.setup({suggestions=tonumber(value) or value})
    if active then active.selected = 1; active.render() end
  end
  return config.suggestions
end

function M.limit(value)
  if value ~= nil and value ~= "" then
    M.setup({max_cards=assert(tonumber(value),"sheet: expected a positive integer")})
    if active then
      active.page = 1
      active.render()
    end
  end
  return config.max_cards
end

function M.focus()
  if not active then return open() end
  local w = api.nvim_get_current_win()
  if w ~= active.prompt and w ~= active.results then active.origin = w end
  api.nvim_set_current_win(active.prompt)
  vim.cmd("startinsert!")
end

function M.layout(layout,side,query)
  close()
  M.setup({layout=layout,side=side or config.side})
  open(query)
end

function M.toggle_layout(layout)
  if active and active.dock == (layout == "sidebar") then return close() end
  M.layout(layout)
end

function M.toggle(query)
  if active then
    close()
    if not query or query == "" then return end
  end
  open(query)
end

return M
