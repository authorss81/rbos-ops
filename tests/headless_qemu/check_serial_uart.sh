#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "[FAIL] qemu-system-x86_64 not found on PATH" >&2
    exit 1
}

make iso

LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

set +e
python3 - "$LOG" <<'PY'
import os
import select
import subprocess
import sys
import time

log_path = sys.argv[1]
command = [
    "qemu-system-x86_64",
    "-cdrom", "rbos.iso",
    "-serial", "stdio",
    "-display", "none",
    "-no-reboot",
]
session = [
    'echo RBOS_L6_SERIAL_UART_"OK"',
    'echo RBOS_L6_SERIAL_UART_DEV_"OK" > /dev/uart',
    'uname > /dev/uart',
    'cat /initrd/etc/motd > /dev/uart',
    'echo uart vfs roundtrip verified > /tmp/rbos/uart_rt.txt',
    'wc /tmp/rbos/uart_rt.txt',
    'cp /tmp/rbos/uart_rt.txt /tmp/rbos/uart_rt_copy.txt',
    'wc /tmp/rbos/uart_rt_copy.txt',
    'cat /tmp/rbos/uart_rt_copy.txt > /dev/uart',
    'ls -l /dev',
    "exit",
]

process = subprocess.Popen(
    command,
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
)
stream = process.stdout
descriptor = stream.fileno()
deadline = time.time() + 45.0
buffer = b""
sent = False
timed_out = False
log = open(log_path, "wb")

try:
    while True:
        if time.time() > deadline:
            timed_out = True
            process.kill()
            break

        ready, _, _ = select.select([descriptor], [], [], 0.2)
        if ready:
            chunk = os.read(descriptor, 4096)
            if chunk:
                log.write(chunk)
                log.flush()
                buffer += chunk
                if not sent and b"SHELL_READY" in buffer:
                    for line in session:
                        for byte in (line + "\n").encode():
                            try:
                                process.stdin.write(bytes([byte]))
                                process.stdin.flush()
                            except BrokenPipeError:
                                break
                            time.sleep(0.003)
                    sent = True
            elif process.poll() is not None:
                break
        elif process.poll() is not None:
            break

    try:
        status = process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        process.kill()
        status = process.wait()
finally:
    log.close()

if timed_out:
    status = 124
sys.exit(status)
PY
QEMU_RC=$?
set -e

require_marker() {
    local marker="$1"
    local description="$2"
    if ! grep -qF "$marker" "$LOG"; then
        echo "[FAIL] $description ($marker missing)" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

require_marker 'RBOS_L6_INIT_OK PID=1' 'PID 1 init was not registered'
require_marker 'RBOS_L6_SHELL_READY' 'interactive shell was not ready'
require_marker 'RBOS_L6_SERIAL_UART_OK' 'interactive shell output was not delivered over COM1 serial'
require_marker 'RBOS_L6_SERIAL_UART_DEV_OK' '/dev/uart write did not reach COM1 serial'
require_marker 'RBOS_L6_BOOT_OK' 'Layer 6 boot marker missing'
require_marker 'RBOS_L4_ACPI_POWEROFF' 'ACPI poweroff marker missing'

if grep -q 'RBOS_L6_COREUTILS_FAIL' "$LOG"; then
    echo "[FAIL] coreutils reported a failure" >&2
    cat "$LOG" >&2
    exit 1
fi

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

# Verify genuine VFS/devfs/tmpfs serial assertions emitted AFTER SHELL_READY.
# Expected strings below never appear literally in the typed command lines
# (so interactive tty echo of commands cannot satisfy them); they are produced
# only by executing uname/cat/wc/ls against real files and /dev/uart.
python3 - "$LOG" <<'PY'
import re
import sys

raw = open(sys.argv[1], "rb").read().decode("utf-8", errors="replace")
text = raw.replace("\r\n", "\n")
idx = text.find("RBOS_L6_SHELL_READY")
if idx < 0:
    print("[FAIL] SHELL_READY not found for post-shell serial checks", file=sys.stderr)
    sys.exit(1)
post = text[idx:]

checks = [
    ("Redblue Sovereign OS rbos 0.1.0 x86_64" in post,
     "uname > /dev/uart did not emit uname output to /dev/uart"),
    ("Welcome to Redblue Sovereign OS" in post,
     "cat /initrd/etc/motd > /dev/uart did not emit motd via /dev/uart"),
    ("1 4 28 /tmp/rbos/uart_rt.txt" in post,
     "wc on freshly written /tmp/rbos/uart_rt.txt returned wrong line/word/byte counts"),
    ("1 4 28 /tmp/rbos/uart_rt_copy.txt" in post,
     "wc after cp to /tmp/rbos/uart_rt_copy.txt returned wrong counts"),
    (post.count("uart vfs roundtrip verified") >= 2,
     "cat copy > /dev/uart did not emit roundtripped file content via /dev/uart"),
    (re.search(r"(?m)^- \d+ uart$", post) is not None,
     "ls -l /dev did not list the uart device node"),
]
failed = [msg for ok, msg in checks if not ok]
if failed:
    for msg in failed:
        print("[FAIL] " + msg, file=sys.stderr)
    sys.stderr.write(text)
    sys.exit(1)
PY

echo "[PASS] serial-uart: COM1 serial console, VFS/devfs /dev/uart redirection and tmpfs roundtrip verified in headless QEMU"
