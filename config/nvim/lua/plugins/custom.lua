-- lib/setup.lua installs language tools and parsers itself, one step at a time.
local setup = vim.env.NV_SETUP and {
  { "mason-org/mason.nvim", opts = function(_, opts) opts.ensure_installed = {} end },
  { "nvim-treesitter/nvim-treesitter", build = false, config = function() end },
} or {}

return {
  setup,
  -- `nvim file` typed in a shell inside Neovim opens the file in this Neovim,
  -- in a new tab. Git commit messages work the same way.
  { "willothy/flatten.nvim", lazy = false, priority = 1001, opts = { window = { open = "tab" } } },

  -- Always show open files along the top, as VS Code does.
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        always_show_bufferline = true,
        custom_filter = function(buf) return vim.bo[buf].buftype ~= "terminal" and vim.api.nvim_buf_get_name(buf) ~= "" end,
      },
    },
  },

  {
    "folke/which-key.nvim",
    opts = {
      triggers = { { "<auto>", mode = "nxso" }, { "<C-\\>", mode = { "n", "i", "t" } } },
      spec = { { "<C-\\>", group = "tabs, panes, sessions", mode = { "n", "i", "t" } }, { "<leader>S", group = "scratches" } },
    },
  },

  { "nvim-treesitter/nvim-treesitter", opts = { ensure_installed = { "css", "sql" } } },

  -- Readable Markdown: headings, tables, checkboxes and code blocks.
  { "MeanderingProgrammer/render-markdown.nvim", ft = "markdown", opts = {} },

  -- Free Ctrl-h/j/k/l for moving between panes everywhere.
  { "saghen/blink.cmp", opts = { keymap = { ["<C-k>"] = false } } },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        jdtls = { mason = false }, -- lib/setup.lua downloads it
        ["*"] = {
          keys = {
            { "<c-k>", false, mode = "i" },
            { "<C-S-Space>", vim.lsp.buf.signature_help, mode = "i", desc = "Signature Help" },
          },
        },
      },
    },
  },
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      opts.cmd = {
        vim.fn.exepath("jdtls"),
        "--jvm-arg=-javaagent:" .. vim.env.NV_ROOT .. "/tools/lombok/lombok.jar",
        "--jvm-arg=-Djava.import.generatesMetadataFilesAtProjectRoot=false", -- no .project or .classpath
      }
    end,
  },

  -- Side-by-side diffs, file history and three-way merges. Commits themselves
  -- are made in lazygit.
  {
    "dlyongemallo/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>gv", "<Cmd>DiffviewOpen<CR>", desc = "Review changes or resolve conflicts" },
      { "<leader>gF", "<Cmd>DiffviewFileHistory %<CR>", desc = "File history, side by side" },
      { "<leader>gF", ":DiffviewFileHistory<CR>", mode = "x", desc = "History of these lines" },
      { "<leader>gq", "<Cmd>DiffviewClose<CR>", desc = "Close review" },
    },
  },
  { "lewis6991/gitsigns.nvim", opts = { current_line_blame = true } },

  {
    "folke/snacks.nvim",
    keys = { { "<leader>.", false }, { "<leader>S", false } }, -- see config/scratch.lua
    opts = {
      lazygit = { config = { disableStartupPopups = true } },
      picker = { sources = { explorer = { win = { list = { keys = { ["<c-j>"] = false, ["<c-k>"] = false } } } } } },
    },
  },
}
