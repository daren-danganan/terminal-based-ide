return function(T)
  local test, eq, wait = T.test, T.eq, T.wait
  if T.win then return end -- the stand-in is a Unix script

  local function start(opts)
    opts = opts or {}
    local log = T.tmp .. "/claude.log"
    vim.fn.delete(log)
    vim.fn.mkdir(T.tmp .. "/bin", "p")
    vim.fn.writefile(vim.fn.readfile(T.root .. "/tests/fixtures/claude.js"), T.tmp .. "/bin/claude")
    vim.uv.fs_chmod(T.tmp .. "/bin/claude", tonumber("755", 8))
    local node = vim.fn.json_decode(vim.fn.readfile(T.root .. "/state/found.json")).node
    local ide = T.start({
      cwd = opts.cwd,
      settings = opts.settings,
      env = { PATH = T.tmp .. "/bin:" .. node .. ":" .. vim.env.PATH, STUB_LOG = log, STUB_EDIT = opts.edit },
    })
    return ide, function() return vim.fn.filereadable(log) == 1 and table.concat(vim.fn.readfile(log), "\n") or "" end
  end

  test("Space a c opens Claude Code in a pane, in this folder, with your environment", function()
    local file = T.write("project/a.txt", "a")
    local ide, log = start({ cwd = vim.fs.dirname(file) })
    ide.call("nvim_command", "edit a.txt")
    ide.keys("<Space>ac")
    wait("Claude to start", function() return log():find("connected") end)
    eq(true, log():find('"cwd":"[^"]*/project"') ~= nil, "started in the project")
    eq(true, log():find('"xdg":null') ~= nil, "your own environment")
    wait("typing goes to Claude", function() return ide.mode() == "t" end)
    ide.keys("<C-h>")
    wait("Ctrl+h goes back to the file", function() return ide.lua("return vim.fn.expand('%:t')") == "a.txt" end)
  end)

  test("Space a s sends the selected lines to Claude Code", function()
    local ide, log = start()
    ide.call("nvim_command", "edit " .. T.write("sel.txt", "one\ntwo\nthree"))
    ide.keys("<Space>ac")
    wait("Claude to start", function() return log():find("connected") end)
    ide.keys("<C-h>")
    wait("the file", function() return ide.mode() == "n" end)
    ide.keys("ggjVj<Space>as")
    local mention = wait("the selection", function() return log():match("got ([^\n]*at_mentioned[^\n]*)") end)
    local params = vim.json.decode(mention).params
    eq({ "sel.txt", 1, 2 }, { vim.fs.basename(params.filePath), params.lineStart, params.lineEnd }, "selection")
  end)

  for key, want in pairs({ aa = "FILE_SAVED", ad = "DIFF_REJECTED" }) do
    test("an edit by Claude Code waits as a diff until Space " .. key, function()
      local file = T.write(key .. ".txt", "original")
      local ide, log = start({ edit = file })
      ide.call("nvim_command", "edit " .. file)
      ide.keys("<Space>ac")
      wait("the diff", function()
        return ide.lua("return #vim.tbl_filter(function(w) return vim.wo[w].diff end, vim.api.nvim_list_wins())") == 2
      end)
      eq({ "original" }, vim.fn.readfile(file), "file before a decision")
      ide.lua([[for _, w in ipairs(vim.api.nvim_list_wins()) do
        if vim.wo[w].diff and vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w), 0, 1, false)[1] == "proposed" then vim.api.nvim_set_current_win(w) end end]])
      wait("normal mode", function() return ide.mode() == "n" end)
      ide.keys("<Space>" .. key)
      wait("the answer", function() return log():find(want, 1, true) end)
    end)
  end

  test("without Claude Code installed, Space a c says so", function()
    local ide = T.start({ settings = "return { claude = '/nowhere/claude' }" })
    vim.wait(500) -- for the notification plugin to load
    ide.lua("_G.said = {} vim.notify = function(m) table.insert(_G.said, m) end")
    ide.keys("<Space>ac")
    wait("a message", function() return ide.lua("return _G.said[1] or ''"):find("Claude Code is not installed", 1, true) end)
  end)

  test("Claude Code can be switched off for one computer", function()
    local ide = start({ settings = "return { claude = false }" })
    eq("", ide.lua("return vim.fn.maparg('<Space>ac', 'n')"), "shortcut")
    eq(0, ide.lua("return vim.fn.exists(':ClaudeCode')"), "command")
  end)
end
