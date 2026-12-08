#!/usr/bin/env bash
# Runs the GUT tests headless.
#
#   ./run_tests.sh                                      all tests
#   ./run_tests.sh -gtest=res://tests/test_stepping.gd  a single test script
#
# Set GODOT to use a different Godot binary.
set -euo pipefail

project_dir="$(cd "$(dirname "$0")" && pwd)"

if [[ -z "${GODOT:-}" ]]; then
	GODOT="$(command -v godot || true)"
	GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
fi

# Godot needs to import the project once, so that class names can be resolved.
"$GODOT" --headless --path "$project_dir" --import >/dev/null 2>&1

args=("$@")
if [[ " $* " != *" -gtest="* && " $* " != *" -gdir="* ]]; then
	args+=("-gdir=res://tests/" "-ginclude_subdirs")
fi

exec "$GODOT" --headless --path "$project_dir" -s addons/gut/gut_cmdln.gd -gexit "${args[@]}"
