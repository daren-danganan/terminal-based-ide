#!/bin/sh
# Greets you with nv's turtle, then becomes your shell. See lua/config/shell.lua.
printf '\n\033[38;2;234;223;203m'
cat <<'TURTLE'
       ▄▄▄██████████▄▄▄
    ▄████████████████████▄
   ████▀▀▄▄▄▄▄▄▄▄▄▄▄▄▀▀████
  ████  ██▀▀██████████  ████
  ████  ███▄ ▀████████  ████
  ████  ██▀ ▄██▀▀▀▀▀██  ████
    ▄▄▄ ▀████████████▀ ▄▄▄
    ▀▀▀                ▀▀▀
TURTLE
printf '\033[0m\n'
exec "${SHELL:-/bin/sh}"
