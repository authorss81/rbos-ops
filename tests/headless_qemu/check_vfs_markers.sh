#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=tests/headless_qemu/vfs_checks_lib.sh
source "$ROOT/tests/headless_qemu/vfs_checks_lib.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail_host() {
    echo "[FAIL] vfs marker host test: $*" >&2
    exit 1
}

write_log() {
    local name="$1"
    shift
    printf '%s\n' "$@" >"$TMP/$name"
}

expect_failure_marker() {
    local name="$1"
    local description="$2"
    local bad

    bad="$(vfs_failure_marker_lines "$TMP/$name")"
    if [ -z "$bad" ]; then
        fail_host "$description (failure marker was not detected)"
    fi
}

expect_no_failure_marker() {
    local name="$1"
    local description="$2"
    local bad

    bad="$(vfs_failure_marker_lines "$TMP/$name")"
    if [ -n "$bad" ]; then
        fail_host "$description (unexpected failure marker: $bad)"
    fi
}

expect_hot_path_valid() {
    local name="$1"
    local description="$2"

    if ! vfs_hot_path_work_valid "$TMP/$name"; then
        fail_host "$description (valid hot-path marker rejected)"
    fi
}

expect_hot_path_invalid() {
    local name="$1"
    local description="$2"

    if vfs_hot_path_work_valid "$TMP/$name"; then
        fail_host "$description (invalid hot-path marker accepted)"
    fi
}

write_log fail_closed_ok.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1'
expect_no_failure_marker fail_closed_ok.log \
    'FAIL_CLOSED status markers must remain allowed'

write_log ok_with_fail.log 'RBOS_L5_TMPFS_CHECK_OK FAIL'
expect_failure_marker ok_with_fail.log \
    'FAIL token on a line also containing _OK must fail'

write_log ok_with_failed.log 'RBOS_L5_TMPFS_CHECK_OK FAILED'
expect_failure_marker ok_with_failed.log \
    'FAILED token on a line also containing _OK must fail'

write_log failed_suffix.log 'RBOS_L5_TMPFS_CHECK_FAILED_OK'
expect_failure_marker failed_suffix.log \
    'FAILED marker component with _OK suffix must fail'

write_log fail_suffix.log 'RBOS_L5_FAIL reason=injected'
expect_failure_marker fail_suffix.log \
    'RBOS_L5_FAIL marker must fail'

write_log mixed_fail_closed.log 'RBOS_L5_TMPFS_CHECK_OK FAIL_CLOSED FAIL'
expect_failure_marker mixed_fail_closed.log \
    'FAIL token next to FAIL_CLOSED must still fail'

write_log ok_with_punctuated_fail.log 'RBOS_L5_TMPFS_CHECK_OK work=1 FAIL!'
expect_failure_marker ok_with_punctuated_fail.log \
    'punctuated FAIL token on a line also containing _OK must fail'

write_log ok_with_key_fail.log 'RBOS_L5_TMPFS_CHECK_OK RESULT=FAIL'
expect_failure_marker ok_with_key_fail.log \
    'key=FAIL value must fail even on a line containing _OK'

write_log ok_with_colon_fail.log 'RBOS_L5_TMPFS_CHECK_OK ERR:FAIL'
expect_failure_marker ok_with_colon_fail.log \
    'colon-delimited ERR:FAIL must fail'

write_log ok_with_hyphen_fail.log 'RBOS_L5_TMPFS_CHECK_OK FAIL-ENOSPC'
expect_failure_marker ok_with_hyphen_fail.log \
    'hyphen-delimited FAIL-ENOSPC must fail'

write_log prefixed_fail.log 'prefix RBOS_L5_FAIL reason=injected'
expect_failure_marker prefixed_fail.log \
    'prefixed RBOS_L5 marker must be scanned independently of line start'

write_log mixed_case_failure.log 'RBOS_L5_TMPFS_CHECK_OK result=Fail'
expect_failure_marker mixed_case_failure.log \
    'mixed-case failure value must fail'

write_log mixed_case_failed.log 'RBOS_L5_TMPFS_CHECK_OK status=fAiLeD'
expect_failure_marker mixed_case_failed.log \
    'mixed-case FAILED value must fail'

