-- Run by the launcher with `nvim -l`. Finds Java and Node, and on the first
-- start downloads everything else into this folder.
local root = vim.fs.normalize(vim.env.NV_ROOT)
local uname = vim.uv.os_uname()
local win = vim.fn.has("win32") == 1
local mac = uname.sysname == "Darwin"
local arm = uname.machine == "arm64"
local exe = win and ".exe" or ""

local function say(text) io.stderr:write("nv: " .. text .. "\n") end
local function die(text) say(text) os.exit(1) end
local function is_file(path) return (vim.uv.fs_stat(path) or {}).type == "file" end
local function run(cmd, opts)
  local ok, process = pcall(vim.system, cmd, vim.tbl_extend("force", { text = true }, opts or {}))
  if not ok then return { code = 127, stdout = "", stderr = process } end
  return process:wait()
end
local function write(path, text)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local f = assert(io.open(path, "wb"))
  f:write(text)
  f:close()
end
local function read(path)
  local f = io.open(path, "rb")
  if not f then return "" end
  local text = f:read("*a")
  f:close()
  return text
end
local function which(name)
  local path = vim.fn.exepath(name)
  return path ~= "" and vim.uv.fs_realpath(path) or nil
end
local function glob(pattern) return vim.fn.glob(pattern, true, true) end

----------------------------------------------------- Java, Node, Git, Python
local NEEDS_JAVA = "Java 21 or newer (a JDK): https://adoptium.net"
local NEEDS_NODE = "Node 22.22.3+, 24.15+ or 26+: https://nodejs.org"

local function java_ok(home)
  if not is_file(home .. "/bin/java" .. exe) or not is_file(home .. "/bin/javac" .. exe) then return false end
  local out = run({ home .. "/bin/java" .. exe, "-version" })
  local major = (out.stderr .. out.stdout):match('version "(%d+)')
  return tonumber(major or 0) >= 21
end

local function node_ok(dir) -- what the Angular language server supports
  if not is_file(dir .. "/node" .. exe) then return false end
  local v = vim.version.parse(run({ dir .. "/node" .. exe, "--version" }).stdout)
  if not v then return false end
  return v.major >= 26
    or (v.major == 24 and vim.version.ge(v, "24.15.0"))
    or (v.major == 22 and vim.version.ge(v, "22.22.3"))
end

