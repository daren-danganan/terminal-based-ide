return function(T)
  local test, eq, wait = T.test, T.eq, T.wait

  test("shells get your environment, not this folder's", function()
    local ide = T.start({ args = { "+NvShell" }, env = { XDG_CONFIG_HOME = "", MARK = "kept" } })
    wait("a shell", function() return ide.mode() == "t" end)
    vim.wait(500)
    ide.keys(T.win and "echo \"[$env:XDG_DATA_HOME][$env:MARK]\"<CR>" or 'echo "[$XDG_DATA_HOME][$MARK]"<CR>')
    wait("the output", function() return ide.text():find("\n[][kept]", 1, true) end)
  end)

  test("`nvim file` in a shell opens the file in this Neovim", function()
    local ide = T.start({ args = { "+NvShell" } })
    wait("a shell", function() return ide.mode() == "t" end)
    vim.wait(500)
    ide.keys("nvim " .. T.write("inner.txt", "hello") .. "<CR>")
    wait("the file in a new tab", function()
      return ide.lua("return vim.fn.expand('%:t')") == "inner.txt" and #ide.call("nvim_list_tabpages") == 2
    end)
  end)

  test("a new session greets you with the turtle, and other shells don't", function()
    if T.win then return "not on Windows" end
    local ide = T.start({ args = { "+NvShell" } })
    wait("the turtle above a prompt", function() return ide.text():find("▀▀▀\n\n%S") end)
    ide.lua("require('config.shell').open('vnew')")
    wait("a second shell", function() return ide.text():find("%S") end)
    eq(nil, ide.text():find("▀▀▀", 1, true), "turtle in the second shell")
  end)
end
