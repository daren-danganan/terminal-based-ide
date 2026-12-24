-- Builds the syntax parsers that LazyVim and its language extras ask for.
require("lazy").load({ plugins = { "mason.nvim" } }) -- puts tree-sitter on the path
local wanted = LazyVim.opts("nvim-treesitter").ensure_installed
require("nvim-treesitter").install(wanted):wait(300000)

local installed = require("nvim-treesitter").get_installed("parsers")
local missing = vim.tbl_filter(function(name) return not vim.list_contains(installed, name) end, wanted)
if #missing > 0 then
  print("missing parsers: " .. table.concat(missing, " "))
  vim.cmd.cquit()
end
