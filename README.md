# nv

Neovim as an IDE and a terminal multiplexer, in one folder, for Windows, Linux and Mac. It is [LazyVim](https://lazyvim.org) with Java, TypeScript, Angular and Python support, and a few files on top.

## Start

You need:

- Java 21 or newer (a JDK)
- Node 22.22.3+, 24.15+ or 26+
- Git and a C compiler. On a Mac, `xcode-select --install`. On Windows, `nv` downloads both into the folder if needed.

Download and unzip the one for your system:

| System | Download | Tested |
|---|---|---|
| Mac, Apple silicon | [nv-mac-apple-silicon.zip](https://github.com/daren-danganan/terminal-based-ide/releases/latest/download/nv-mac-apple-silicon.zip) | macOS 27 |
| Mac, Intel | [nv-mac-intel.zip](https://github.com/daren-danganan/terminal-based-ide/releases/latest/download/nv-mac-intel.zip) | Not yet |
| Linux, x64 | [nv-linux-x64.zip](https://github.com/daren-danganan/terminal-based-ide/releases/latest/download/nv-linux-x64.zip) | Ubuntu 24.04 |
| Windows, x64 | [nv-windows-x64.zip](https://github.com/daren-danganan/terminal-based-ide/releases/latest/download/nv-windows-x64.zip) | Not yet |

A checkout of this repository doesn't include the `nv` program. Copy it in from a download, or build it (see below).

Then run `./nv`, or `nv` on Windows. The first start downloads everything else into this folder, about 700 MB. It installs nothing and needs no admin rights. To remove it, delete the folder. You can also unpack Java or Node into this folder instead of installing them.

If something is missing or too old, `nv` says what. `nv --doctor` shows what it found. For icons, use a [Nerd Font](https://www.nerdfonts.com) in your terminal.

## Use

| Command | Does |
|---|---|
| `nv` | Start, or return to, the session `main` |
| `nv work` | The same, for a session called `work` |
| `nv -l` | List running sessions |
| `nv --update` | Update plugins and language tools |
| `nv --doctor` | Show which Java, Node and Python it uses |
| `nv --help` | Show these commands and the first keys to know |

Inside it, `Ctrl+\ ?` shows every shortcut, and `F1` searches every command. [KEYS.md](KEYS.md) is the same list.

New to it? [GUIDE.md](GUIDE.md) walks you through the first 10 minutes. `Space h` opens it inside.

On a Mac, `bash launcher/mac-app.sh` makes `nv.app`, which opens `nv` in iTerm if you have it, or in Terminal. Keep it in this folder and drag it to the Dock.

## Settings for one computer

These go in `settings.lua` beside `nv`. Git ignores it. Everything is optional:

    return {
      vault = "~/notes",      -- your Obsidian vault
      scratch = "~/scratch",  -- where scratch files go
      claude = true,          -- false switches Claude Code off, or give the path to `claude`
    }

Claude Code is a separate download, and you sign in to it yourself. This folder holds no keys or logins.

## Obsidian

Notes are ordinary files in your vault, and the folders and formats for new notes, daily notes and templates come from the vault's own settings. Saving a note never rewrites its properties. These still need the Obsidian app: Bases, Canvas, the graph, and templates that use Templater (`<% %>` is inserted as it is, not run).

## Upkeep

Plugin versions are fixed in `config/nvim/lazy-lock.json` until you run `nv --update`. Neovim, ripgrep, fd and lazygit versions are fixed in `launcher/src/download.rs` and `lib/setup.lua`.

## Build and test

`nv` itself is a small Rust program in `launcher`. The downloads include it, so you only need Rust to change it:

    cargo build --release --manifest-path launcher/Cargo.toml
    cp launcher/target/release/nv .

    cargo test --manifest-path launcher/Cargo.toml
    tools/nvim-0.13.0/bin/nvim --clean -l tests/run.lua
    bash tests/session_test.sh     # needs tmux, as the test's terminal
