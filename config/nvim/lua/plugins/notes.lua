-- Obsidian notes, from any project. settings.lua says where the vault is.
local vault = require("config.settings").vault
vault = vault and vim.fs.normalize(vault)

local found = vault ~= nil and vim.uv.fs_stat(vault) ~= nil
if not found then
  vim.keymap.set("n", "<leader>oo", function()
    vim.notify(vault and ("There is no vault at " .. vault)
      or 'To use Obsidian notes, put this in settings.lua beside nv:\nreturn { vault = "~/path/to/vault" }')
  end, { desc = "Find note" })
  vault = ""
end

-- Use the folders and formats that the vault already sets in Obsidian.
local function obsidian(name)
  local ok, text = pcall(vim.fn.readfile, vault .. "/.obsidian/" .. name .. ".json")
  local parsed, data = pcall(vim.json.decode, ok and table.concat(text, "\n") or "{}")
  return parsed and type(data) == "table" and data or {}
end
local function set(value) return value ~= "" and value or nil end
local app, daily, templates = obsidian("app"), obsidian("daily-notes"), obsidian("templates")
local folder = app.newFileLocation == "folder" and set(app.newFileFolderPath) or nil
local function in_templates(path) -- Obsidian counts from the vault, the plugin from the templates folder
  return path and vim.fs.joinpath(vault, (path:gsub("%.md$", "")) .. ".md")
end

local function key(lhs, command, desc, mode)
  return { "<leader>o" .. lhs, "<Cmd>Obsidian " .. command .. "<CR>", desc = desc, mode = mode or "n" }
end

return {
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    cond = found or vim.env.NV_SETUP ~= nil, -- setup downloads it anyway
    event = { "BufReadPre " .. vault .. "/**.md", "BufNewFile " .. vault .. "/**.md" },
    cmd = "Obsidian",
    keys = {
      key("o", "quick_switch", "Find note"),
      key("s", "search", "Search notes"),
      key("n", "new", "New note"),
      key("N", "new_from_template", "New note from template"),
      key("d", "today", "Today's note"),
      key("D", "dailies", "Daily notes"),
      key("t", "tags", "Tags"),
      key("b", "backlinks", "Backlinks"),
      key("l", "links", "Links in this note"),
      key("p", "template", "Insert template"),
      key("r", "rename", "Rename note and its links"),
      key("x", "toggle_checkbox", "Checkbox"),
      key("a", "open", "Open in the Obsidian app"),
    },
    opts = {
      legacy_commands = false,
      workspaces = { { name = vim.fs.basename(vault), path = vault } },
      notes_subdir = folder,
      new_notes_location = folder and "notes_subdir" or "current_dir",
      note_id_func = function(title) return title or tostring(os.date("%Y-%m-%d %H%M%S")) end,
      frontmatter = { enabled = false }, -- never rewrite a note's properties
      templates = {
        folder = set(templates.folder),
        date_format = set(templates.dateFormat),
        time_format = set(templates.timeFormat),
      },
      daily_notes = {
        folder = set(daily.folder),
        date_format = set(daily.format),
        template = in_templates(set(daily.template)),
        default_tags = {},
        workdays_only = false,
      },
      picker = { name = "snacks.picker" },
      ui = { enabled = false }, -- render-markdown draws notes
      statusline = { enabled = false },
      footer = { enabled = false },
    },
  },
  { "folke/which-key.nvim", opts = { spec = { { "<leader>o", group = "notes" } } } },
}
