-- Settings for this computer, from settings.lua beside `nv`. Git ignores that
-- file. README.md lists what it can hold.
local settings = { claude = true, scratch = "~/scratch", vault = nil }

local file = vim.env.NV_SETTINGS or (vim.env.NV_ROOT and vim.env.NV_ROOT .. "/settings.lua")
if file and vim.uv.fs_stat(file) then
  local ok, own = pcall(dofile, file)
  if ok and type(own) == "table" then
    settings = vim.tbl_extend("force", settings, own)
  else
    vim.schedule(function() vim.notify("settings.lua has a mistake, so it was skipped:\n" .. tostring(own), vim.log.levels.ERROR) end)
  end
end
if vim.env.NV_SCRATCH then settings.scratch = vim.env.NV_SCRATCH end
return settings
