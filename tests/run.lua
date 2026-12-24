-- Behaviour tests. From the project folder, once `nv` has been set up:
--   tools/nvim-0.13.0/bin/nvim --clean -l tests/run.lua [part of a test name]
-- Each test drives a real Neovim, started the way `nv` starts it.
local root = vim.fs.normalize(vim.fn.getcwd())
vim.env.NV_ROOT = root
local win = vim.fn.has("win32") == 1
local T = { root = root, win = win, tmp = win and vim.fs.normalize(vim.fn.tempname()) or "/tmp/nvt-" .. vim.uv.os_getpid() }
vim.fn.mkdir(T.tmp, "p")
T.tmp = vim.fs.normalize(vim.uv.fs_realpath(T.tmp)) -- on a Mac, /tmp is a link

function T.eq(want, got, what)
  if not vim.deep_equal(want, got) then
    error(("%s: wanted %s, got %s"):format(what or "value", vim.inspect(want), vim.inspect(got)), 2)
  end
end
function T.wait(what, check, ms)
  local last
  if not vim.wait(ms or 8000, function() last = check() return last end, 40) then error("timed out: " .. what, 2) end
  return last
end

local running, count = {}, 0
-- Starts an IDE and attaches a screen to it. `opts.env` adds environment and
-- `opts.settings` is the text of a settings.lua.
function T.start(opts)
  opts = opts or {}
  count = count + 1
  local address = win and ([[\\.\pipe\nv-test-%d-%d]]):format(vim.uv.os_getpid(), count) or T.tmp .. "/" .. count .. ".sock"
  local env = vim.tbl_extend("force", vim.fn.environ(), {
    NV_SETTINGS = T.tmp .. "/none.lua", NV_SCRATCH = T.tmp .. "/scratch", GIT_CONFIG_GLOBAL = T.tmp .. "/gitconfig",
  }, opts.env or {})
  env.NVIM = nil
  if opts.settings then env.NV_SETTINGS = T.write("settings" .. count .. ".lua", opts.settings) end
  if not win then env.HOME = T.tmp .. "/home" end -- leave the real one alone
  local cmd = { root .. "/bin/nvim" .. (win and ".exe" or "") }
  vim.list_extend(cmd, { "--headless", "--listen", address })
  vim.list_extend(cmd, opts.args or {})
  local ide = { address = address }
  -- Not jobstart(): that sets $NVIM, which would make this a nested Neovim.
  ide.job = vim.system(cmd, { env = env, clear_env = true, cwd = opts.cwd or T.tmp })
  ide.chan = T.wait("Neovim to start", function()
    local ok, chan = pcall(vim.fn.sockconnect, "pipe", address, { rpc = true })
    return ok and chan > 0 and chan
  end, 20000)
  function ide.call(name, ...) return vim.rpcrequest(ide.chan, name, ...) end
  function ide.lua(code, ...) return ide.call("nvim_exec_lua", code, { ... }) end
  function ide.keys(keys) ide.call("nvim_input", keys) end
  function ide.mode() return ide.call("nvim_get_mode").mode end
  function ide.text() return table.concat(ide.call("nvim_buf_get_lines", 0, 0, -1, false), "\n") end
  function ide.shows(text) -- in any window, popups included
    return ide.lua([[for _, w in ipairs(vim.api.nvim_list_wins()) do
      if table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w), 0, -1, false), "\n"):find(..., 1, true) then return true end
    end return false]], text)
  end
  function ide.pane() return ide.lua("return vim.fn.winnr()") end
  ide.call("nvim_ui_attach", 140, 40, { rgb = true })
  T.wait("the config to load", function() return ide.lua("return package.loaded['config.vscode'] ~= nil") end)
  running[#running + 1] = ide
  return ide
end
function T.stop_all()
  for _, ide in ipairs(running) do
    pcall(vim.rpcnotify, ide.chan, "nvim_command", "qall!")
    ide.job:wait(2000) -- then stops it
  end
  running = {}
end
function T.write(name, text)
  local path = T.tmp .. "/" .. name
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile(vim.split(text, "\n"), path)
  return path
end
T.write("home/.zshrc", "PS1='$ '") -- without one, zsh asks questions
T.write("gitconfig", "[user]\nname = Test\nemail = test@example.com")

local tests = {}
function T.test(name, run) tests[#tests + 1] = { name = name, run = run } end
for _, file in ipairs(vim.fn.sort(vim.fn.glob(root .. "/tests/*_test.lua", true, true))) do
  dofile(file)(T)
end

local failed = 0
for _, test in ipairs(tests) do
  if not arg[1] or test.name:find(arg[1], 1, true) then
    local ok, problem = xpcall(test.run, debug.traceback)
    if not ok then failed = failed + 1 end
    local word = not ok and "FAIL  " or problem and "skip  " or "ok    " -- a skipped test returns why
    io.stdout:write(word .. test.name .. (problem and "\n" .. problem or "") .. "\n")
    io.stdout:flush()
    T.stop_all()
  end
end
io.stdout:write(failed == 0 and "all passed\n" or failed .. " failed\n")
vim.fn.delete(T.tmp, "rf")
os.exit(failed == 0 and 0 or 1)
