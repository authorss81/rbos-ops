# Shared VFS marker validation helpers for headless QEMU checks and host tests.

# Canonical success markers that legitimately contain the FAIL_CLOSED token.
# The exemption is restricted to these exact marker tokens at line start so
# malformed variants (for example *_FAIL_CLOSED_RELEASE_BROKEN) still fail.
VFS_ALLOWED_FAIL_CLOSED_MARKERS='
RBOS_L5_TMPFS_ACCOUNTING_FAIL_CLOSED_OK
RBOS_L5_TMPFS_FAIL_CLOSED_MAGIC_RELEASE_OK
RBOS_L5_TMPFS_REFCOUNT_FAIL_CLOSED_OK
RBOS_L5_TMPFS_REMOVE_RELEASE_FAIL_CLOSED_OK
RBOS_L5_TMPFS_ROLLBACK_REMOVE_FAIL_CLOSED_OK
RBOS_L5_VFS_ROLLBACK_FAIL_CLOSED_OK
'

vfs_failure_marker_lines() {
    local log="$1"

    # Normalize NULs to spaces and strip CR so CRLF/NUL input cannot hide a
    # marker or split a failure token across records.
    LC_ALL=C tr '\000' ' ' <"$log" |
        LC_ALL=C tr -d '\r' |
        VFS_ALLOWED_FAIL_CLOSED_MARKERS="$VFS_ALLOWED_FAIL_CLOSED_MARKERS" \
        awk '
          BEGIN {
            n_allowed = split(ENVIRON["VFS_ALLOWED_FAIL_CLOSED_MARKERS"],
                              allowed, /[ \t\r\n]+/)
            for (i = 1; i <= n_allowed; i++) {
              if (allowed[i] != "") {
                allow[allowed[i]] = 1
              }
            }
          }
          {
            line = $0

            # Scan every serial record, including standalone or continuation
            # failure lines that do not carry an rbos_l5_ marker prefix.

            # Only an explicitly allowlisted canonical marker may exempt its
            # own FAIL_CLOSED components.  Remove just that leading token;
            # every other token on the line is still scanned below.
            scan = line
            split(line, first, /[ \t]+/)
            if (first[1] in allow) {
              scan = substr(line, length(first[1]) + 1)
            }

            # Split on every non-alphanumeric separator (underscore, hyphen,
            # colon, equals, punctuation, whitespace) and compare
            # case-insensitively so RESULT=FAIL, ERR:FAIL, FAIL-ENOSPC and
            # mixed-case values are all rejected.
            lower = tolower(scan)
            gsub(/[^a-z0-9]+/, " ", lower)
            m = split(lower, parts, /[ \t]+/)
            for (i = 1; i <= m; i++) {
              if (parts[i] == "" || parts[i] == "ok") {
                continue
              }
              if (parts[i] ~ /^fail/) {
                print line
                next
              }
            }
          }'
}

vfs_hot_path_work_valid() {
    local log="$1"

    awk '
      BEGIN {
        bounded_count = 0
        perop_count = 0
        total = 0
        bad = 0
      }
      /^RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK / {
        bounded_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_BOUNDED_OK OPS=6 RC=0 FULL_AUDITS=0 WORK_UNITS=[1-9][0-9]*$/) {
          bad = 1
        } else if (split($0, bounded, "WORK_UNITS=") == 2) {
          total = bounded[2] + 0
        } else {
          bad = 1
        }
      }
      /^RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK / {
        perop_count++
        if ($0 !~ /^RBOS_L5_TMPFS_HOT_PATH_PER_OP_OK READ=[1-9][0-9]* WRITE=[1-9][0-9]* TRUNC=[1-9][0-9]* UNLINK=[1-9][0-9]* RESERVE=[1-9][0-9]* UNRESERVE=[1-9][0-9]*$/) {
          bad = 1
        } else {
          sum = 0
          for (i = 2; i <= NF; i++) {
            split($i, pair, "=")
            sum += pair[2] + 0
          }
          if (sum != total) {
            bad = 1
          }
        }
      }
      END {
        if (bad != 0 || bounded_count != 1 || perop_count != 1 ||
            total <= 0 || total > 256) {
          exit 1
        }
        exit 0
      }' "$log"
}
