-- One set of scratch files, the same in every project. They are ordinary files
-- in ~/scratch, or the folder that settings.lua names.
local M = {}
local dir = vim.fs.normalize(require("config.settings").scratch)

local languages = {
  { "Python", "py" }, { "Java", "java" }, { "TypeScript", "ts" }, { "JavaScript", "js" }, { "SQL", "sql" },
  { "JSON", "json" }, { "XML", "xml" }, { "HTML", "html" }, { "Markdown", "md" }, { "Shell", "sh" }, { "Text", "txt" },
}

function M.new()
  vim.ui.select(languages, { prompt = "New scratch", format_item = function(l) return l[1] end }, function(language)
    if not language then return end
    vim.fn.mkdir(dir, "p")
    local n = 1
    local function path() return ("%s/scratch_%d.%s"):format(dir, n, language[2]) end
    while vim.uv.fs_stat(path()) do n = n + 1 end
    local file = path()
    vim.cmd.edit(vim.fn.fnameescape(file))
    if language[2] == "java" then
      local class = "scratch_" .. n
      vim.api.nvim_buf_set_lines(0, 0, -1, false, {
        "class " .. class .. " {", "    public static void main(String[] args) {", "        ", "    }", "}",
      })
      vim.api.nvim_win_set_cursor(0, { 3, 8 })
    end
    vim.cmd("silent write")
  end)
end

local function in_scratch(picker)
  return function()
    vim.fn.mkdir(dir, "p")
    Snacks.picker[picker]({ cwd = dir, title = "Scratches" })
  end
end
M.find, M.search = in_scratch("files"), in_scratch("grep")

-- Save scratches by themselves, as IntelliJ does.
vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost", "InsertLeave" }, {
  group = vim.api.nvim_create_augroup("scratch", { clear = true }),
  callback = function(ev)
    local real = vim.uv.fs_realpath(dir) -- Neovim follows links in file names
    local file = vim.fs.normalize(vim.api.nvim_buf_get_name(ev.buf))
    if real and vim.startswith(file, vim.fs.normalize(real) .. "/") and vim.bo[ev.buf].buftype == "" and vim.bo[ev.buf].modified then
      vim.api.nvim_buf_call(ev.buf, function() vim.cmd("silent! update") end)
    end
  end,
})

---------------------------------------------------- Run the file or selection
local python = function(file) return { vim.fn.executable("python3") == 1 and "python3" or "python", file } end
local node = function(file) return { "node", file } end
local runners = {
  python = python, javascript = node, typescript = node,
  java = function(file, selection) return selection and { "jshell", "-s", file } or { "java", file } end,
  sh = function(file) return { "bash", file } end,
}

local output
function M.run()
  local kind, ext = vim.bo.filetype, vim.fn.expand("%:e")
  if kind == "html" then return vim.ui.open(vim.fn.expand("%:p")) end
  if not runners[kind] then return vim.notify("No way to run " .. (kind == "" and "this file" or kind)) end

  local mode, file = vim.fn.mode(), vim.fn.expand("%:p")
  local selection = mode == "v" or mode == "V" or mode == "\22"
  if selection then
    local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
    if kind == "java" then lines[#lines + 1] = "/exit" end
    if kind == "python" then lines = vim.split(vim.text.indent(0, table.concat(lines, "\n")), "\n") end
    file = vim.fn.tempname() .. "." .. ext
    vim.fn.writefile(lines, file)
    vim.api.nvim_input("<Esc>")
  else
    vim.cmd("silent update")
  end

  if output and vim.api.nvim_win_is_valid(output) then vim.api.nvim_win_close(output, true) end
  local editor, cwd = vim.api.nvim_get_current_win(), vim.fn.expand("%:p:h")
  vim.cmd("botright 12new")
  output = vim.api.nvim_get_current_win()
  vim.bo.bufhidden = "wipe"
  vim.fn.jobstart(runners[kind](file, selection), { term = true, cwd = cwd })
  vim.cmd("normal! G")
  vim.api.nvim_set_current_win(editor)
end

for _, item in ipairs({
  { "n", "<leader>.", M.find, "Find scratch" },
  { "n", "<leader>Sf", M.find, "Find scratch" },
  { "n", "<leader>Sn", M.new, "New scratch" },
  { "n", "<leader>Sg", M.search, "Search in scratches" },
  { { "n", "x" }, "<leader>r", M.run, "Run file or selection" },
  { { "n", "x" }, "<C-M-n>", M.run, "Run file or selection" },
}) do
  vim.keymap.set(item[1], item[2], item[3], { desc = item[4] })
end
return M
