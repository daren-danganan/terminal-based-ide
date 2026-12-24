return function(T)
  local test, eq, wait = T.test, T.eq, T.wait
  local function repo(name)
    local file = T.write(name .. "/a.txt", "one")
    local dir = vim.fs.dirname(file)
    local function git(...)
      return vim.system({ "git", ... }, { cwd = dir, text = true, env = { GIT_CONFIG_GLOBAL = T.tmp .. "/gitconfig" } }):wait().stdout
    end
    git("init", "-q") git("add", ".") git("commit", "-qm", "first")
    T.write(name .. "/a.txt", "two")
    return dir, git
  end
  local function screen(ide)
    return ide.lua([[local s = {} for r = 1, vim.o.lines do local t = {} for c = 1, vim.o.columns do t[c] = vim.fn.screenstring(r, c) end s[r] = table.concat(t) end return table.concat(s, "\n")]])
  end

  test("lazygit commits, and Ctrl+j stays with lazygit", function()
    local dir, git = repo("commit")
    local ide = T.start({ cwd = dir })
    ide.keys("<Space>gg")
    wait("lazygit", function() return screen(ide):find("a.txt", 1, true) and ide.mode() == "t" end)
    local pane = ide.call("nvim_get_current_win")
    ide.keys("<C-j>")
    vim.wait(200)
    eq(pane, ide.call("nvim_get_current_win"), "window")
    ide.keys("2a") -- Files panel, stage all
    wait("the file to be staged", function() return git("diff", "--cached", "--name-only") == "a.txt\n" end)
    ide.keys("c")
    wait("the commit box", function() return screen(ide):find("Commit summary", 1, true) end)
    ide.keys("second")
    wait("the text", function() return screen(ide):find("second", 1, true) end)
    ide.keys("<CR>")
    wait("the commit", function() return git("log", "-1", "--format=%s") == "second\n" end)
  end)

  test("a commit message from a shell opens here", function()
    local dir, git = repo("message")
    local ide = T.start({ cwd = dir, args = { "+NvShell" } })
    wait("a shell", function() return ide.mode() == "t" end)
    vim.wait(500)
    ide.keys("git commit -a<CR>")
    wait("the message", function() return ide.lua("return vim.bo.filetype") == "gitcommit" end)
    ide.keys("<Esc>ggOfrom here<Esc>:wq<CR>")
    wait("the commit", function() return git("log", "-1", "--format=%s") == "from here\n" end)
  end)

  test("changes can be reviewed side by side", function()
    local dir = repo("review")
    local ide = T.start({ cwd = dir })
    ide.keys("<Space>gv")
    wait("two diff panes", function()
      return ide.lua("return #vim.tbl_filter(function(w) return vim.wo[w].diff end, vim.api.nvim_tabpage_list_wins(0))") == 2
    end)
  end)
end
