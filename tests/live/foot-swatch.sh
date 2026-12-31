#!/usr/bin/env bash
# Disposable terminal content: 16 ANSI palette swatches + label, kept open for screenshots.
set -u
for i in $(seq 0 15); do printf '\033[48;5;%sm   ' "$i"; done
printf '\033[0m\n'
printf 'Hypr Glass surface test - Foot active theme\n'
exec sleep 900
