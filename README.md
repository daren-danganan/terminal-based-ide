# nv

Neovim as an IDE and a terminal multiplexer, in one folder, for Windows, Linux and Mac. It is [LazyVim](https://lazyvim.org) with Java, TypeScript, Angular and Python support, and a few files on top.

## Start

You need:

- Java 21 or newer (a JDK)
- Node 22.22.3+, 24.15+ or 26+
- Git and a C compiler. On a Mac, `xcode-select --install`. On Windows, `nv` downloads both into the folder if needed.

Then run `./nv`, or `nv.cmd` on Windows. The first start downloads everything else into this folder, about 700 MB. It installs nothing and needs no admin rights. To remove it, delete the folder. You can also unpack Java or Node into this folder instead of installing them.

If something is missing or too old, `nv` says what. `nv --doctor` shows what it found. For icons, use a [Nerd Font](https://www.nerdfonts.com) in your terminal.

## Use

| Command | Does |
|---|---|
| `nv` | Start, or return to, the session `main` |
| `nv work` | The same, for a session called `work` |
| `nv -l` | List running sessions |
| `nv --update` | Update plugins and language tools |

See [KEYS.md](KEYS.md) for shortcuts.

## Upkeep

Plugin versions are fixed in `config/nvim/lazy-lock.json` until you run `nv --update`. Neovim, ripgrep, fd and lazygit versions are fixed in `nv`, `nv.cmd` and `lib/setup.lua`.

## Tests

    tools/nvim/bin/nvim --clean -l tests/run.lua
    bash tests/session_test.sh     # needs tmux, as the test's terminal
