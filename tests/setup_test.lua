return function(T)
  local test, eq, wait = T.test, T.eq, T.wait

  test("setup built a parser for every language", function()
    local ide = T.start()
    eq({}, ide.lua([[return vim.tbl_filter(function(lang) return not pcall(vim.treesitter.language.inspect, lang) end,
      { "java", "typescript", "tsx", "javascript", "angular", "html", "css", "scss", "json", "yaml", "python", "bash", "xml", "sql" })]]), "missing parsers")
  end)

  for name, sample in pairs({
    typescript = { "a.ts", 'const n: number = "no"; export default n;' },
    python = { "a.py", 'x: int = "no"' },
  }) do
    test("reports errors in " .. name, function()
      local ide = T.start()
      T.write(name .. "/package.json", "{}")
      ide.call("nvim_command", "edit " .. T.write(name .. "/" .. sample[1], sample[2]))
      wait("a type error", function() return ide.lua("return #vim.diagnostic.get(0)") > 0 end, 20000)
    end)
  end

  test("reports errors in java", function()
    local ide = T.start()
    if ide.lua("return vim.fn.executable('jdtls')") == 0 then return "skipped: jdtls could not be downloaded here" end
    T.write("java/pom.xml", "<project><modelVersion>4.0.0</modelVersion><groupId>d</groupId><artifactId>d</artifactId><version>1</version></project>")
    ide.call("nvim_command", "edit " .. T.write("java/src/main/java/A.java", 'class A { int x = "no"; }'))
    wait("a type error", function() return ide.lua("return #vim.diagnostic.get(0)") > 0 end, 60000)
  end)
end
