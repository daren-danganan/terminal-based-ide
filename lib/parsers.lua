-- Builds the syntax parsers that LazyVim and its language extras ask for.
require("nvim-treesitter").install(LazyVim.opts("nvim-treesitter").ensure_installed):wait(300000)
