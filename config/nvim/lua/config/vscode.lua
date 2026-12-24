-- VS Code shortcuts on top of Vim's modes. They don't apply inside shells.
local pick = function(name) return function() Snacks.picker[name]() end end
local dap = function(name) return function() require("dap")[name]() end end

local function map(mode, key, rhs, desc, opts)
  opts = vim.tbl_extend("force", { desc = desc, silent = true }, opts or {})
  vim.keymap.set(mode, key, rhs, opts)
  -- Cmd works too, in Mac terminals that pass it on.
  local cmd = key:gsub("^<C%-", "<D-")
  if cmd ~= key then vim.keymap.set(mode, cmd, rhs, opts) end
end
local remap = { remap = true }

-- Find
map({ "n", "x" }, "<C-p>", function() LazyVim.pick("files")() end, "Go to file")
map({ "n", "x", "i" }, "<C-S-p>", pick("commands"), "Command palette")
map({ "n", "x", "i" }, "<F1>", pick("commands"), "Command palette")
map("n", "<C-f>", "/", "Find in file", { silent = false })
map({ "n", "x" }, "<C-S-f>", function() LazyVim.pick("live_grep")() end, "Find in project")
map({ "n", "x" }, "<C-S-h>", function() require("grug-far").open() end, "Replace in project")
map("n", "<C-S-o>", pick("lsp_symbols"), "Symbols in file")
map("n", "<C-t>", pick("lsp_workspace_symbols"), "Symbols in project")

-- Panels
map({ "n", "i" }, "<C-b>", function() Snacks.explorer({ cwd = LazyVim.root() }) end, "Sidebar")
map({ "n", "i" }, "<C-S-e>", function() Snacks.explorer({ cwd = LazyVim.root() }) end, "Sidebar")
map("n", "<C-S-g>", function() Snacks.lazygit({ cwd = LazyVim.root.git() }) end, "Git")
map("n", "<C-S-m>", "<Cmd>Trouble diagnostics toggle<CR>", "Problems")
map({ "n", "i", "t" }, "<C-`>", function() Snacks.terminal.focus(nil, { cwd = LazyVim.root() }) end, "Terminal panel")
map({ "n", "i", "t" }, "<C-\\>t", function() Snacks.terminal.focus(nil, { cwd = LazyVim.root() }) end, "Terminal panel")
map("n", "<C-Tab>", "<Cmd>BufferLineCycleNext<CR>", "Next file")
map("n", "<C-S-Tab>", "<Cmd>BufferLineCyclePrev<CR>", "Previous file")
map("n", "<C-PageDown>", "<Cmd>BufferLineCycleNext<CR>", "Next file")
map("n", "<C-PageUp>", "<Cmd>BufferLineCyclePrev<CR>", "Previous file")
map("n", "<C-F4>", function() Snacks.bufdelete() end, "Close file")

-- Code
map({ "n", "i" }, "<F2>", vim.lsp.buf.rename, "Rename")
map("n", "<F12>", pick("lsp_definitions"), "Go to definition")
map("n", "<S-F12>", pick("lsp_references"), "Find usages")
map("n", "<C-F12>", pick("lsp_implementations"), "Go to implementation")
map({ "n", "x", "i" }, "<C-.>", vim.lsp.buf.code_action, "Quick fix")
map({ "n", "x" }, "<M-F>", function() LazyVim.format({ force = true }) end, "Format")
map("n", "<F8>", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next problem")
map("n", "<S-F8>", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Previous problem")

-- Edit. Older terminals send Ctrl-/ as Ctrl-_.
pcall(vim.keymap.del, "t", "<C-/>") -- LazyVim's terminal panel, now Ctrl-`
pcall(vim.keymap.del, "t", "<C-_>")
for _, key in ipairs({ "<C-/>", "<C-_>" }) do
  map("n", key, "gcc", "Comment", remap)
  map("x", key, "gcgv", "Comment", remap)
  map("i", key, "<C-o>gcc", "Comment", remap)
end
map({ "n", "i" }, "<C-z>", "<Cmd>undo<CR>", "Undo")
map({ "n", "i" }, "<C-S-z>", "<Cmd>redo<CR>", "Redo")
map("x", "<C-c>", '"+ygv<Esc>', "Copy")
map("n", "<M-Down>", "<A-j>", "Move line down", remap)
map("n", "<M-Up>", "<A-k>", "Move line up", remap)
map({ "x", "i" }, "<M-Down>", "<A-j>", "Move line down", remap)
map({ "x", "i" }, "<M-Up>", "<A-k>", "Move line up", remap)
map("n", "<M-S-Down>", "<Cmd>copy .<CR>", "Copy line down")
map("n", "<M-S-Up>", "<Cmd>copy .-1<CR>", "Copy line up")

-- Several cursors. Esc goes back to one.
map("n", "<M-d>", "1Q*", "Cursor here, then go to the next match")
map("n", "<C-S-l>", "zq*", "Cursor at every match")
map("n", "<C-M-Down>", "1Qj", "Cursor here, then down")
map("n", "<C-M-Up>", "1Qk", "Cursor here, then up")

-- Debug
map("n", "<F5>", dap("continue"), "Start or continue")
map("n", "<S-F5>", dap("terminate"), "Stop")
map("n", "<F9>", dap("toggle_breakpoint"), "Breakpoint")
map("n", "<F10>", dap("step_over"), "Step over")
map("n", "<F11>", dap("step_into"), "Step into")
map("n", "<S-F11>", dap("step_out"), "Step out")

map("n", "<leader>k", function()
  Snacks.win({ file = (vim.env.NV_ROOT or "") .. "/KEYS.md", width = 0.7, height = 0.9, border = "rounded", wo = { wrap = false, conceallevel = 2 } })
end, "Key list")
