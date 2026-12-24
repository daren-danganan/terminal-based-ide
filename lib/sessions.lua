-- Session names and addresses, shared by the launchers and the config.
local M = {}
local win = vim.fn.has("win32") == 1
local dir = vim.env.NV_ROOT .. "/state/sessions"

function M.valid(name) return name:match("^[%w_][%w_-]*$") ~= nil end

function M.address(name)
  if win then return ([[\\.\pipe\nv-%s-%s]]):format(vim.env.USERNAME or "", name) end
  return dir .. "/" .. name .. ".sock"
end

function M.alive(name)
  local ok, chan = pcall(vim.fn.sockconnect, "pipe", M.address(name), { rpc = true })
  if not ok or chan == 0 then return false end
  vim.fn.chanclose(chan)
  return true
end

-- Neovim can't list other sessions on Windows, so each leaves its name here.
function M.register(name)
  vim.fn.mkdir(dir, "p", tonumber("700", 8))
  vim.fn.writefile({}, dir .. "/" .. name .. ".name")
end

function M.list()
  local names = {}
  for file in vim.fs.dir(dir) do
    local name = file:match("^(.+)%.name$")
    if name and M.alive(name) then names[#names + 1] = name end
  end
  table.sort(names)
  return names
end

return M
