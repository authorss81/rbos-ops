#!/usr/bin/env bash
# =============================================================================
# ops-core/verify.sh — Dual-Tier Verification Gate (rbos Track)
# Usage: ops-core/verify.sh <component-name> [target_repo]
# =============================================================================

set -euo pipefail

COMP="${1:-all}"
REPO_DIR="${2:-../target-repo}"

echo "=== RBOS Verification Gate: $COMP ==="
[ -d "$REPO_DIR" ] || { echo "[FAIL] Missing rbos repo at $REPO_DIR" >&2; exit 2; }

RB_BIN="$(command -v rb || true)"
[ -n "$RB_BIN" ] || { echo "[FAIL] 'rb' compiler binary not found on PATH" >&2; exit 3; }

if git -C "$REPO_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    NEW_RB=$( { git -C "$REPO_DIR" ls-files --others --exclude-standard -- "*.rb" "**/*.rb"; git -C "$REPO_DIR" diff --cached --name-only --diff-filter=A -- "*.rb" "**/*.rb"; } 2>/dev/null || true )
    if [ -n "$NEW_RB" ]; then
        echo "[FAIL] Newly created .rb file(s) detected — rename to .rbl (never create new .rb files):" >&2
        echo "$NEW_RB" >&2
        exit 9
    fi
fi

case "$COMP" in
    sim-*)
        RAN=0
        for tf in "$REPO_DIR/sim/tests/"*.rbl "$REPO_DIR/sim/tests/"*.redblue "$REPO_DIR/sim/tests/"*.rb; do
            [ -f "$tf" ] || continue
            RAN=$((RAN + 1))
            if grep -qE '^[[:space:]]*test[[:space:]]+"' "$tf"; then
                (cd "$REPO_DIR/sim" && "$RB_BIN" test "tests/$(basename "$tf")")
            else
                (cd "$REPO_DIR/sim" && "$RB_BIN" run "tests/$(basename "$tf")")
            fi
        done
        [ "$RAN" -gt 0 ] || { echo "[FAIL] No test file found in sim/tests/" >&2; exit 4; }
        echo "[PASS] Tier 1 OS Simulator regression suite ($RAN file(s)) verified cleanly for '$COMP'."
        ;;
    *)
        if [ -f "$REPO_DIR/Makefile" ] && grep -qE "^iso:" "$REPO_DIR/Makefile"; then
            if grep -qE "^sim-test:" "$REPO_DIR/Makefile"; then
                (cd "$REPO_DIR" && "$RB_BIN" --version >/dev/null && make sim-test)
            fi
            (cd "$REPO_DIR" && make iso)
            if command -v qemu-system-x86_64 >/dev/null 2>&1 && [ -f "$REPO_DIR/rbos.iso" ]; then
                timeout 30 qemu-system-x86_64 -cdrom "$REPO_DIR/rbos.iso" -serial stdio -display none -no-reboot | tee /tmp/rbos_serial.log
                grep -qE "RBOS.*BOOT_OK|SHELL_READY|PASS" /tmp/rbos_serial.log || {
                    echo "[FAIL] Headless QEMU serial console did not report ready marker." >&2
                    exit 5
                }
                echo "[PASS] Tier 2 QEMU bare-metal component '$COMP' verified."
            else
                echo "[FAIL] qemu-system-x86_64 or rbos.iso missing for Tier 2 check." >&2
                exit 6
            fi
        else
            echo "[FAIL] Missing Makefile iso target for Tier 2 component '$COMP'." >&2
            exit 7
        fi
        ;;
esac
