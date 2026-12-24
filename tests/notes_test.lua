return function(T)
  local test, eq, wait = T.test, T.eq, T.wait
  local count = 0
  local function vault()
    count = count + 1
    local name = "vault" .. count
    T.write(name .. "/.obsidian/daily-notes.json", '{"folder":"Daily","format":"YYYY-MM-DD","template":"Templates/Daily"}')
    T.write(name .. "/.obsidian/templates.json", '{"folder":"Templates"}')
    T.write(name .. "/.obsidian/app.json", '{"newFileLocation":"folder","newFileFolderPath":"Notes"}')
    T.write(name .. "/Templates/Daily.md", "## Log\n")
    T.write(name .. "/Templates/Meeting.md", "# {{title}}\nWhen: {{date}}\n")
    T.write(name .. "/Home.md", "---\ncreated: 2026-01-02\nrating: 5\n---\nSee [[Tea]] #drinks\n- [ ] buy\n")
    T.write(name .. "/Tea.md", "Green\n")
    return T.tmp .. "/" .. name
  end
  local function start(dir) return T.start({ settings = ("return { vault = %q }"):format(dir) }) end
  local function name(ide) return ide.lua("return vim.fn.expand('%:t')") end

  test("notes open from any project, and Enter follows a link", function()
    local dir = vault()
    local ide = start(dir)
    ide.keys("<Space>oo")
    wait("the note finder", function() return ide.lua("return vim.bo.filetype") == "snacks_picker_input" end)
    ide.keys("Home")
    vim.wait(700)
    ide.keys("<CR>")
    wait("the note", function() return name(ide) == "Home.md" and ide.mode() == "n" end)
    ide.lua("vim.fn.search('Tea')")
    ide.keys("<CR>")
    wait("the linked note", function() return name(ide) == "Tea.md" end)
  end)

  test("saving a note leaves its properties alone", function()
    local dir = vault()
    local before = vim.fn.readfile(dir .. "/Home.md")
    local ide = start(dir)
    ide.call("nvim_command", "edit " .. dir .. "/Home.md")
    ide.keys("Gomore<Esc><C-s>")
    wait("saved", function() return vim.fn.readfile(dir .. "/Home.md")[#before + 1] ~= nil end)
    local after = vim.fn.readfile(dir .. "/Home.md")
    eq(vim.list_slice(before, 1, 4), vim.list_slice(after, 1, 4), "properties")
  end)

  test("a note shows no footer of its own", function()
    local dir = vault()
    local ide = start(dir)
    ide.call("nvim_command", "edit " .. dir .. "/Home.md")
    vim.wait(1500)
    local marks = ide.lua("return vim.inspect(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true }))")
    eq(nil, marks:find("backlinks", 1, true), "footer")
  end)

  test("today's note goes where Obsidian puts it, from its template", function()
    local dir = vault()
    local ide = start(dir)
    ide.keys("<Space>od")
    local path = dir .. "/Daily/" .. os.date("%Y-%m-%d") .. ".md"
    wait("the note", function() return ide.lua("return vim.fs.normalize(vim.api.nvim_buf_get_name(0))") == path end)
    eq("## Log", vim.trim(ide.text()), "contents")
  end)

  test("a new note is named by its title and filled from a template", function()
    local dir = vault()
    local ide = start(dir)
    ide.call("nvim_command", "Obsidian new_from_template Planning Meeting")
    wait("the note", function() return name(ide) == "Planning.md" end)
    eq("# Planning\nWhen: " .. os.date("%Y-%m-%d"), vim.trim(ide.text()), "contents")
    eq("Notes", ide.lua("return vim.fn.expand('%:p:h:t')"), "folder")
  end)

  test("typing [[ offers notes", function()
    local dir = vault()
    local ide = start(dir)
    ide.call("nvim_command", "edit " .. dir .. "/Home.md")
    vim.wait(1000)
    ide.keys("Go[[Te")
    wait("the note", function()
      return ide.lua([[local ok, list = pcall(require, "blink.cmp.completion.list") if not ok then return false end
        for _, item in ipairs(list.items) do if item.label:find("Tea") then return true end end return false]])
    end)
  end)

  test("backlinks and tags are listed", function()
    local dir = vault()
    local ide = start(dir)
    ide.call("nvim_command", "edit " .. dir .. "/Tea.md")
    vim.wait(700)
    ide.keys("<Space>ob")
    wait("the note that links here", function()
      return ide.lua("local p = Snacks.picker.get()[1] return p and #p:items() > 0 and p:items()[1].file or ''"):find("Home.md")
        or name(ide) == "Home.md"
    end)
  end)

  test("without a vault, everything starts and Space o o says how to set one", function()
    local ide = T.start()
    ide.keys("<Space>oo")
    wait("a message", function() return ide.shows("vault") end)
  end)
end
