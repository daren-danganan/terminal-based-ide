-- Shells in panes. They get your normal environment, not this folder's.
local M = {}
local win = vim.fn.has("win32") == 1
local root = vim.env.NV_ROOT

if root and not win and vim.fn.executable(root .. "/bin/shell") == 1 then
  vim.o.shell = root .. "/bin/shell"
end

-- Commit messages open here, whether Git runs in a shell or in lazygit.
if root then
  vim.env.GIT_EDITOR = "'" .. root:gsub("\\", "/") .. "/bin/nvim" .. (win and ".cmd" or "") .. "'"
end

local function windows_shell()
  local env = vim.fn.environ()
  for _, name in ipairs({ "PATH", "JAVA_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME", "XDG_CACHE_HOME" }) do
    if root then
      for key in pairs(env) do -- Windows ignores case: this may be "Path"
        if key:upper() == name then env[key] = nil end
      end
      env[name] = vim.env["NV_OUTER_" .. name]
    end
  end
  if root then
    env.PATH = root .. "\\bin;" .. (env.PATH or "")
  end
  local program = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell"
  return { program, "-NoLogo" }, env
end

-- The folder that the current shell is in, or Neovim's.
local function current_dir()
  local pid = vim.bo.buftype == "terminal" and vim.b.terminal_job_pid
  if not pid or win then return vim.fn.getcwd() end
  local dir = vim.uv.fs_readlink("/proc/" .. pid .. "/cwd")
  if not dir and vim.fn.executable("lsof") == 1 then -- macOS
    local out = vim.system({ "lsof", "-a", "-p", tostring(pid), "-d", "cwd", "-Fn" }):wait().stdout or ""
    dir = out:match("\nn([^\n]+)")
  end
  return dir or vim.fn.getcwd()
end

function M.open(command)
  local dir = current_dir()
  vim.cmd(command)
  if win then
    local cmd, env = windows_shell()
    vim.fn.jobstart(cmd, { term = true, cwd = dir, env = env, clear_env = true })
  else
    vim.fn.jobstart({ vim.o.shell }, { term = true, cwd = dir })
  end
end

vim.api.nvim_create_user_command("NvShell", function() M.open("enew") end, { desc = "Open a shell here" })
return M
