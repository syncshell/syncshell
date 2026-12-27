#!/bin/bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/qml-test-helper.sh"
configure_visual_test "$@"
stage_omarchy_test app-lookup hosts/omarchy shared assets
mkdir -p -- "$test_root/home/my apps" "$test_root/path"
printf '#!/bin/sh\n' >"$test_root/home/my apps/tool"
cp -- "$test_root/home/my apps/tool" "$test_root/path/syncshell-tui"
chmod 755 -- "$test_root/home/my apps/tool" "$test_root/path/syncshell-tui"
# mise's link of a program: "which" fails once mise no longer has it.
mkdir -p -- "$test_root/home/mise/shims"
printf '#!/bin/sh\n[ "$1 $2" = "which active" ]\n' >"$test_root/home/mise/mise"
chmod 755 -- "$test_root/home/mise/mise"
ln -s ../mise "$test_root/home/mise/shims/active"
ln -s ../mise "$test_root/home/mise/shims/removed"
printf 'text\n' >"$test_root/home/plain.txt"
export HOME="$test_root/home" PATH="$test_root/path:/usr/bin"
timeout "$visual_test_timeout" quickshell --no-color -p "$test_root/shell.qml"
