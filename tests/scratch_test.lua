return function(T)
  local test, eq, wait = T.test, T.eq, T.wait
  local dir = T.tmp .. "/scratch"
  local function choose(ide, name)
    ide.lua([[local want = ...
      vim.ui.select = function(items, _, done) for _, i in ipairs(items) do if i[1] == want then return done(i) end end end]], name)
  end

  test("a new scratch never replaces an old one", function()
    T.write("scratch/scratch_1.py", "keep = True")
    local ide = T.start()
    choose(ide, "Python")
    ide.keys("<Space>Sn")
    wait("scratch_2.py", function() return vim.uv.fs_stat(dir .. "/scratch_2.py") end)
    eq({ "keep = True" }, vim.fn.readfile(dir .. "/scratch_1.py"), "old scratch")
  end)

  test("scratches save themselves", function()
    local ide = T.start()
    ide.call("nvim_command", "edit " .. T.write("scratch/auto.txt", "a"))
    ide.keys("ob<Esc>")
    wait("saved", function() return #vim.fn.readfile(dir .. "/auto.txt") == 2 end)
  end)

  test("scratches save themselves in a linked folder", function()
    if T.win then return "skipped: links need extra rights on Windows" end
    T.write("real/auto.txt", "a")
    vim.uv.fs_symlink(T.tmp .. "/real", T.tmp .. "/linked")
    local ide = T.start({ env = { NV_SCRATCH = T.tmp .. "/linked" } })
    ide.call("nvim_command", "edit " .. T.tmp .. "/linked/auto.txt")
    ide.keys("ob<Esc>")
    wait("saved", function() return #vim.fn.readfile(T.tmp .. "/real/auto.txt") == 2 end)
  end)

  local function output(ide)
    return ide.lua([[for _, w in ipairs(vim.api.nvim_list_wins()) do local b = vim.api.nvim_win_get_buf(w)
      if vim.bo[b].buftype == "terminal" then return table.concat(vim.api.nvim_buf_get_lines(b, 0, -1, false), "\n") end end return ""]])
  end
  for name, text in pairs({ ["r.py"] = "print(20 + 3)", ["r.js"] = "console.log(20 + 3)", ["r.ts"] = "const n: number = 20 + 3; console.log(n)",
    ["R.java"] = 'class R { public static void main(String[] a) { System.out.println(20 + 3); } }' }) do
    test("runs a whole file: " .. name, function()
      local ide = T.start()
      ide.call("nvim_command", "edit " .. T.write("scratch/" .. name, text))
      ide.keys("<Space>r")
      wait("the output", function() return output(ide):find("23") end, 15000)
      eq(name, ide.lua("return vim.fn.expand('%:t')"), "focus")
    end)
  end

  test("runs only the selection, even when indented", function()
    local ide = T.start()
    ide.call("nvim_command", "edit " .. T.write("scratch/sel.py", "print('no')\nif True:\n    print(20 + 3)"))
    ide.keys("GV<Space>r")
    wait("the output", function() return output(ide):find("23") end)
    eq(nil, output(ide):find("no\n"), "unselected line")
  end)
end
