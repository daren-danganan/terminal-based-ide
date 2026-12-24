-- Claude Code in a pane. It is a separate download that you sign in to yourself.
local wanted = require("config.settings").claude
local command = type(wanted) == "string" and vim.fs.normalize(wanted) or "claude"
if command == "claude" and vim.fn.executable(command) == 0 and vim.fn.executable(vim.fn.expand("~/.claude/local/claude")) == 1 then
  command = vim.fn.expand("~/.claude/local/claude")
end

local installed = vim.fn.executable(command) == 1
if wanted and not installed then
  vim.keymap.set("n", "<leader>ac", function()
    vim.notify("Claude Code is not installed. See https://code.claude.com/docs")
  end, { desc = "Claude Code" })
end

local wrapper = (vim.env.NV_ROOT or "") .. "/bin/shell"
if vim.fn.has("win32") == 0 and vim.fn.executable(wrapper) == 1 then
  command = vim.fn.shellescape(wrapper) .. " --run " .. vim.fn.shellescape(command)
end

return {
  { import = "lazyvim.plugins.extras.ai.claudecode" },
  {
    "coder/claudecode.nvim",
    cond = wanted and installed, -- keeps its place in the shared lock file
    cmd = { "ClaudeCode" },
    opts = { terminal_cmd = command },
    keys = {
      { "<leader>as", "<Cmd>ClaudeCodeTreeAdd<CR>", desc = "Add file", ft = { "snacks_picker_list" } },
    },
  },
}
