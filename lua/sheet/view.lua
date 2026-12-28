-- Presentation only. The catalog and lookup results are never rewritten.
local M = {}
local cells = vim.fn.strdisplaywidth

-- Keep comment markers visible. Skip quoted strings, URLs and shell expansions.
local slash = {golang=true,rust=true,c=true,cpp=true,javascript=true,nodejs=true,
  terraform=true,alloy=true,bevy=true,wgpu=true,tokio=true,mongodb=true}
local function annotation(line,topic)
  local quote, escaped
  for i=1,#line do
    local ch = line:sub(i,i)
    if escaped then escaped = false
    elseif ch == "\\" then escaped = true
    elseif quote then
      if ch == quote then quote = nil end
    elseif ch == '"' or ch == "'" or ch == "`" then quote = ch
    elseif i == 1 or line:sub(i-1,i-1):match("%s") then
      if line:find("^#%s",i) or (slash[topic] and line:find("^//%s",i))
        or ((topic == "postgres" or topic == "sheet") and line:find("^%-%-%s",i)) then
        return i
      end
    end
  end
end

local function body(card, width)
  local rows = {}
  for _,line in ipairs(vim.split(card.syntax:gsub("\n+$",""),"\n")) do
    local at = annotation(line,card.topic)
    if at then
      local code = line:sub(1,at-1):gsub("%s+$","")
      if code ~= "" then rows[#rows+1] = {code} end
      rows[#rows+1] = {code == "" and line or line:sub(at),true}
    else
      rows[#rows+1] = {line}
    end
  end
  if not width then return rows end
  -- Only comparison columns need manual wrapping. Never split a UTF-8 character.
  local wrapped = {}
  for _,row in ipairs(rows) do
    local line = row[1]:gsub("\t","  ")
    while cells(line) > width do
      local chars = vim.fn.strchars(line)
      local lo,hi = 1,math.min(width,chars)
      while lo < hi do
        local mid = math.ceil((lo+hi)/2)
        if cells(vim.fn.strcharpart(line,0,mid)) <= width then lo = mid else hi = mid-1 end
      end
      local chunk = vim.fn.strcharpart(line,0,lo)
      local stop = chunk:match(".*%S()%s")
      if stop then chunk = chunk:sub(1,stop-1) end
      wrapped[#wrapped+1] = {chunk,row[2]}
      line = "  "..line:sub(#chunk+1):gsub("^%s+","")
    end
    wrapped[#wrapped+1] = {line,row[2]}
  end
  return wrapped
end

function M.cards(lines,cards,width,base,focus)
  local heads,hints = {},{}
  local function title(i)
    return ("  %02d  %s"):format(base+i,cards[i].name)
  end
  local function append(left,right)
    local text = "  "..left[1]
    if left[2] then hints[#hints+1] = {#lines,0,#text} end
    if right then
      text = text..string.rep(" ",math.max(1,math.floor(width/2)-cells(text))).."│  "
      if right[2] then hints[#hints+1] = {#lines,#text,#text+#right[1]} end
      text = text..right[1]
    end
    lines[#lines+1] = text
  end
  local paired = width >= 80 and not focus and #cards == 2 and cards[1].comparison
    and cards[1].name:match("^%S+") ~= cards[2].name:match("^%S+")
    and math.max(cells(title(1)),cells(title(2))) < math.floor(width/2)-1
  for i,c in ipairs(cards) do
    if #lines > 0 then lines[#lines+1] = "" end
    heads[#heads+1] = #lines
    if paired then
      local half = math.floor(width/2)
      lines[#lines+1] = title(1)..string.rep(" ",half-cells(title(1))).."│"..title(2)
      local a,b = body(c,half-3),body(cards[2],half-3)
      for j=1,math.max(#a,#b) do append(a[j] or {""},b[j] or {""}) end
      break
    end
    lines[#lines+1] = title(i)
    if not focus or i == focus then
      for _,row in ipairs(body(c)) do append(row) end
    end
  end
  return heads,hints
end

return M
