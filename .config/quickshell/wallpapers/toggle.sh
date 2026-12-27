#!/bin/sh
set -eu
dir=$(dirname "$0")
quickshell ipc -p "$dir" call panel close >/dev/null 2>&1 || exec quickshell -p "$dir" -nd
