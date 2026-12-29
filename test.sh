#!/usr/bin/env bash
set -e

cd "$(dirname "$0")"

mkdir -p build/tests
jai tests/main.jai -output_path "$PWD/build/tests"
./build/tests/main