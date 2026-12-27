-- Shells in panes. They get your normal environment, not this folder's.
local M = {}
local win = vim.fn.has("win32") == 1
local root = vim.env.NV_ROOT
local shell -- nv's own, which starts yours with your environment

if root then
  root = vim.fs.normalize(root)
  local exe = win and ".exe" or ""
  if vim.fn.executable(root .. "/bin/shell" .. exe) == 1 then shell = root .. "/bin/shell" .. exe end
  -- Neovim quotes commands for cmd.exe on Windows, so :! keeps using that there.
  if shell and not win then vim.o.shell = shell end
  -- Commit messages open here, whether Git runs in a shell or in lazygit.
  vim.env.GIT_EDITOR = "'" .. root .. "/bin/nvim" .. exe .. "'"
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

function M.open(command, args)
  local dir = current_dir()
  vim.cmd(command)
  vim.fn.jobstart(vim.list_extend({ shell or vim.o.shell }, args or {}), { term = true, cwd = dir })
end

-- A new session starts with this one, under the turtle.
local turtle = shell and not win and { "--run", "/bin/sh", vim.fn.stdpath("config") .. "/turtle.sh" } or nil
vim.api.nvim_create_user_command("NvShell", function() M.open("enew", turtle) end, { desc = "Open a shell here" })
return M
