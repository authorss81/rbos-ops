# PS/2 Keyboard Read Gate and Lifecycle Contract (rbos-030)

Fresh/uninitialized keyboards keep the legacy pure-driver contract: decoding,
delivery, IRQ servicing, and character/line reads operate on directly created
`keyboard_new()` drivers in both scancode sets without requiring a prior
`keyboard_init`. Mirrored/queued byte paths are bounded by the inbox, queue,
event, typed, and name-table caps.

Explicit failure state is still fail-closed. A keyboard with `failed_closed`
set (including truthy `"yes"`/`1` forms) or an invalid scancode set rejects
decode, delivery, IRQ servicing, and reads with `fail_closed`,
`bad_scancode_set`, or the recorded closed reason, discarding/accounting queued
and buffered bytes. A disabled controller rejects delivery and IRQ service with
`keyboard_disabled` before the closed-state check; a closed keyboard whose
controller is still enabled reports `fail_closed`. Corrupted structural state
is normalized deterministically, missing optional tables/controllers default to
fresh ones, and `keyboard_init` can recover from `bad_keyboard_state`,
`bad_controller_state`, and `bad_name_table` fail-closed states.

`keyboard_read_char` consumes one UTF-8 code point from an entry and preserves
the remaining bytes without loss. `keyboard_read_line` returns bounded lines
by byte length, preserves the trailing `\n`, rejects partial lines with
`partial`, and returns `truncated: yes` whenever an entry/line cap or malformed
entry dropped bytes. `keyboard_init` runs controller self-test, interface test,
config sanitization, and the device Set 2/enable-scanning handshake; any
failure locks the controller and records a bounded `init_reason`.

Module helpers (`pk_*`, `controller_new`, `keyboard_new`, `new_controller`,
`ps2_new`, `new_keyboard`) are module-public only because the simulator module
scope has no `private` visibility; callers should treat `pk_*` as internal
implementation detail and prefer `controller_new` / `keyboard_new` aliases.

## Hardening invariants

- `pk_controller_copy` and `pk_keyboard_copy` deep-copy mutable list fields
  (`out`, `response_flags`, `kbd_wire`, `inbox`, `events`, `queue`, `pause_*`)
  while preserving malformed raw values so sanitizers can count them.
- Typed-byte accounting and ASCII status are derived from
  `bytes_from_text(typed)`; stale `typed_bytes` / `typed_ascii` metadata is
  ignored and reset on every clear, flush, or fail-closed path.
- `pk_cap_text`, name-table validation, typed-text growth, and line reads cap
  by UTF-8 byte length, never by character count.
- `pk_set_bit` accepts only strict numeric `0`/`1` toggles, rejects bit indexes
  outside `0..63`, and refuses changes that would exceed `PS2_MASK_CAP`.
- Replay text and IRQ-aggregated text are capped to `PS2_TYPED_CAP`; decode
  replay stepping is bounded by the pause step cap.
- `controller_read_data` validates stored output bytes and a `failed_closed`
  controller rejects reads with `bad_controller_state`; desync accounting
  counts only unconsumed output bytes using the clamped output cursor.
