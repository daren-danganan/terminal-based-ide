return function(T)
  local test, eq, wait = T.test, T.eq, T.wait
  local function file(ide, name, text)
    ide.call("nvim_command", "edit " .. T.write(name, text))
    ide.call("nvim_command", "normal! gg0")
  end

  test("Ctrl+/ comments, and so does Ctrl+_ from older terminals", function()
    local ide = T.start()
    file(ide, "c.py", "x = 1")
    ide.keys("<C-/>")
    wait("a comment", function() return ide.text() == "# x = 1" end)
    ide.keys("<C-_>")
    wait("no comment", function() return ide.text() == "x = 1" end)
  end)

  test("Alt+arrows move lines and Shift+Alt+Down copies one", function()
    local ide = T.start()
    file(ide, "m.txt", "a\nb")
    ide.keys("<M-Down>")
    wait("moved", function() return ide.text() == "b\na" end)
    ide.keys("<M-S-Down>")
    wait("copied", function() return ide.text() == "b\na\na" end)
  end)

  test("Alt+d adds a cursor at the next match", function()
    local ide = T.start()
    file(ide, "d.txt", "one x\none y\none z")
    ide.keys("<M-d>")
    vim.wait(200)
    ide.keys("ciwtwo<Esc>")
    wait("two edits", function() return ide.text() == "two x\ntwo y\none z" end)
  end)

  test("Ctrl+Shift+l edits every match", function()
    local ide = T.start()
    file(ide, "l.txt", "one x\none y\none z")
    ide.keys("<C-S-l>")
    vim.wait(200)
    ide.keys("ciwtwo<Esc>")
    wait("three edits", function() return ide.text() == "two x\ntwo y\ntwo z" end)
  end)

  test("Ctrl+s saves", function()
    local ide = T.start()
    file(ide, "s.txt", "a")
    ide.keys("ob<C-s>")
    wait("saved", function() return #vim.fn.readfile(T.tmp .. "/s.txt") == 2 end)
  end)

  test("Ctrl+p opens the file finder", function()
    local ide = T.start()
    ide.keys("<C-p>")
    wait("the finder", function() return ide.lua("return vim.bo.filetype") == "snacks_picker_input" end)
  end)

  test("VS Code keys stay out of shells", function()
    local ide = T.start({ args = { "+NvShell" } })
    local taken = ide.lua([[
      local keys = { "<C-p>", "<C-f>", "<C-b>", "<C-s>", "<C-z>", "<C-c>", "<C-t>", "<C-/>", "<C-_>", "<C-a>", "<C-d>", "<Esc>" }
      return vim.tbl_filter(function(k) return vim.fn.maparg(k, "t") ~= "" or vim.fn.maparg(k, "t", false, true).callback ~= nil end, keys)]])
    eq({}, taken, "keys taken from the shell")
  end)
end
