#!/usr/bin/env bash
# Sessions through the real `nv` script in a real terminal (tmux is only the
# test's terminal). Linux and Mac: bash tests/session_test.sh
set -u
root=$(cd "$(dirname "$0")/.." && pwd -P)
t() { tmux -L "nvtest$$" "$@"; }
screen() { t capture-pane -p; }
fail() { echo "FAIL  $1"; screen; t kill-server; exit 1; }
wait_for() { # description, command...
  local what="$1" i; shift
  for i in $(seq 60); do if "$@"; then echo "ok    $what"; return; fi; sleep 0.2; done
  fail "$what"
}
shows() { screen | grep -q -- "$1"; }
name="test$$"

command -v tmux >/dev/null || { echo "skip  sessions: tmux is not installed"; exit 0; }
home=$(mktemp -d /tmp/nvt-XXXXXX) # leave the real one alone
trap 'rm -rf "$home"' EXIT
echo "PS1='$ '" >"$home/.zshrc"
export HOME="$home"
unset NVIM NV_ROOT NV_SESSION
t -f /dev/null new-session -d -x 140 -y 36 "bash --norc"
sleep 1; t send-keys "'$root/nv' $name" Enter
wait_for "a new session starts with a shell at its prompt" shows "TERMINAL"
sleep 1
t send-keys 'MARK=alive; cd /usr' Enter
t send-keys 'C-\' v; sleep 1.5
t send-keys 'pwd' Enter
wait_for "a new pane starts in the same folder" shows '│/usr'
t send-keys 'C-\' d
wait_for "Ctrl+\\ d detaches" shows "Detached from"
running() { "$root/nv" -l | grep -qx "$name"; }
wait_for "nv -l lists the detached session" running
t send-keys "clear; '$root/nv' $name" Enter
sleep 1.5; t send-keys C-h; sleep 0.5
t send-keys 'echo mark=$MARK' Enter
wait_for "reattaching finds the same shells still running" shows "mark=alive"
t kill-server; sleep 1
wait_for "closing the terminal window leaves the session running" running
t -f /dev/null new-session -d -x 140 -y 36 "bash --norc"
t send-keys "'$root/nv' $name" Enter; sleep 2
t send-keys 'C-\' C-n; sleep 0.3; t send-keys ':qa!' Enter; sleep 1.5
stopped() { ! running; }
wait_for ":qa! ends the session" stopped

# A crash leaves the old socket file behind.
t send-keys "'$root/nv' $name" Enter; sleep 2
pkill -9 -f "embed.*$name.sock"; sleep 1
t send-keys "clear; '$root/nv' $name" Enter
wait_for "a session can start again after a crash" running
t send-keys 'C-\' C-n; sleep 0.3; t send-keys ':qa!' Enter; sleep 1
t kill-server
