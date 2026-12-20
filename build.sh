#!/usr/bin/env bash
set -e

cd "$(dirname "$0")"

mkdir -p build
jai source/main.jai -output_path "$PWD/build"
./build/main