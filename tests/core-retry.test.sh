#!/bin/bash
# shellcheck disable=SC1091,SC2154
set -euo pipefail

# shellcheck source=qml-test-helper.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/qml-test-helper.sh"
stage_qml_test core-retry shared
install -m 0755 -- "$root/tests/install-recovery-core-mock.sh" \
  "$test_root/bin/syncshell-core"
SYNCSHELL_RECOVERY_MARKER="$test_root/configured" \
  timeout 15s quickshell --no-color -p "$test_root/shell.qml" 2>&1 \
  | tee "$test_root/output.log"
grep -Fq 'core retry test passed' "$test_root/output.log"
