# Your first 10 minutes

Keep this open while you try things: `Space h` opens it, `q` closes it. In a shell, press `Ctrl+\ ?` first, then `Space h`.

## 1. Know which mode you are in

The bottom left corner says. Most trouble comes from being in the wrong one.

| It says | Your keys | To leave |
|---|---|---|
| `NORMAL` | are commands. `Space` waits and shows what you can press next | `i` starts typing |
| `INSERT` | type text into the file | `Esc` |
| `VISUAL` | extend a selection | `Esc` |
| `TERMINAL` | go to the shell | `Ctrl+\ Ctrl+n`, or move to another pane |

`Ctrl+h` `j` `k` `l` and everything that starts with `Ctrl+\` work in all of them.

## 2. Open a project

`nv` starts with a shell. Go to a project and open a file in it:

    cd ~/my-project
    nvim README.md

The file opens in a new tab, and the shell stays in the first one. `Alt+1` or `Ctrl+\ 1` goes back to it. Then:

- `Ctrl+p` goes to a file by name.
- `Space e` shows or hides the sidebar.
- `Space /` searches the whole project.

The first Java, TypeScript or Python file takes a moment before errors and completion appear.

## 3. Edit

Press `i`, type, then `Esc`. `Ctrl+s` saves, and `u` undoes. `F12` goes to a definition and `Ctrl+o` comes back. `Space r` runs a Python, Java, JavaScript, TypeScript or shell file.

## 4. Work in panes

- `Ctrl+\ v` opens a shell to the right, and `Ctrl+\ s` one below.
- `Ctrl+h` `j` `k` `l` move between panes: left, down, up, right.
- `F7` zooms the pane you are in, and back.
- `Ctrl+\ x` closes a pane.

## 5. Commit

1. `Space g g` opens lazygit.
2. `2` goes to the files. `Space` stages the selected one, and `a` stages all.
3. `c` asks for a message. Type it and press `Enter`.
4. `q` closes lazygit.

`Space g v` shows all your changes side by side first, and `Space g q` closes that.

## 6. Leave and come back

`Ctrl+\ d` leaves everything running, shells included. Run `nv` again to return, even from another terminal window. `nv work` starts a second session called `work`.

To really stop a session, leave the shell with `Ctrl+\ Ctrl+n`, then type `:qa!` and press `Enter`. That also ends its shells, and discards changes you haven't saved. A restart of the computer ends sessions too.

## When something is wrong

| Problem | Try |
|---|---|
| Keys do nothing, or do odd things | `Esc`, then look at the bottom left corner. In a shell, `Ctrl+\ Ctrl+n` first |
| Icons show as boxes | Choose a [Nerd Font](https://www.nerdfonts.com) in your terminal's settings |
| `Alt` keys type symbols on a Mac | Turn on "Option as Meta" or "Option as Alt" in your terminal's settings |
| A VS Code shortcut doesn't work | Your terminal may keep it for itself. The key list (`Space k`) gives another |
| Java or Node isn't found | `nv --doctor` shows what was found |
| A language tool is missing | `nv --update` tries again. `state/setup.log` has the details |
| Notes say there is no vault | Set `vault` in `settings.lua`. The README shows how |

Next: `Space k` for every key, and `F1` to search every command.
