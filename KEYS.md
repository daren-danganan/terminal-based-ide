# Keys

`Space` waits and shows what you can press next. `Space k` opens this page and `q` closes it. In a shell, use `Ctrl+\ ?`. `F1` searches every command. New here? `Space h` opens a short guide.

## Panes, tabs and sessions: the same in files, the sidebar and shells

| Key | Does |
|---|---|
| `Ctrl+h` `j` `k` `l` | Go left, down, up, right |
| `F6` or `Ctrl+\` twice | Go to the last pane |
| `F7` or `Ctrl+\ z` | Zoom a pane, and back |
| `Ctrl+arrows` | Resize |
| `Ctrl+\ r` | Resize mode: `h j k l` until another key. Use this on a Mac |
| `Alt+1` to `9` or `Ctrl+\ 1` to `9` | Go to a tab |
| `Ctrl+\ v` / `Ctrl+\ s` | New shell to the right / below |
| `Ctrl+\ c` | New shell in a tab |
| `Ctrl+\ x` | Close a pane. Its shell keeps running: `Space ,` finds it |
| `Ctrl+\ d` | Detach. `nv` brings everything back |
| `Ctrl+\ w` | Switch session, or connect over SSH |
| `Ctrl+\ [` | Scroll and copy with Vim keys. `i` returns to the shell |
| `Ctrl+\ Ctrl+l` (or `h` `j` `k`) | Send that key to the shell. A shell alone in its tab gets it directly |

## From VS Code

| Key | Does | If your terminal doesn't pass it on |
|---|---|---|
| `Ctrl+p` | Go to file | `Space Space` |
| `Ctrl+Shift+p`, `F1` | Command palette | `F1` |
| `Ctrl+f` | Find in file | `/` |
| `Ctrl+Shift+f` | Find in project | `Space /` |
| `Ctrl+Shift+h` | Replace in project | `Space s r` |
| `Ctrl+b` | Sidebar | `Space e` |
| `` Ctrl+` `` | Terminal panel | `Ctrl+\ t` |
| `Ctrl+Tab` | Next file | `Shift+l`, `Shift+h` |
| `Ctrl+F4` | Close file | `Space b d` |
| `Ctrl+s` | Save | |
| `Ctrl+/` | Comment | `g c c` |
| `Ctrl+z`, `Ctrl+Shift+z` | Undo, redo | `u`, `Ctrl+r` |
| `Alt+Up`, `Alt+Down` | Move line | `Alt+k`, `Alt+j` |
| `Shift+Alt+Up`, `Down` | Copy line | `y y p` |
| `F12`, `Shift+F12` | Definition, usages | `g d`, `g r` |
| `F2` | Rename | `Space c r` |
| `Ctrl+.` | Quick fix | `Space c a` |
| `Shift+Alt+f` | Format | `Space c f` |
| `F8` | Next problem | `] d` |
| `Ctrl+Shift+o`, `Ctrl+t` | Symbols in file, project | `Space s s`, `Space s S` |
| `F5` `F9` `F10` `F11` | Debug: start, breakpoint, over, into | `Space d` |
| `Alt+d` | Cursor here, then go to the next match | `1 Q *` |
| `Ctrl+Shift+l` | Cursor at every match | `z q *` |

Mac terminals that pass on `Cmd`, such as Ghostty and kitty, also accept it in place of `Ctrl`.

## Git

| Key | Does |
|---|---|
| `Space g g` | Lazygit: stage files, hunks or lines, commit, amend, reword, squash, reorder, cherry-pick, stash |
| `Space g v` | Review changes side by side, or resolve a conflict in three panes. `Space g q` closes it |
| `Space g F` | History of this file. Select lines first for only their history |
| `] h`, `[ h` | Next, previous change in the file |

In lazygit, `?` lists the keys for the panel you are in.

## Claude Code

| Key | Does |
|---|---|
| `Space a c` | Open or hide Claude Code in a pane |
| `Space a s` | Send the selected lines, or the file selected in the sidebar |
| `Space a b` | Send this file |
| `Space a a`, `Space a d` | Accept, reject the edit shown as a diff |
| `Space a r` | Resume an earlier conversation |

## Obsidian notes, from any project

| Key | Does |
|---|---|
| `Space o o`, `Space o s` | Find a note, search inside notes |
| `Space o n`, `Space o N` | New note, new note from a template |
| `Space o d`, `Space o D` | Today's note, all daily notes |
| `Enter` | Follow a link, list a tag, or tick a checkbox |
| `[[` while typing | Link to a note |
| `Space o b`, `Space o t` | Backlinks, tags |
| `Space o p` | Insert a template |
| `Space o r` | Rename a note and the links to it |
| `Space o a` | Open in the Obsidian app |

## Scratch files: one set, in ~/scratch, for every project

| Key | Does |
|---|---|
| `Space S n` | New scratch: pick a language |
| `Space .` | Find a scratch |
| `Space S g` | Search in scratches |
| `Space r` | Run this file or the selection (Python, Java, JavaScript, TypeScript, shell) |

## Vim keys that changed

| Key | Was | Use instead |
|---|---|---|
| `Ctrl+f`, `Ctrl+b` | Page down, up | `Ctrl+d`, `Ctrl+u` |
| `Ctrl+p` | Up | `k` |
| `Ctrl+t` | Back from a tag | `Ctrl+o` |
| `Ctrl+z` | Suspend | `Ctrl+\ d` |
| `Ctrl+h` `Ctrl+k` while typing | Backspace, special characters | `Backspace` |
| `Ctrl+c` with a selection | Cancel | `Esc` |

`Ctrl+d` still scrolls, as with VS Code's Vim extension, so adding a cursor is `Alt+d`.
