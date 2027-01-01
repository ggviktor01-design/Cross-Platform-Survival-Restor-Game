#!/bin/sh
set -eu
cd "$(dirname "$0")"
g++ -std=c++17 -O3 -ffp-contract=off -Wall -Wextra -Wpedantic -Werror -fstack-protector-strong -Wl,-z,relro,-z,now -o Hatarfeny3D game.cpp -l:libSDL2-2.0.so.0 -l:libcairo.so.2 -lm
