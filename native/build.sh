#!/bin/sh
set -eu
cd "$(dirname "$0")"
cc -std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -fstack-protector-strong -Wl,-z,relro,-z,now -o Hatarfeny game.c -l:libSDL2-2.0.so.0 -l:libcairo.so.2 -lm