-- This folder comes first, so a downloaded archive can be unpacked here.
local function find_java()
  local homes = { root .. "/jdk*/Contents/Home", root .. "/jdk*", root .. "/java*/Contents/Home", root .. "/java*" }
  if vim.env.JAVA_HOME then homes[#homes + 1] = vim.env.JAVA_HOME end
  local java = which("java")
  if java then homes[#homes + 1] = vim.fs.dirname(vim.fs.dirname(java)) end
  if win then
    for _, vendor in ipairs({ "Eclipse Adoptium", "Java", "Microsoft", "Amazon Corretto", "Zulu" }) do
      homes[#homes + 1] = (vim.env.ProgramFiles or "C:/Program Files") .. "/" .. vendor .. "/*"
    end
  else
    vim.list_extend(homes, {
      "~/Library/Java/JavaVirtualMachines/*/Contents/Home", "/Library/Java/JavaVirtualMachines/*/Contents/Home",
      "/opt/homebrew/opt/openjdk*/libexec/openjdk.jdk/Contents/Home", "~/.sdkman/candidates/java/*", "/usr/lib/jvm/*",
    })
  end
  for _, pattern in ipairs(homes) do
    for _, home in ipairs(glob(vim.fs.normalize(pattern))) do
      if java_ok(home) then return home end
    end
  end
end

local function find_node()
  local dirs = { root .. "/node*", root .. "/node*/bin" }
  local node = which("node")
  if node then dirs[#dirs + 1] = vim.fs.dirname(node) end
  if win then
    vim.list_extend(dirs, { (vim.env.APPDATA or "") .. "/nvm/v*", (vim.env.ProgramFiles or "") .. "/nodejs" })
  else
    vim.list_extend(dirs, { "~/.nvm/versions/node/*/bin", "/opt/homebrew/bin", "/usr/local/bin" })
  end
  for _, pattern in ipairs(dirs) do
    for _, dir in ipairs(glob(vim.fs.normalize(pattern))) do
      if node_ok(dir) then return dir end
    end
  end
end

local function python_ok(python)
  local path = which(python)
  local check = "import sys, venv, ensurepip; sys.exit(sys.version_info < (3, 9))"
  return path and run({ path, "-c", check }).code == 0
end

----------------------------------------------------------------- Downloads
local platform = win and "win" or mac and (arm and "mac_arm" or "mac_x64") or "linux"
local target = ({
  win = "x86_64-pc-windows-msvc", mac_arm = "aarch64-apple-darwin",
  mac_x64 = "x86_64-apple-darwin", linux = "x86_64-unknown-linux-musl",
})[platform]
local archive = win and ".zip" or ".tar.gz"
local GH = "https://github.com/"

local downloads = {
  ripgrep = {
    url = GH .. "BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-" .. target .. archive,
    sha256 = {
      win = "f418ae83e63046a94a7b5f3a44bf3a169f66e689164856ecee02547131c73931",
      mac_arm = "5a145656d5067144001bfce6648767fd3254599aa736f1ffdb7fb907760b8ca1",
      mac_x64 = "aa9183b0e0bfac03c5818895ad18b75001c402d230063898abfe5a58cd413caa",
      linux = "54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0",
    },
  },
  fd = {
    url = GH .. "sharkdp/fd/releases/download/v10.5.2/fd-v10.5.2-" .. target .. archive,
    sha256 = {
      win = "7edac75ef96b7e9a01ebb251a21ee86ea365a09adcfb865f1ec3346a906153b6",
      mac_arm = "81bf98a16d3d7230e4a9123fcede243d71ea31a577113476ed43f1cdf4773162",
      mac_x64 = "0f02e6000a8c896cd254cf4dccc7da1e604e77a32c6783609eed5e4cb07785e3",
      linux = "7e2d07fa2b8807642aaec67b7e2972a9fbe4db26fcb340a7372392db42b26694",
    },
  },
  lazygit = {
    url = GH .. "jesseduffield/lazygit/releases/download/v0.68.0/lazygit_0.68.0_"
      .. ({ win = "windows_x86_64", mac_arm = "darwin_arm64", mac_x64 = "darwin_x86_64", linux = "linux_x86_64" })[platform]
      .. archive,
    strip = 0,
    sha256 = {
      win = "b8268b59245b7c78267137000194ff23c9072c9d7797689b82f8c7f67e1687b8",
      mac_arm = "fe9fec74347dd42eb82d89c85ad0cfc8182b127d64ab1abc10168ae5c810862e",
      mac_x64 = "c1959acf74a07087eb5892a7064981a16b8438973723950a2936d6e76a3b1901",
      linux = "a6d8b2b1e193f5a51cd69d7f33009d38842e57740a38099deb0a2865cd7c58a4",
    },
  },
  -- Only when the computer has no usable Python.
  python = {
    url = GH .. "astral-sh/python-build-standalone/releases/download/20261215/cpython-3.13.18%2B20261215-"
      .. target:gsub("musl", "gnu") .. "-install_only_stripped.tar.gz",
    sha256 = {
      win = "8eeb270d51cc9cd544cb6c314719f170b251859b61016ec7915494d016ef5932",
      mac_arm = "d48c41b0e03bb060c3a87e18b00e4b1947671fb0286fa6c9066e1637f40c82c8",
      mac_x64 = "f42a1c210e73a27dcbecb5bafc0ef6733b5d9f2606c73fc714ecef3e3428cfc0",
      linux = "ff74eb4cbfedf13968cb04545b4626bbcd1c05bf976f7dbaa625cb5143ef44b7",
    },
  },
  -- Java's language server, and Lombok support for it. Mason's copy of the
  -- server points at a nightly build that Eclipse deletes; this one stays.
  -- 1.61 is the last version that runs on Java 21. Later ones need Java 25.
  jdtls = {
    url = "https://download.eclipse.org/jdtls/milestones/1.61.0/jdt-language-server-1.61.0-202609031315.tar.gz",
    strip = 0,
    sha256 = { [platform] = "338e7e73d61836651ba2453919a0d34fa763eb4e7c03342092309bffb8934c64" },
  },
  lombok = {
    url = "https://repo1.maven.org/maven2/org/projectlombok/lombok/1.18.48/lombok-1.18.48.jar",
    file = "lombok.jar",
    sha256 = { [platform] = "85477a4655ebb2c074a9099cfb749be454449fee564d4282610df1b85f7c508b" },
  },
  -- Windows only: Git when it is missing, and a compiler for syntax parsers.
  git = {
    url = GH .. "git-for-windows/git/releases/download/v2.56.1.windows.2/MinGit-2.56.1.2-64-bit.zip",
    strip = 0,
    sha256 = { win = "e9a9cad9be796c049d2bf709aadb728d85615011675b8e0c67548bda66f30d28" },
  },
  compiler = {
    url = GH .. "skeeto/w64devkit/releases/download/v2.12.1/w64devkit-x64-2.12.1.7z.exe",
    sha256 = { win = "4b83a2d99084cd47a63d7845cfcf6cb21423a2b941ef59f7b17d152d82e3333a" },
  },
}

-- Downloads and unpacks one of the above. Returns what went wrong, if anything.
local function try_fetch(name)
  local item, dir = downloads[name], root .. "/tools/" .. name
  local stamp = dir .. "/.source"
  if read(stamp) == item.url then return end
  say("downloading " .. name)
  local file = root .. "/cache/" .. vim.fs.basename(item.url)
  vim.fn.mkdir(root .. "/cache", "p")
  local got = run({ "curl", "-fsSL", "--retry", "3", "-o", file, item.url })
  if got.code ~= 0 then return "could not download " .. item.url .. "\n" .. got.stderr end
  if vim.fn.sha256(vim.fn.readblob(file)) ~= item.sha256[platform] then
    return name .. " does not match its expected checksum"
  end
  vim.fn.delete(dir, "rf") -- an older version
  vim.fn.mkdir(dir, "p")
  local unpack
  if item.file then
    vim.uv.fs_copyfile(file, dir .. "/" .. item.file)
    return write(stamp, item.url)
  elseif file:match("%.exe$") then -- a self-extracting archive
    unpack = { file, "-y", "-o" .. dir:gsub("/", "\\") }
  else
    local tar = win and vim.env.SystemRoot .. "\\System32\\tar.exe" or "tar"
    unpack = { tar, "-xf", file, "--strip-components=" .. (item.strip or 1), "-C", dir }
  end
  got = run(unpack)
  if got.code ~= 0 then return "could not unpack " .. file .. "\n" .. got.stderr end
  write(stamp, item.url)
end
local function fetch(name)
  local problem = try_fetch(name)
  if problem then die(problem) end
end

---------------------------------------------------------------- Environment
local function find_tools()
  local missing = {}
  local java, node = find_java(), find_node()
  if not java then missing[#missing + 1] = NEEDS_JAVA end
  if not node then missing[#missing + 1] = NEEDS_NODE end
  if mac and run({ "xcode-select", "-p" }).code ~= 0 then
    missing[#missing + 1] = "Apple's command line tools (Git and a compiler): run xcode-select --install"
  elseif not win and not (which("git") and which("cc")) then
    missing[#missing + 1] = "Git and a C compiler, from your package manager"
  end
  if #missing > 0 then
    say("this is missing or too old:")
    for _, item in ipairs(missing) do io.stderr:write("  - " .. item .. "\n") end
    die("install it, or unpack Java or Node into " .. root .. ", then run nv again")
  end

  local t = root .. "/tools/"
  local first = { t .. "ripgrep", t .. "fd", t .. "lazygit", t .. "jdtls/bin", node, java .. "/bin" }
  local last = {}
  if not (python_ok("python3") or python_ok("python")) then
    fetch("python")
    table.insert(first, t .. (win and "python" or "python/bin"))
  end
  if win then
    if not which("git") then
      fetch("git")
      last[#last + 1] = t .. "git/cmd"
    end
    fetch("compiler")
    last[#last + 1] = t .. "compiler/w64devkit/bin"
  end

  local native = function(path) return win and (path:gsub("/", "\\")) or path end
  local lines = { "JAVA_HOME=" .. native(java) } -- the launcher reads these
  for _, dir in ipairs(first) do lines[#lines + 1] = "FIRST=" .. native(dir) end
  for _, dir in ipairs(last) do lines[#lines + 1] = "LAST=" .. native(dir) end
  write(root .. "/state/env", table.concat(lines, "\n") .. "\n")
  write(root .. "/state/found.json", vim.json.encode({ java = java, node = node }))
  return java, node
end

local function found()
  local ok, saved = pcall(vim.json.decode, read(root .. "/state/found.json"))
  return ok and is_file(root .. "/state/env") and is_file(saved.java .. "/bin/java" .. exe) and is_file(saved.node .. "/node" .. exe)
end

---------------------------------------------------- Plugins, language tools
local log = root .. "/state/setup.log"
local function nvim(...)
  local cmd = { root .. "/bin/nvim" .. exe }
  vim.list_extend(cmd, { "--headless", ... })
  -- Without $NVIM, or flatten.nvim would hand the work to this process and wait.
  local env = vim.fn.environ()
  env.NVIM, env.NV_SETUP = nil, "1"
  env.npm_config_cache, env.PIP_CACHE_DIR = root .. "/cache/npm", root .. "/cache/pip"
  local out = run(cmd, { env = env, clear_env = true, timeout = 30 * 60 * 1000 })
  write(log, read(log) .. out.stdout .. out.stderr .. "\n")
  return out.code == 0
end

local packages = {
  "java-debug-adapter", "java-test", "vtsls", "js-debug-adapter", "angular-language-server",
  "eslint-lsp", "prettier", "pyright", "ruff", "debugpy", "json-lsp", "yaml-language-server",
  "lua-language-server", "stylua", "shfmt", "tree-sitter-cli",
}
local function install()
  say("downloading language tools (the longest step)")
  local installed = root .. (win and "/data/nvim-data" or "/data/nvim") .. "/mason/packages/"
  local failed = packages
  for _ = 1, 2 do -- once more for those that a slow network stopped
    if #failed > 0 then
      nvim("+Lazy! load mason.nvim", "+MasonInstall --force " .. table.concat(failed, " "), "+qa")
      failed = vim.tbl_filter(function(name) return not is_file(installed .. name .. "/mason-receipt.json") end, failed)
    end
  end
  for _, name in ipairs({ "jdtls", "lombok" }) do
    local problem = try_fetch(name)
    if problem then
      failed[#failed + 1] = name
      write(log, read(log) .. problem .. "\n")
    end
  end
  if #failed > 0 then
    say("could not install: " .. table.concat(failed, ", ") .. "\n    details: " .. log .. "\n    to retry: nv --update")
  end
  say("building syntax parsers")
  if not nvim("+luafile " .. vim.fn.fnameescape(root .. "/lib/parsers.lua"), "+qa") then
    say("some syntax parsers failed. Details: " .. log)
  end
end

local commands = {}
function commands.ensure()
  local stamp = root .. " " .. vim.version().major .. "." .. vim.version().minor .. "." .. vim.version().patch
  local first = read(root .. "/state/installed") ~= stamp
  if not first then
    if not found() then find_tools() end
  else -- first start, a newer Neovim, or the folder has moved
    say("setting up in " .. root .. " (a few minutes, once)")
    find_tools()
    fetch("ripgrep")
    fetch("fd")
    fetch("lazygit")
    say("downloading plugins")
    if not nvim("+Lazy! restore", "+qa") then die("could not download plugins. Details: " .. log) end
    install()
    write(root .. "/state/installed", stamp)
    say("ready")
  end
  return first
end
function commands.update()
  if commands.ensure() then return end -- just installed, so already up to date
  say("updating plugins")
  if not nvim("+Lazy! sync", "+qa") then die("could not update plugins. Details: " .. log) end
  install()
  say("updated. Restart your sessions to use the new versions")
end
function commands.doctor()
  local java, node = find_tools()
  print("Neovim  " .. tostring(vim.version()))
  print("Java    " .. java)
  print("Node    " .. node)
  print("Python  " .. (python_ok("python3") and which("python3") or python_ok("python") and which("python") or root .. "/tools/python"))
end
commands[arg[1] or "ensure"]()
