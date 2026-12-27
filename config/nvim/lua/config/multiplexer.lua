-- Sessions, tabs, splits and moving between them, the same in files, the
-- sidebar and shells. Ctrl-\ is the prefix: Neovim never sends it to a shell.
local shell = require("config.shell")
local group = vim.api.nvim_create_augroup("multiplexer", { clear = true })

-------------------------------------------------------------------- Sessions
-- `nv` sets NV_SESSION. Shells inside inherit it, so $NVIM rules those out.
if vim.env.NV_SESSION and not vim.env.NVIM then
  -- Keep running when the window closes or SSH drops. Doing it for every UI also
  -- lets :connect switch sessions without stopping this one.
  local function keep_running(chan)
    if chan and chan > 0 then pcall(vim.api.nvim_chan_set, chan, { detach = true }) end
  end
  for _, ui in ipairs(vim.api.nvim_list_uis()) do
    keep_running(ui.chan)
  end
  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    callback = function() keep_running(vim.v.event.chan) end,
  })
end

local function switch_session()
  local ok, sessions = pcall(dofile, (vim.env.NV_ROOT or "") .. "/lib/sessions.lua")
  if not ok then return vim.cmd.connect() end -- on a computer reached over SSH
  local other = "Other, such as an SSH host..."
  local names = vim.tbl_filter(function(name) return name ~= vim.env.NV_SESSION end, sessions.list())
  names[#names + 1] = other
  vim.ui.select(names, { prompt = "Switch session" }, function(name)
    if name == other then
      vim.cmd.connect()
    elseif name then
      vim.cmd.connect(vim.fn.fnameescape(sessions.address(name)))
    end
  end)
end

--------------------------------------------------------- Moving between panes
-- Going to a shell puts you straight at its prompt.
local function enter_shell()
  vim.schedule(function()
    if vim.bo.buftype == "terminal" and vim.fn.mode() ~= "t" then vim.cmd.startinsert() end
  end)
end
vim.api.nvim_create_autocmd({ "TermOpen", "BufEnter", "WinEnter" }, { group = group, callback = enter_shell })
enter_shell() -- the first shell opens before this file loads

-- Give a key its usual meaning: for the program in a shell, or for Neovim.
local function send(key)
  local raw = vim.keycode(key)
  if vim.fn.mode() == "t" then
    vim.api.nvim_chan_send(vim.bo.channel, raw)
  else
    vim.api.nvim_feedkeys(raw, "n", false)
  end
end

local function go(direction, key)
  return function()
    local config = vim.api.nvim_win_get_config(0)
    local floating, target = config.relative ~= "", nil
    -- The sidebar is a list floating inside an ordinary pane: move from that pane.
    if config.relative == "win" and vim.api.nvim_win_get_config(config.win).relative == "" then
      floating = false
      if direction ~= "p" then
        target = vim.api.nvim_win_call(config.win, function() return vim.fn.win_getid(vim.fn.winnr(direction)) end)
        if target == config.win then return end
      end
    end
    local panes = vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative == ""
    end, vim.api.nvim_tabpage_list_wins(0))
    -- Popups such as lazygit keep their own keys, and so does a lone pane.
    if floating or #panes < 2 then return send(key) end
    if vim.fn.mode() == "i" then vim.cmd.stopinsert() end
    if target then
      vim.api.nvim_set_current_win(target)
    else
      vim.cmd.wincmd(direction)
    end
  end
end
for direction, label in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  local key = "<C-" .. direction .. ">"
  vim.keymap.set({ "n", "x", "i", "t" }, key, go(direction, key), { desc = "Go " .. label })
end
vim.keymap.set({ "n", "x", "i", "t" }, "<F6>", go("p", "<F6>"), { desc = "Go to the last pane" })
vim.keymap.set({ "n", "x", "i", "t" }, "<F7>", function() Snacks.zen.zoom() end, { desc = "Zoom pane" })

-- Ctrl-arrows. macOS keeps those for itself, so there is a resize mode as well.
local sizes = { Left = "vertical resize -4", Right = "vertical resize +4", Up = "resize +2", Down = "resize -2" }
for key, command in pairs(sizes) do
  vim.keymap.set({ "n", "i", "t" }, "<C-" .. key .. ">", "<Cmd>" .. command .. "<CR>", { desc = "Resize pane" })
end
local function resize_mode()
  local letters = { h = "Left", l = "Right", k = "Up", j = "Down" }
  while true do
    vim.cmd.redraw()
    vim.api.nvim_echo({ { "Resize: h j k l or arrows. Any other key stops." } }, false, {})
    local ok, char = pcall(vim.fn.getcharstr)
    local name = ok and (letters[char] or vim.fn.keytrans(char):match("^<(%a+)>$"))
    if not sizes[name] then break end
    vim.cmd(sizes[name])
  end
  vim.api.nvim_echo({ { "" } }, false, {})
end

local function page(name)
  Snacks.win({ file = (vim.env.NV_ROOT or "") .. "/" .. name, width = 0.7, height = 0.9, border = "rounded", wo = { wrap = true, linebreak = true, conceallevel = 2 } })
end
local function all_keys() page("KEYS.md") end
local function guide() page("GUIDE.md") end

-- Alt-1 to Alt-9 go to a tab, as in VS Code on Linux.
for i = 1, 9 do
  vim.keymap.set({ "n", "i", "t" }, "<M-" .. i .. ">", "<Cmd>silent! tabnext " .. i .. "<CR>", { desc = "Tab " .. i })
end

---------------------------------------------------------------- Ctrl-\ prefix
local function map(key, rhs, desc)
  vim.keymap.set({ "n", "i", "t" }, "<C-\\>" .. key, rhs, { desc = desc, silent = true })
end
map("c", function() shell.open("tabnew") end, "New shell tab")
map("v", function() shell.open("rightbelow vnew") end, "Shell to the right")
map("s", function() shell.open("rightbelow new") end, "Shell below")
map("n", "<Cmd>tabnext<CR>", "Next tab")
map("p", "<Cmd>tabprevious<CR>", "Previous tab")
for i = 1, 9 do
  map(tostring(i), "<Cmd>silent! tabnext " .. i .. "<CR>", "Tab " .. i)
end
map("<C-\\>", go("p", "<C-\\>"), "Go to the last pane")
map("z", function() Snacks.zen.zoom() end, "Zoom pane")
map("r", resize_mode, "Resize")
map("x", "<Cmd>close<CR>", "Close pane (its shell keeps running)")
map("d", "<Cmd>detach<CR>", "Detach, leaving everything running")
map("w", switch_session, "Switch session or SSH host")
map("?", all_keys, "All keys")
vim.keymap.set("n", "<leader>k", all_keys, { desc = "All keys" })
vim.keymap.set("n", "<leader>h", guide, { desc = "Help: your first 10 minutes" })
vim.api.nvim_create_user_command("NvGuide", guide, { desc = "Help: your first 10 minutes" })
map("[", "<C-\\><C-n>", "Scroll and copy with Vim keys")
vim.keymap.set("t", "<C-\\><C-n>", "<C-\\><C-n>", { desc = "Normal mode" })
for _, letter in ipairs({ "h", "j", "k", "l" }) do
  local key = "<C-" .. letter .. ">"
  vim.keymap.set("t", "<C-\\>" .. key, function() send(key) end, { desc = "Send Ctrl-" .. letter .. " to the shell" })
end
