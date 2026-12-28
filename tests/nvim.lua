local ok, err = pcall(function()
  vim.cmd("syntax enable")
  vim.opt.rtp:prepend(vim.fn.getcwd())
  vim.cmd("runtime plugin/sheet.lua")
  local sheet = require("sheet")
  local function check(q,want)
    local rows = sheet.lookup(q)
    local out = {}
    for _,c in ipairs(rows) do table.insert(out,c.name) end
    assert(table.concat(out," ")==want,q.." got "..table.concat(out," "))
  end
  for _,lang in ipairs({"go","rust","c"}) do
    for query,want in pairs({
      ["2d"]="2d-fixed 2d-dynamic 2d-flat", ["slc 2d"]="2d-dynamic",
      ["arr 2d"]="2d-fixed", ["matrix neighbors"]="2d-neighbors",
      ["net"]="net-dns net-addr net-cidr", ["socket"]="socket-tcp socket-udp socket-unix",
      ["tcp"]="socket-tcp tcp-listen tcp-timeout", ["tcp connect"]="socket-tcp",
      ["tcp frame"]="tcp-frame", ["udp recv"]="udp-recv",
      ["http"]="http-get http-post http-timeout", ["websocket read"]="ws-read",
      ["cuda launch"]="gpu-launch", ["kernel epoll"]="kernel-epoll",
      ["mem mmap"]="mem-mmap", ["builtin seq"]="builtin-seq",
    }) do check(lang.." "..query,want) end
    local _,_,menu = sheet.lookup(lang.." socket",1,1,35)
    assert(menu[1].label=="tcp" and menu[2].label=="udp" and menu[3].label=="unix")
    local _,_,ops = sheet.lookup(lang.." tcp fr",1,1,35)
    assert(ops[1].text == lang.." tcp frame ")
  end
  check("cmp go rust tcp frame","go / tcp-frame rust / tcp-frame")
  check("cmp c rust cuda launch","c / gpu-launch rust / gpu-launch")
  check("rust wgpu","wgpu-buffer wgpu-shader wgpu-dispatch")
  check("linux journ","journalctl")
  check("linux journalctl xe","journalctl-xe")
  for query, expected in pairs({
    ["linux journ"]="xe", ["k events"]="last", ["kubectl logs"]="latest",
    ["linux dmesg"]="follow", ["docker logs"]="oldest", ["logql logs"]="latest",
    ["go map"]="get", ["git"]="clone", ["linux net"]="ip",
  }) do
    local _,_,items = sheet.lookup(query,1,1,35)
    local found = false
    for _,item in ipairs(items) do
      if item.label == expected then found = true end
    end
    assert(found,query)
  end
  local _,_,root = sheet.lookup("kubectl",1,1,35)
  assert(#root==9 and root[5].text=="kubectl logs " and root[6].label=="events")
  check("k logs","logs-latest logs-oldest logs-follow")
  check("kubectl logs previous","logs-previous")
  check("k8s events","events-latest events-oldest events-follow")
  check("kubectl events last","events-last")
  check("linux logs latest","journalctl-latest dmesg-latest tail-latest")
  check("linux dmesg oldest","dmesg-oldest")
  check("linux journalctl follow","journalctl-follow")
  check("docker logs latest","logs-latest")
  check("logql logs oldest","logs-oldest")
  local _,_,event_ops = sheet.lookup("k events ")
  assert(event_ops[1].text == "k events latest ")
  check("sheet commands","open layout toggle")
  check("sheet SheetTheme","theme")
  check("sheet keys","toggle navigate focus")
  check("compare go rust struct","go / struct rust / struct")
  check("cmp go rs interface","go / interface rs / trait")
  check("cmp go bash map get","go / map-get bash / map-get")
  check("cmp sql mongo group","sql / group mongo / group")
  check("rust interface","trait")
  check("go trait","interface")
  check("cmp go rs ownership","")
  local _,_,suggestions = sheet.lookup("cmp go rs struc")
  assert(suggestions[1].text=="cmp go rs struct ")
  sheet.setup({max_cards=1})
  local second = sheet.lookup("cmp go rust struct",1,2)
  assert(#second==1 and second[1].name=="rust / struct")
  sheet.setup({max_cards=3})
  for _,lang in ipairs({"promql","logql","sql","mongo"}) do
    check(lang.." l1","start select filter")
    check(lang.." p95","p95")
  end
  for _,guide in ipairs({"latency","cpu","memory","network","telemetry","pending","leak","rust-slow","aws-timeout","gcp-timeout"}) do
    check("sre "..guide, guide.."-1 "..guide.."-2 "..guide.."-3")
    for step=1,3 do check("sre "..guide.." "..step,guide.."-"..step) end
  end
  check("promql p99","p99")
  check("logql json","json")
  check("traceql duration","duration")
  check("go http timeout","http-timeout")
  check("rust trait bound","trait-bound")
  check("bash json read","json-read")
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
  local manifest = vim.json.decode(table.concat(vim.fn.readfile("lua/sheet/data/index.json")))
  local _,directory = sheet.lookup("help")
  for _,q in ipairs({"","  ","HELP ","list","--help"}) do
    local cards,note,choices = sheet.lookup(q)
    assert(note==directory and #cards==0 and #choices==0)
  end
  local parents = vim.json.decode(table.concat(vim.fn.readfile("lua/sheet/data/parents.json")))
  for alias,name in pairs(manifest) do
    if parents[name] then
      assert(not directory:find("\n  "..name,1,true))
    else
      assert(directory:find("\n  "..name,1,true) and directory:find(alias,1,true),name)
    end
  end
  check("linux perf","performance")
  check("linux perf stat","stat")
  check("perf stat","stat")
  check("linux bpftrace net","net")
  check("linux packages apt","apt")
  check("pkg apt","apt")
  check("j2 loop","for while loop-index")
  check("jinja map get","map-get")
  check("alloy pipeline","source process write")
  check("alloy traces","receiver batch exporter")
  check("sd reliability","retry circuit-breaker bulkhead")
  check("patterns structural","adapter decorator proxy")
  local _,tools = sheet.lookup("linux perf help")
  assert(tools:find("flame"))
  local _,go_help = sheet.lookup("go help")
  assert(go_help:find("struct") and not go_help:find("topics"))
  for _,cmd in ipairs({"Sheet","SheetRight help"}) do
    vim.cmd(cmd)
    local found = false
    for _,w in ipairs(vim.api.nvim_list_wins()) do
      local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w),0,-1,false)
      if table.concat(lines,"\n")==directory then found = true end
    end
    assert(found,"missing topic list in "..cmd)
    sheet.toggle()
  end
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
  check("go map g","map-get")
  check("go map s","map-set")
  check("rust borr","borrow")
  check("rust brrw","borrow")
  check("go cond struc","cond struct")
  local _,_,choices = sheet.lookup("go map ")
  assert(choices[1].text=="go map get " and #choices==4)
  for _,case in ipairs({{18,3},{24,6},{35,9},{96,24}}) do
    local _,_,items = sheet.lookup("go ",1,1,case[1])
    assert(#items==case[2])
  end
  assert(not pcall(sheet.suggestions,"invalid"))
  vim.cmd("SheetSuggestions 5")
  local _,_,limited = sheet.lookup("go ",1,1,35)
  assert(#limited==5 and sheet.limit()==3)
  vim.cmd("SheetSuggestions fill")
  vim.cmd("SheetRight go map g")
  assert(vim.api.nvim_win_get_position(0)[2]>0)
  assert(vim.api.nvim_win_get_height(0)==1)
  local function key(lhs)
    local map = vim.fn.maparg(lhs,"i",false,true)
    assert(type(map.callback)=="function",lhs)
    map.callback()
  end
  key("<Tab>")
  assert(vim.api.nvim_get_current_line()=="go map get ")
  key("<Esc>")
  assert(vim.api.nvim_get_current_win()==win and #vim.api.nvim_list_wins()==3)
  vim.cmd("SheetFocus")
  key("<M-m>")
  assert(vim.api.nvim_win_get_config(0).relative=="editor")
  assert(vim.wo.winblend==16 and vim.api.nvim_get_current_line()=="go map get ")
  key("<M-f>")
  assert(vim.api.nvim_win_get_config(0).relative=="")
  assert(vim.api.nvim_get_current_line()=="go map get ")
  key("<M-f>")
  assert(vim.api.nvim_get_current_win()==win and #vim.api.nvim_list_wins()==1)
  vim.cmd("SheetLeft go co")
  assert(vim.api.nvim_win_get_position(0)[2]==0)
  key("<Down>")
  key("<Tab>")
  assert(vim.api.nvim_get_current_line()~="go co")
  key("<M-f>")
  assert(vim.api.nvim_get_current_line()=="original text" and #vim.api.nvim_list_wins()==1)
  for _,mode in ipairs({"n","i"}) do
    assert(vim.fn.maparg("<M-m>",mode):find("SheetToggleFloat"))
    assert(vim.fn.maparg("<M-f>",mode):find("SheetToggleSidebar"))
  end
  vim.cmd("SheetToggleFloat")
  assert(vim.api.nvim_win_get_config(0).relative=="editor")
  local out
  for _,w in ipairs(vim.api.nvim_list_wins()) do
    if w~=win and w~=vim.api.nvim_get_current_win() then out=vim.api.nvim_win_get_buf(w) end
  end
  assert(vim.bo[out].syntax=="go")
  key("<M-c>")
  assert(vim.bo[out].syntax=="OFF")
  vim.cmd("SheetColor")
  assert(vim.bo[out].syntax=="go")
  vim.api.nvim_buf_set_lines(0,0,-1,false,{"rust borrow"})
  vim.cmd("doautocmd TextChangedI")
  assert(vim.bo[out].syntax=="rust")
  key("<M-m>")
  assert(#vim.api.nvim_list_wins()==1)
  vim.cmd("SheetToggleSidebar")
  key("<Esc>")
  vim.cmd("SheetToggleFloat")
  assert(vim.api.nvim_win_get_config(0).relative=="editor")
  assert(vim.api.nvim_get_current_line()=="rust borrow")
  key("<M-m>")
  assert(vim.api.nvim_get_current_win()==win and #vim.api.nvim_list_wins()==1)
  check("linux net","ip ss curl")
  check("linux sys","uptime vmstat dmesg")
  check("linux proc","pgrep ps pidstat")
  check("linux cpu mpstat","mpstat")
  check("linux net curl","curl")
  check("linux iostat","iostat")
  assert(not pcall(sheet.limit,0) and not pcall(sheet.limit,"2.5"))
  assert(sheet.limit()==3)
  vim.cmd("SheetRight linux net")
  -- Command names can appear on every page in the completion grid. Assert on syntax.
  local function preview()
    for _,w in ipairs(vim.api.nvim_list_wins()) do
      if w~=win and w~=vim.api.nvim_get_current_win() then
        return table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w),0,-1,false)," ")
      end
    end
  end
  assert(preview():find("curl -sS",1,true) and not preview():find("traceroute -n",1,true))
  key("<C-Right>")
  assert(preview():find("traceroute -n",1,true))
  key("<C-Left>")
  assert(not preview():find("traceroute -n",1,true))
  vim.cmd("SheetLimit 6")
  assert(preview():find("traceroute -n",1,true) and sheet.limit()==6)
  vim.cmd("SheetLimit 1")
  check("linux net","ip")
  key("<C-Left>")
  assert(preview():find("traceroute -n",1,true))
  key("<M-f>")
  sheet.limit(3)
  local names = require("sheet.themes").names
  assert(#names >= 26)
  for _,cmd in ipairs({"SheetFloat","SheetRight"}) do
    vim.cmd(cmd.." linux net")
    key("<C-Right>")
    local before = preview()
    vim.cmd("SheetTheme sage")
    key("<M-y>")
    assert(sheet.theme()==names[#names])
    key("<M-t>")
    assert(sheet.theme()=="sage")
    local seen = {}
    for _,name in ipairs(names) do
      sheet.theme(name)
      local ns = vim.api.nvim_get_namespaces()["sheet.colors"]
      local bg = vim.api.nvim_get_hl(ns,{name="SheetCard"}).bg
      local fg = vim.api.nvim_get_hl(ns,{name="Normal"}).fg
      local pair = tostring(bg).."/"..tostring(fg)
      assert(bg and fg and not seen[pair])
      seen[pair] = true
      assert(preview()==before and vim.api.nvim_get_current_line()=="linux net")
    end
    assert(not pcall(sheet.theme,"missing") and sheet.theme()==names[#names])
    key("<C-g>")
  end
  -- Use a deliberately unequal split with a real Neovim terminal buffer.
  vim.cmd("botright 5new")
  local terminal = vim.api.nvim_get_current_win()
  vim.api.nvim_open_term(0,{})
  vim.api.nvim_set_current_win(win)
  for _,fixed in ipairs({false,true}) do
    vim.wo[terminal].winfixheight = fixed
    for _,cmd in ipairs({"SheetRight","SheetToggleSidebar","SheetLeft","SheetToggleFloat","SheetToggleSidebar","SheetToggleSidebar"}) do
      local height = vim.api.nvim_win_get_height(terminal)
      vim.cmd(cmd)
      assert(vim.api.nvim_win_get_height(terminal)==height,cmd.." resized terminal")
      assert(vim.wo[terminal].winfixheight==fixed,cmd.." changed winfixheight")
      if cmd=="SheetLeft" then vim.api.nvim_win_set_height(terminal,6) end
    end
  end
  vim.api.nvim_win_close(terminal,true)
  dofile("tests/view.lua")
  vim.cmd("SheetRight linux net")
  key("<C-Right>")
  key("<M-m>")
  assert(preview():find("traceroute -n",1,true),"lost page when undocking")
  key("<M-q>")
  key("<M-q>")
  key("<M-f>")
  assert(preview():find("traceroute -n",1,true),"lost page when docking")
  key("<C-g>")
  vim.cmd("SheetRight go for cond struct")
  local full = preview()
  key("<M-z>")
  assert(#preview() < #full)
  key("<M-z>")
  key("<M-z>")
  key("<M-z>")
  assert(preview() == full)
  key("<C-g>")
  vim.cmd("SheetFloat go map")
  key("<Down>")
  key("<M-f>")
  key("<Tab>")
  assert(vim.api.nvim_get_current_line()=="go map set ","lost selected operation")
  key("<C-g>")
  dofile("tests/sidebar.lua")
  print("Standalone lookup, completion and layout tests passed")
end)
if not ok then print(err); vim.cmd("cquit 1") end
vim.cmd("qa!")