write_log malformed_fail_closed.log 'RBOS_L5_TMPFS_FAIL_CLOSED_RELEASE_BROKEN'
expect_failure_marker malformed_fail_closed.log \
    'FAIL_CLOSED exemption must not allow unlisted variants'

write_log bare_fail_closed.log 'RBOS_L5_TMPFS_FAIL_CLOSED'
expect_failure_marker bare_fail_closed.log \
    'bare FAIL_CLOSED marker must not be exempted'

write_log prefixed_allowed_fail_closed.log \
    'prefix RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1'
expect_failure_marker prefixed_allowed_fail_closed.log \
    'prefixed FAIL_CLOSED marker must not receive the canonical exemption'

write_log allowed_fail_closed_extra_fail.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1 result=Fail'
expect_failure_marker allowed_fail_closed_extra_fail.log \
    'failure value next to an allowlisted FAIL_CLOSED marker must still fail'

printf 'RBOS_L5_TMPFS_CHECK_OK FAIL\r\n' >"$TMP/crlf_fail.log"
expect_failure_marker crlf_fail.log \
    'CRLF-terminated failure marker must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK\000RESULT=FAIL\n' >"$TMP/nul_fail.log"
expect_failure_marker nul_fail.log \
    'NUL-separated failure value must fail'

printf 'prefix\000RBOS_L5_FAIL reason=injected\n' >"$TMP/nul_prefixed_fail.log"
expect_failure_marker nul_prefixed_fail.log \
    'NUL-prefixed RBOS_L5 failure marker must fail'

printf 'RBOS_L5_TMPFS_CHECK_OK\r\n' >"$TMP/crlf_ok.log"
expect_no_failure_marker crlf_ok.log \
    'CRLF-terminated success marker must remain accepted'

write_log hot_path_valid.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_valid hot_path_valid.log \
    'nonzero bounded and per-operation work counts must pass'

write_log hot_path_zero_total.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=0' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_zero_total.log \
    'WORK_UNITS=0 must fail'

write_log hot_path_zero_padded.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=00' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_zero_padded.log \
    'zero-padded WORK_UNITS=00 must fail'

write_log hot_path_zero_op.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=8' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=0 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_zero_op.log \
    'a zero per-operation work count must fail'

write_log hot_path_missing_op.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=9'
expect_hot_path_invalid hot_path_missing_op.log \
    'a missing per-operation marker must fail'

write_log hot_path_mismatch.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=10' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=3 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_mismatch.log \
    'a total that disagrees with per-operation counts must fail'

write_log hot_path_over_limit.log \
    'RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=257' \
    'RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=1 WRITE=1 TRUNC=1 UNLINK=251 RESERVE=1 UNRESERVE=2'
expect_hot_path_invalid hot_path_over_limit.log \
    'work counts above the bounded limit must fail'


write_log multiline_standalone_fail.log \
    'RBOS_L5_TMPFS_CHECK_OK' \
    'RESULT=FAIL'
expect_failure_marker multiline_standalone_fail.log \
    'standalone continuation failure line without rbos_l5 prefix must fail'

write_log multiline_fail_closed.log \
    'RBOS_L5_TMPFS_CHECK_OK' \
    'FAIL_CLOSED'
expect_failure_marker multiline_fail_closed.log \
    'continuation FAIL_CLOSED token without allowlisted prefix must fail'

write_log standalone_fail.log 'prefix FAIL'
expect_failure_marker standalone_fail.log \
    'standalone failure token without rbos_l5 prefix must fail'

write_log allowed_then_continuation_fail.log \
    'RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK CHILD_CLEANED=1 STATE_FREED=1' \
    'RESULT=FAIL'
expect_failure_marker allowed_then_continuation_fail.log \
    'continuation failure after an allowlisted line must fail'

write_log plain_boot.log 'boot: ok' 'no issue here'
expect_no_failure_marker plain_boot.log \
    'non-failure boot records must remain accepted'

echo "[PASS] vfs marker host tests: failure markers are scanned across _OK lines and hot-path work counts must be nonzero"
