module SimKpipe
    constant KPIPE_DEFAULT_CAPACITY to 4096
    constant KPIPE_BUF to 4096
    constant KPIPE_MAX_PIPES to 64
    constant KPIPE_DEFAULT_TABLE_CAPACITY to 16
    constant KPIPE_MAX_CAPACITY to 65536
    constant KPIPE_RING_CHUNK to 256
    constant KPIPE_MAX_WAITERS to 256
    constant KPIPE_MAX_COMPLETIONS to 256
    constant KPIPE_MAX_WAITER_BYTES to 1048576
    constant KPIPE_MAX_COMPLETION_BYTES to 1048576
    constant KPIPE_MAX_QUEUED_BYTES to 1048576
    constant KPIPE_MAX_RETIRED to 64
    constant KPIPE_MAX_FREE_FDS to 256
    constant KPIPE_FD_MAX to 1073741824
    constant KPIPE_FD_INVALID to -1
    constant KPIPE_MAX_SAFE_INT to 9007199254740991
    constant KPIPE_MAX_ZERO_LIST to 65536
    constant KPIPE_MAX_WRITE_BYTES to 1048576
    constant KPIPE_MAX_REASON_LEN to 64
    constant KPIPE_MAX_HMAC_BYTES to 1048576
    constant KPIPE_RING_MAX_KEY_SAMPLES to 64
    constant KPIPE_RING_MAX_KEY_BYTES to 4096
    constant KPIPE_RING_KEY_PREFIX to "/proc/sys/kernel/random/uuid"
    constant KPIPE_RING_ENTROPY_ROUNDS to 8
    constant KPIPE_RING_ENTROPY_MAX_BYTES to 38
    constant KPIPE_RING_MAX_KEY_ENTRIES to 4096
    constant KPIPE_GLOBAL_MAX_RINGS to 512
    constant KPIPE_GLOBAL_MAX_PIPES to 512
    constant KPIPE_GLOBAL_MAX_WAITERS to 2048
    constant KPIPE_GLOBAL_MAX_COMPLETIONS to 2048
    constant KPIPE_GLOBAL_MAX_QUEUED_BYTES to 8388608
    constant KPIPE_XOR54_HI to [3, 2, 1, 0, 7, 6, 5, 4, 11, 10, 9, 8, 15, 14, 13, 12]
    constant KPIPE_XOR54_LO to [6, 7, 4, 5, 2, 3, 0, 1, 14, 15, 12, 13, 10, 11, 8, 9]
    constant KPIPE_XOR92_HI to [5, 4, 7, 6, 1, 0, 3, 2, 13, 12, 15, 14, 9, 8, 11, 10]
    constant KPIPE_XOR92_LO to [12, 13, 14, 15, 8, 9, 10, 11, 4, 5, 6, 7, 0, 1, 2, 3]

    private to kp_ct_hex_nibble_byte_private(kpchnb_b)
        if kpchnb_b >= 48 and kpchnb_b <= 57 then
            give back kpchnb_b - 48
        end
        if kpchnb_b >= 97 and kpchnb_b <= 102 then
            give back kpchnb_b - 87
        end
        give back 16
    end

    private to kp_ct_hex_decode_32_private(kpcd_hex)
        set kpcd_out to []
        set kpcd_bad to 0
        set kpcd_raw to might fail bytes_from_text(kpcd_hex)
        set kpcd_ok to yes
        if kpcd_raw is nothing or is_list(kpcd_raw) is no then
            set kpcd_ok to no
        else if length(kpcd_raw) is not 64 then
            set kpcd_ok to no
        end
        set kpcd_i to 0
        while kpcd_i < 32
            set kpcd_hi to 16
            set kpcd_lo to 16
            if kpcd_ok is yes then
                set kpcd_hi to kp_ct_hex_nibble_byte_private(kpcd_raw[kpcd_i * 2])
                set kpcd_lo to kp_ct_hex_nibble_byte_private(kpcd_raw[kpcd_i * 2 + 1])
            end
            set kpcd_value to 0
            if kpcd_hi <= 15 and kpcd_lo <= 15 then
                set kpcd_value to kpcd_hi * 16 + kpcd_lo
            else
                set kpcd_bad to kpcd_bad + 1
            end
            set kpcd_out to push(kpcd_out, kpcd_value)
            set kpcd_i to kpcd_i + 1
        end
        give back {bytes: kpcd_out, bad: kpcd_bad}
    end

    to kp_ct_equal_text(kpct_a, kpct_b)
        if is_text(kpct_a) is no or is_text(kpct_b) is no then
            give back no
        end
        if length(kpct_a) is not 64 or length(kpct_b) is not 64 then
            give back no
        end
        if lowercase(kpct_a) is not kpct_a or lowercase(kpct_b) is not kpct_b then
            give back no
        end
        set kpct_a_bytes to might fail hex.decode(kpct_a)
        set kpct_b_bytes to might fail hex.decode(kpct_b)
        if is_list(kpct_a_bytes) is no or is_list(kpct_b_bytes) is no then
            give back no
        end
        if length(kpct_a_bytes) is not 32 or length(kpct_b_bytes) is not 32 then
            give back no
        end
        set kpct_diff to 0
        set kpct_i to 0
        while kpct_i < 32
            set kpct_delta to kpct_a_bytes[kpct_i] - kpct_b_bytes[kpct_i]
            set kpct_diff to kpct_diff + kpct_delta * kpct_delta
            set kpct_i to kpct_i + 1
        end
        if kpct_diff is 0 then
            give back yes
        end
        give back no
    end

    to kp_ct_equal_bytes(kpcb_a, kpcb_b)
        if is_list(kpcb_a) is no or is_list(kpcb_b) is no then
            give back no
        end
        if length(kpcb_a) is not 32 or length(kpcb_b) is not 32 then
            give back no
        end
        if kp_bytes_valid(kpcb_a) is no or kp_bytes_valid(kpcb_b) is no then
            give back no
        end
        set kpcb_diff to 0
        set kpcb_i to 0
        while kpcb_i < 32
            set kpcb_delta to kpcb_a[kpcb_i] - kpcb_b[kpcb_i]
            set kpcb_diff to kpcb_diff + kpcb_delta * kpcb_delta
            set kpcb_i to kpcb_i + 1
        end
        if kpcb_diff is 0 then
            give back yes
        end
        give back no
    end

    to kp_ring_hex64_ok(kphex_value)
        if is_text(kphex_value) is no then
            give back no
        end
        if length(kphex_value) is not 64 then
            give back no
        end
        if lowercase(kphex_value) is not kphex_value then
            give back no
        end
        set kphex_decoded to might fail hex.decode(kphex_value)
        if kphex_decoded is nothing or is_list(kphex_decoded) is no or length(kphex_decoded) is not 32 then
            give back no
        end
        give back yes
    end

    to kp_ring_hex64_nonzero(kphex_value)
        if is_text(kphex_value) is no then
            give back no
        end
        if length(kphex_value) is not 64 then
            give back no
        end
        if lowercase(kphex_value) is not kphex_value then
            give back no
        end
        set kphex_decoded to might fail hex.decode(kphex_value)
        if kphex_decoded is nothing or is_list(kphex_decoded) is no or length(kphex_decoded) is not 32 then
            give back no
        end
        if kphex_value is not "0000000000000000000000000000000000000000000000000000000000000000" then
            give back yes
        end
        give back no
    end

    private to kp_ring_byte_xor(kpx_a, kpx_b)
        if kp_is_integer(kpx_a) is no or kp_is_integer(kpx_b) is no then
            give back 0
        end
        if kpx_a < 0 or kpx_a > 255 or kpx_b < 0 or kpx_b > 255 then
            give back 0
        end
        set kpx_out to 0
        set kpx_place to 1
        set kpx_left to kpx_a
        set kpx_right to kpx_b
        set kpx_i to 0
        while kpx_i < 8
            set kpx_abit to kpx_left mod 2
            set kpx_bbit to kpx_right mod 2
            set kpx_out to kpx_out + (kpx_abit + kpx_bbit - 2 * kpx_abit * kpx_bbit) * kpx_place
            set kpx_left to floor(kpx_left / 2)
            set kpx_right to floor(kpx_right / 2)
            set kpx_place to kpx_place * 2
            set kpx_i to kpx_i + 1
        end
        give back kpx_out
    end

    private to kp_ring_key_pad(kpkey_hex, kppad_byte)
        if is_text(kpkey_hex) is no then
            give back nothing
        end
        if length(kpkey_hex) is not 64 then
            give back nothing
        end
        if lowercase(kpkey_hex) is not kpkey_hex then
            give back nothing
        end
        set kpkey_dec to might fail hex.decode(kpkey_hex)
        if kpkey_dec is nothing or is_list(kpkey_dec) is no or length(kpkey_dec) is not 32 then
            give back nothing
        end
        if is_number(kppad_byte) is no then
            give back nothing
        end
        if floor(kppad_byte) is not kppad_byte then
            give back nothing
        end
        if kppad_byte < 0 or kppad_byte > 255 then
            give back nothing
        end
        set kpkey_hi to KPIPE_XOR54_HI
        set kpkey_lo to KPIPE_XOR54_LO
        set kpkey_tail to 54
        if kppad_byte is 92 then
            set kpkey_hi to KPIPE_XOR92_HI
            set kpkey_lo to KPIPE_XOR92_LO
            set kpkey_tail to 92
        end
        set kpkey_out to []
        set kpkey_i to 0
        while kpkey_i < 32
            set kpkey_b to kpkey_dec[kpkey_i]
            set kpkey_out to push(kpkey_out, kpkey_hi[floor(kpkey_b / 16)] * 16 + kpkey_lo[kpkey_b mod 16])
            set kpkey_i to kpkey_i + 1
        end
        set kpkey_i to 0
        while kpkey_i < 32
            set kpkey_out to push(kpkey_out, kpkey_tail)
            set kpkey_i to kpkey_i + 1
        end
        give back kpkey_out
    end

    private to kp_ring_hmac_pads_private(kph_ipad, kph_opad, kph_data)
        if is_list(kph_ipad) is no or is_list(kph_opad) is no or is_list(kph_data) is no then
            give back nothing
        end
        if length(kph_ipad) is not 64 or length(kph_opad) is not 64 then
            give back nothing
        end
        if length(kph_data) > KPIPE_MAX_HMAC_BYTES then
            give back nothing
        end
        if kp_bytes_valid(kph_ipad) is no or kp_bytes_valid(kph_opad) is no or kp_bytes_valid(kph_data) is no then
            give back nothing
        end
        set kph_chk1 to might fail hex.encode(kph_ipad)
        if kph_chk1 is nothing then
            give back nothing
        end
        set kph_chk2 to might fail hex.encode(kph_opad)
        if kph_chk2 is nothing then
            give back nothing
        end
        set kph_chk3 to might fail hex.encode(kph_data)
        if kph_chk3 is nothing then
            give back nothing
        end
        set kph_inner_data to chain(kph_ipad, kph_data)
        set kph_inner to might fail hash.sha256(kph_inner_data)
        if is_text(kph_inner) is no or length(kph_inner) is not 64 then
            give back nothing
        end
        set kph_inner_bytes to might fail hex.decode(kph_inner)
        if kph_inner_bytes is nothing or is_list(kph_inner_bytes) is no or length(kph_inner_bytes) is not 32 then
            give back nothing
        end
        set kph_outer_data to chain(kph_opad, kph_inner_bytes)
        set kph_result to might fail hash.sha256(kph_outer_data)
        if kp_ring_hex64_ok(kph_result) is no then
            give back nothing
        end
        give back kph_result
    end

    private to kp_ring_entropy_clean(kpent_value)
        if is_text(kpent_value) is no then
            give back nothing
        end
        if length(kpent_value) > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back nothing
        end
        set kpent_raw_bytes to might fail bytes_from_text(kpent_value)
        if kpent_raw_bytes is nothing or is_list(kpent_raw_bytes) is no then
            give back nothing
        end
        if length(kpent_raw_bytes) > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back nothing
        end
        for each kpent_raw_byte in kpent_raw_bytes
            if kpent_raw_byte > 127 then
                give back nothing
            end
        end
        set kpent_text to kpent_value
        if length(kpent_text) is 37 then
            if text.slice(kpent_text, 36, 1) is "\n" then
                set kpent_text to text.slice(kpent_text, 0, 36)
            end
        end
        if length(kpent_text) is 38 then
            if text.slice(kpent_text, 36, 2) is "\r\n" then
                set kpent_text to text.slice(kpent_text, 0, 36)
            end
        end
        if length(kpent_text) is not 36 then
            give back nothing
        end
        if text.slice(kpent_text, 8, 1) is not "-" then
            give back nothing
        end
        if text.slice(kpent_text, 13, 1) is not "-" then
            give back nothing
        end
        if text.slice(kpent_text, 18, 1) is not "-" then
            give back nothing
        end
        if text.slice(kpent_text, 23, 1) is not "-" then
            give back nothing
        end
        if text.slice(kpent_text, 14, 1) is not "4" then
            give back nothing
        end
        set kpent_var to text.slice(kpent_text, 19, 1)
        if kpent_var is not "8" and kpent_var is not "9" and kpent_var is not "a" and kpent_var is not "b" then
            give back nothing
        end
        set kpent_hex to text.slice(kpent_text, 0, 8) + text.slice(kpent_text, 9, 4) + text.slice(kpent_text, 14, 4) + text.slice(kpent_text, 19, 4) + text.slice(kpent_text, 24, 12)
        set kpent_bytes to might fail hex.decode(kpent_hex)
        if kpent_bytes is nothing then
            give back nothing
        end
        if is_list(kpent_bytes) is no then
            give back nothing
        end
        if length(kpent_bytes) is not 16 then
            give back nothing
        end
        if hex.encode(kpent_bytes) is not kpent_hex then
            give back nothing
        end
        give back kpent_text
    end

    private to kp_ring_entropy_stat_ok(kpes_stat)
        if is_record(kpes_stat) is no then
            give back no
        end
        if kpes_stat.kind is not "file" then
            give back no
        end
        if kpes_stat.is_symlink is not no then
            give back no
        end
        if kp_is_integer(kpes_stat.size) is no then
            give back no
        end
        if kpes_stat.size < 0 then
            give back no
        end
        if kpes_stat.size > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back no
        end
        give back yes
    end

    private to kp_ring_entropy_stat_lstat(kpes_path)
        set kpes_stat to might fail path.lstat(kpes_path)
        if is_record(kpes_stat) is no then
            give back nothing
        end
        if kpes_stat.kind is not "file" then
            give back nothing
        end
        if kpes_stat.is_symlink is not no then
            give back nothing
        end
        if kp_is_integer(kpes_stat.size) is no then
            give back nothing
        end
        if kpes_stat.size < 0 or kpes_stat.size > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back nothing
        end
        give back kpes_stat
    end

    private to kp_ring_entropy_real(kpes_path)
        set kpes_real_path to might fail path.realpath(kpes_path)
        if kpes_real_path is nothing then
            give back nothing
        end
        set kpes_real to to_text(kpes_real_path)
        if is_text(kpes_real) is no then
            give back nothing
        end
        if length(kpes_real) is 0 then
            give back nothing
        end
        give back kpes_real
    end

    private to kp_ring_entropy_fd_bind_private(kpefb_real)
        if is_text(kpefb_real) is no or length(kpefb_real) is 0 then
            give back nothing
        end
        set kpefb_names to might fail path.list("/proc/self/fd")
        if is_list(kpefb_names) is no then
            give back nothing
        end
        set kpefb_matches to []
        for each kpefb_name in kpefb_names
            if is_text(kpefb_name) is yes or is_number(kpefb_name) is yes then
                set kpefb_fdpath to "/proc/self/fd/" + to_text(kpefb_name)
                set kpefb_link to might fail path.readlink(kpefb_fdpath)
                if type_of(kpefb_link) is "path" then
                    set kpefb_link_text to to_text(kpefb_link)
                    if is_text(kpefb_link_text) is yes and kpefb_link_text is kpefb_real then
                        set kpefb_same to might fail path.same_file(kpefb_fdpath, kpefb_real)
                        if kpefb_same is yes then
                            set kpefb_matches to push(kpefb_matches, kpefb_fdpath)
                        end
                    end
                end
            end
        end
        if length(kpefb_matches) is not 1 then
            give back nothing
        end
        give back kpefb_matches[0]
    end

    private to kp_ring_entropy_fd_unchanged_private(kpefu_fdpath, kpefu_real)
        if is_text(kpefu_fdpath) is no or is_text(kpefu_real) is no then
            give back no
        end
        set kpefu_link to might fail path.readlink(kpefu_fdpath)
        if type_of(kpefu_link) is not "path" then
            give back no
        end
        set kpefu_link_text to to_text(kpefu_link)
        if is_text(kpefu_link_text) is no or kpefu_link_text is not kpefu_real then
            give back no
        end
        set kpefu_same to might fail path.same_file(kpefu_fdpath, kpefu_real)
        if kpefu_same is not yes then
            give back no
        end
        give back yes
    end

    private to kp_ring_entropy_source_trusted()
        if KPIPE_RING_ENTROPY_PATH is nothing then
            give back no
        end
        if is_text(KPIPE_RING_ENTROPY_PATH) is no then
            give back no
        end
        if KPIPE_RING_ENTROPY_PATH is not KPIPE_RING_KEY_PREFIX then
            give back no
        end
        set kpest_stat to kp_ring_entropy_stat_lstat(KPIPE_RING_ENTROPY_PATH)
        if is_record(kpest_stat) is no then
            give back no
        end
        set kpest_real to kp_ring_entropy_real(KPIPE_RING_ENTROPY_PATH)
        if is_text(kpest_real) is no then
            give back no
        end
        if kpest_real is not KPIPE_RING_KEY_PREFIX then
            give back no
        end
        give back yes
    end

    private to kp_ring_entropy_lstat_checked_private(kper_path)
        set kper_stat to might fail path.lstat(kper_path)
        if is_record(kper_stat) is no then
            give back {ok: no, stat: nothing, reason: "entropy_source_untrusted"}
        end
        if kper_stat.kind is not "file" or kper_stat.is_symlink is not no then
            give back {ok: no, stat: nothing, reason: "entropy_source_untrusted"}
        end
        if kp_is_integer(kper_stat.size) is no or kper_stat.size < 0 then
            give back {ok: no, stat: nothing, reason: "entropy_source_untrusted"}
        end
        if kper_stat.size > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back {ok: no, stat: nothing, reason: "entropy_too_large"}
        end
        give back {ok: yes, stat: kper_stat, reason: "ok"}
    end

    private to kp_ring_entropy_lstat_matches_private(kper_a, kper_b)
        if is_record(kper_a) is no or is_record(kper_b) is no then
            give back no
        end
        if kper_a.kind is not kper_b.kind then
            give back no
        end
        if kper_a.is_symlink is not kper_b.is_symlink then
            give back no
        end
        if kper_a.size is not kper_b.size then
            give back no
        end
        give back yes
    end

    private to kp_ring_entropy_read_once_private(kper_path)
        set kper_pre to kp_ring_entropy_lstat_checked_private(kper_path)
        if is_record(kper_pre) is no or kper_pre.ok is not yes then
            if is_record(kper_pre) is yes then
                give back {ok: no, value: nothing, reason: kper_pre.reason}
            end
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        set kper_pre_real to kp_ring_entropy_real(kper_path)
        if is_text(kper_pre_real) is no then
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        if kper_pre_real is not kper_path then
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        set kper_open to kp_ring_entropy_lstat_checked_private(kper_path)
        if is_record(kper_open) is no or kper_open.ok is not yes or kp_ring_entropy_lstat_matches_private(kper_pre.stat, kper_open.stat) is no then
            if is_record(kper_open) is yes and kper_open.reason is "entropy_too_large" then
                give back {ok: no, value: nothing, reason: "entropy_too_large"}
            end
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_open_real to kp_ring_entropy_real(kper_path)
        if is_text(kper_open_real) is no or kper_open_real is not kper_pre_real then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_same to might fail path.same_file(kper_path, kper_pre_real)
        if kper_same is not yes then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd to kp_ring_entropy_fd_bind_private(kper_pre_real)
        if is_text(kper_fd) is no then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd_ok to kp_ring_entropy_fd_unchanged_private(kper_fd, kper_pre_real)
        if kper_fd_ok is not yes then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd_stat to kp_ring_entropy_lstat_checked_private(kper_fd)
        if is_record(kper_fd_stat) is no or kper_fd_stat.ok is not yes or kp_ring_entropy_lstat_matches_private(kper_pre.stat, kper_fd_stat.stat) is no then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd_real to kp_ring_entropy_real(kper_fd)
        if is_text(kper_fd_real) is no or kper_fd_real is not kper_pre_real then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd_same to might fail path.same_file(kper_fd, kper_pre_real)
        if kper_fd_same is not yes then
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_h2 to might fail files.open_lines(kper_fd)
        if is_record(kper_h2) is no then
            give back {ok: no, value: nothing, reason: "entropy_read_failed"}
        end
        if is_text(kper_h2.path) is no or kper_h2.path is not kper_fd then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_fd_ok2 to kp_ring_entropy_fd_unchanged_private(kper_fd, kper_pre_real)
        if kper_fd_ok2 is not yes then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_line to might fail files.next_line(kper_h2)
        if is_text(kper_line) is no then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_read_failed"}
        end
        if length(kper_line) > KPIPE_RING_ENTROPY_MAX_BYTES then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_too_large"}
        end
        set kper_post to kp_ring_entropy_lstat_checked_private(kper_fd)
        set kper_post_real to kp_ring_entropy_real(kper_fd)
        set kper_post_same to might fail path.same_file(kper_fd, kper_pre_real)
        set kper_fd_post_ok to kp_ring_entropy_fd_unchanged_private(kper_fd, kper_pre_real)
        if is_record(kper_post) is no or kper_post.ok is not yes or kp_ring_entropy_lstat_matches_private(kper_pre.stat, kper_post.stat) is no then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        if is_text(kper_post_real) is no or kper_post_real is not kper_pre_real then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        if kper_post_same is not yes then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        if kper_fd_post_ok is not yes then
            set kper_close2 to might fail files.close(kper_h2)
            give back {ok: no, value: nothing, reason: "entropy_source_changed"}
        end
        set kper_extra to might fail files.next_line(kper_h2)
        set kper_close2 to might fail files.close(kper_h2)
        if kper_extra is not nothing then
            give back {ok: no, value: nothing, reason: "weak_entropy"}
        end
        give back {ok: yes, value: kper_line, reason: "ok"}
    end

    private to kp_ring_entropy_read_checked(kper_path, kper_require_prefix)
        if kper_path is nothing then
            give back {ok: no, value: nothing, reason: "bad_entropy_path"}
        end
        if is_text(kper_path) is no then
            give back {ok: no, value: nothing, reason: "bad_entropy_path"}
        end
        if length(kper_path) is 0 then
            give back {ok: no, value: nothing, reason: "bad_entropy_path"}
        end
        set kper_pre_stat to kp_ring_entropy_stat_lstat(kper_path)
        if kper_require_prefix is yes then
            if kper_path is not KPIPE_RING_KEY_PREFIX then
                set kper_probe to might fail path.lstat(kper_path)
                if is_record(kper_probe) is yes then
                    if kper_probe.kind is "file" and kper_probe.is_symlink is no then
                        if kp_is_integer(kper_probe.size) is yes then
                            if kper_probe.size > KPIPE_RING_ENTROPY_MAX_BYTES then
                                give back {ok: no, value: nothing, reason: "entropy_too_large"}
                            end
                        end
                    end
                end
                give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
            end
        end
        if is_record(kper_pre_stat) is no then
            set kper_probe to might fail path.lstat(kper_path)
            if is_record(kper_probe) is yes then
                if kper_probe.kind is "file" and kper_probe.is_symlink is no then
                    if kp_is_integer(kper_probe.size) is yes then
                        if kper_probe.size > KPIPE_RING_ENTROPY_MAX_BYTES then
                            give back {ok: no, value: nothing, reason: "entropy_too_large"}
                        end
                    end
                end
            end
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        set kper_pre_real to kp_ring_entropy_real(kper_path)
        if is_text(kper_pre_real) is no then
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        if kper_require_prefix is yes then
            if kper_pre_real is not KPIPE_RING_KEY_PREFIX then
                give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
            end
        end
        set kper_raw_res to kp_ring_entropy_read_once_private(kper_path)
        if is_record(kper_raw_res) is no or kper_raw_res.ok is not yes then
            if is_record(kper_raw_res) is yes then
                give back {ok: no, value: nothing, reason: kper_raw_res.reason}
            end
            give back {ok: no, value: nothing, reason: "entropy_read_failed"}
        end
        set kper_raw to kper_raw_res.value
        if is_text(kper_raw) is no then
            give back {ok: no, value: nothing, reason: "entropy_read_failed"}
        end
        if length(kper_raw) > KPIPE_RING_ENTROPY_MAX_BYTES then
            give back {ok: no, value: nothing, reason: "entropy_too_large"}
        end
        set kper_clean to kp_ring_entropy_clean(kper_raw)
        if kper_clean is nothing then
            give back {ok: no, value: nothing, reason: "weak_entropy"}
        end
        give back {ok: yes, value: kper_clean, reason: "ok"}
    end

    to kp_ring_entropy_read_path(kper_path)
        give back kp_ring_entropy_read_checked(kper_path, no)
    end

    private to kp_ring_entropy_read()
        if KPIPE_RING_ENTROPY_PATH is nothing then
            give back {ok: no, value: nothing, reason: "bad_entropy_path"}
        end
        if kp_ring_entropy_source_trusted() is no then
            give back {ok: no, value: nothing, reason: "entropy_source_untrusted"}
        end
        give back kp_ring_entropy_read_checked(KPIPE_RING_ENTROPY_PATH, yes)
    end

    private to kp_ring_key_combine(kpkc_samples)
        if is_list(kpkc_samples) is no then
            give back {ok: no, key: nothing, reason: "weak_entropy"}
        end
        set kpkc_count to length(kpkc_samples)
        if kpkc_count < KPIPE_RING_ENTROPY_ROUNDS then
            give back {ok: no, key: nothing, reason: "weak_entropy"}
        end
        if kpkc_count > KPIPE_RING_MAX_KEY_SAMPLES then
            give back {ok: no, key: nothing, reason: "resource_limit"}
        end
        set kpkc_clean to []
        set kpkc_seen to []
        set kpkc_total to 0
        for each kpkc_sample in kpkc_samples
            if is_text(kpkc_sample) is no then
                give back {ok: no, key: nothing, reason: "weak_entropy"}
            end
            if length(kpkc_sample) > 64 then
                give back {ok: no, key: nothing, reason: "resource_limit"}
            end
            set kpkc_item to kp_ring_entropy_clean(kpkc_sample)
            if kpkc_item is nothing then
                give back {ok: no, key: nothing, reason: "weak_entropy"}
            end
            if kpkc_item is not kpkc_sample then
                give back {ok: no, key: nothing, reason: "weak_entropy"}
            end
            set kpkc_total to kpkc_total + length(kpkc_item)
            if kpkc_total > KPIPE_RING_MAX_KEY_BYTES then
                give back {ok: no, key: nothing, reason: "resource_limit"}
            end
            for each kpkc_prev in kpkc_seen
                if kpkc_prev is kpkc_item then
                    give back {ok: no, key: nothing, reason: "entropy_duplicate"}
                end
            end
            set kpkc_seen to push(kpkc_seen, kpkc_item)
            set kpkc_clean to push(kpkc_clean, kpkc_item)
        end
        set kpkc_key to hash.sha256("kpipe-ring-key-combine-v1|" + join(kpkc_clean, "|"))
        if kp_ring_hex64_nonzero(kpkc_key) is no then
            give back {ok: no, key: nothing, reason: "weak_entropy"}
        end
        give back {ok: yes, key: kpkc_key, reason: "ok"}
    end

    private to kp_ring_key_zero_state_private(kprkz_status)
        give back {
            status: kprkz_status,
            key: "0000000000000000000000000000000000000000000000000000000000000000",
            ipad: kp_zero_list(64),
            opad: kp_zero_list(64),
            epoch: 0,
            counter: 0,
            entries: [],
            closed_entries: [],
            entropy_bound: no
        }
    end

    private to kp_ring_key_bytes_copy_private(kpbc_items)
        set kpbc_out to []
        if is_list(kpbc_items) is no then
            give back kpbc_out
        end
        for each kpbc_item in kpbc_items
            set kpbc_out to push(kpbc_out, kpbc_item)
        end
        give back kpbc_out
    end

    private to kp_ring_key_entry_copy_private(kpce_entry)
        if is_record(kpce_entry) is no then
            give back nothing
        end
        give back {
            handle: kpce_entry.handle,
            key_epoch: kpce_entry.key_epoch,
            key_id: kpce_entry.key_id,
            ipad: kp_ring_key_bytes_copy_private(kpce_entry.ipad),
            opad: kp_ring_key_bytes_copy_private(kpce_entry.opad)
        }
    end

    private to kp_ring_key_entry_scrub_private(kpzs_entry)
        if is_record(kpzs_entry) is no then
            give back nothing
        end
        set kpzs_entry.handle to "0000000000000000000000000000000000000000000000000000000000000000"
        set kpzs_entry.ipad to kp_zero_list(64)
        set kpzs_entry.opad to kp_zero_list(64)
        give back nothing
    end

    private to kp_ring_key_entry_zero_private(kpze_entry)
        set kpze_epoch to 0
        set kpze_id to 0
        if is_record(kpze_entry) is yes then
            if kp_is_integer(kpze_entry.key_epoch) is yes then
                set kpze_epoch to kpze_entry.key_epoch
            end
            if kp_is_integer(kpze_entry.key_id) is yes then
                set kpze_id to kpze_entry.key_id
            end
        end
        give back {
            handle: "0000000000000000000000000000000000000000000000000000000000000000",
            key_epoch: kpze_epoch,
            key_id: kpze_id,
            ipad: kp_zero_list(64),
            opad: kp_zero_list(64)
        }
    end

    private to kp_ring_key_scrub_state_private(kpsc_state)
        if is_record(kpsc_state) is no then
            give back nothing
        end
        set kpsc_state.key to "0000000000000000000000000000000000000000000000000000000000000000"
        set kpsc_state.ipad to kp_zero_list(64)
        set kpsc_state.opad to kp_zero_list(64)
        set kpsc_state.entries to []
        set kpsc_state.closed_entries to []
        give back nothing
    end

    private to kp_ring_key_snapshot_scrub_private(kpss_snapshot)
        if is_record(kpss_snapshot) is no then
            give back nothing
        end
        set kpss_snapshot.key to "0000000000000000000000000000000000000000000000000000000000000000"
        set kpss_snapshot.ipad to kp_zero_list(64)
        set kpss_snapshot.opad to kp_zero_list(64)
        give back nothing
    end

    private to kp_ring_key_state_copy_private(kpks_state)
        if is_record(kpks_state) is no then
            give back nothing
        end
        set kpks_entries to []
        if is_list(kpks_state.entries) is yes then
            for each kpks_entry in kpks_state.entries
                set kpks_copy to kp_ring_key_entry_copy_private(kpks_entry)
                if is_record(kpks_copy) is yes then
                    set kpks_entries to push(kpks_entries, kpks_copy)
                end
            end
        end
        set kpks_closed to []
        if is_list(kpks_state.closed_entries) is yes then
            for each kpks_entry in kpks_state.closed_entries
                set kpks_copy to kp_ring_key_entry_copy_private(kpks_entry)
                if is_record(kpks_copy) is yes then
                    set kpks_closed to push(kpks_closed, kpks_copy)
                end
            end
        end
        give back {
            status: kpks_state.status,
            key: kpks_state.key,
            ipad: kp_ring_key_bytes_copy_private(kpks_state.ipad),
            opad: kp_ring_key_bytes_copy_private(kpks_state.opad),
            epoch: kpks_state.epoch,
            counter: kpks_state.counter,
            entries: kpks_entries,
            closed_entries: kpks_closed,
            entropy_bound: kpks_state.entropy_bound
        }
    end

    private to kp_ring_key_channel_replace_private(krep_old, krep_new)
        if is_record(krep_new) is no then
            send kp_ring_key_zero_state_private("unavailable") to KPIPE_RING_KEY_CHANNEL
            give back nothing
        end
        send krep_new to KPIPE_RING_KEY_CHANNEL
        give back nothing
    end

    private to kp_ring_key_channel_take_private()
        set kptk_old to receive from KPIPE_RING_KEY_CHANNEL
        set kptk_work to kptk_old
        if is_record(kptk_work) is no then
            set kptk_work to kp_ring_key_zero_state_private("unavailable")
        end
        give back {old: kptk_old, work: kptk_work}
    end

    private to kp_ring_key_state_fields_valid_private(kpkv_state)
        if is_record(kpkv_state) is no then
            give back no
        end
        if kpkv_state.status is not "ready" then
            give back no
        end
        if kp_ring_hex64_nonzero(kpkv_state.key) is no then
            give back no
        end
        if is_list(kpkv_state.ipad) is no or is_list(kpkv_state.opad) is no then
            give back no
        end
        if length(kpkv_state.ipad) is not 64 or length(kpkv_state.opad) is not 64 then
            give back no
        end
        if kp_bytes_valid(kpkv_state.ipad) is no then
            give back no
        end
        if kp_bytes_valid(kpkv_state.opad) is no then
            give back no
        end
        if kp_is_integer(kpkv_state.epoch) is no or kpkv_state.epoch < 1 or kpkv_state.epoch > KPIPE_MAX_SAFE_INT then
            give back no
        end
        if kp_is_integer(kpkv_state.counter) is no or kpkv_state.counter < 0 or kpkv_state.counter > KPIPE_MAX_SAFE_INT then
            give back no
        end
        if is_list(kpkv_state.entries) is no or is_list(kpkv_state.closed_entries) is no then
            give back no
        end
        give back yes
    end

    private to kp_ring_entropy_bind_private()
        if KPIPE_RING_ENTROPY_PATH is nothing then
            give back {ok: no, samples: []}
        end
        if is_text(KPIPE_RING_ENTROPY_PATH) is no then
            give back {ok: no, samples: []}
        end
        if KPIPE_RING_ENTROPY_PATH is not KPIPE_RING_KEY_PREFIX then
            give back {ok: no, samples: []}
        end
        if kp_ring_entropy_source_trusted() is no then
            give back {ok: no, samples: []}
        end
        set kpeb_samples to []
        set kpeb_i to 0
        while kpeb_i < KPIPE_RING_ENTROPY_ROUNDS
            set kpeb_read to kp_ring_entropy_read_checked(KPIPE_RING_ENTROPY_PATH, yes)
            if is_record(kpeb_read) is no then
                give back {ok: no, samples: []}
            end
            if kpeb_read.ok is not yes or is_text(kpeb_read.value) is no then
                give back {ok: no, samples: []}
            end
            set kpeb_samples to push(kpeb_samples, kpeb_read.value)
            set kpeb_i to kpeb_i + 1
        end
        give back {ok: yes, samples: kpeb_samples}
    end

    private to kp_ring_key_boot_with_epoch_private(kprkbe_epoch)
        if KPIPE_RING_ENTROPY_PATH is nothing then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if KPIPE_RING_ENTROPY_PATH is not KPIPE_RING_KEY_PREFIX then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if is_record(KPIPE_RING_ENTROPY_BOUND) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if KPIPE_RING_ENTROPY_BOUND.ok is not yes then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if is_list(KPIPE_RING_ENTROPY_BOUND.samples) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        set kprkbe_combined to kp_ring_key_combine(KPIPE_RING_ENTROPY_BOUND.samples)
        if is_record(kprkbe_combined) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if kprkbe_combined.ok is not yes then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if kp_ring_hex64_nonzero(kprkbe_combined.key) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        set kprkbe_key to kprkbe_combined.key
        set kprkbe_generation to 1
        if kp_is_integer(kprkbe_epoch) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if kprkbe_epoch < 1 then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if kprkbe_epoch > 1 then
            set kprkbe_key to hash.sha256("kpipe-ring-reinit-key-v1|" + kprkbe_key + "|e:" + to_text(kprkbe_epoch))
            if kp_ring_hex64_nonzero(kprkbe_key) is no then
                give back kp_ring_key_zero_state_private("unavailable")
            end
            set kprkbe_generation to kprkbe_epoch
        end
        set kprkbe_ipad to kp_ring_key_pad(kprkbe_key, 54)
        set kprkbe_opad to kp_ring_key_pad(kprkbe_key, 92)
        if is_list(kprkbe_ipad) is no or is_list(kprkbe_opad) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if length(kprkbe_ipad) is not 64 or length(kprkbe_opad) is not 64 then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        if kp_bytes_valid(kprkbe_ipad) is no or kp_bytes_valid(kprkbe_opad) is no then
            give back kp_ring_key_zero_state_private("unavailable")
        end
        give back {
            status: "ready",
            key: kprkbe_key,
            ipad: kprkbe_ipad,
            opad: kprkbe_opad,
            epoch: kprkbe_generation,
            counter: 0,
            entries: [],
            closed_entries: [],
            entropy_bound: yes
        }
    end

    private to kp_ring_key_boot_private()
        give back kp_ring_key_boot_with_epoch_private(1)
    end

    private to kp_ring_key_store_initial_private(kprki_state)
        set kprki_copy to kp_ring_key_state_copy_private(kprki_state)
        if is_record(kprki_copy) is no then
            give back no
        end
        send kprki_copy to KPIPE_RING_KEY_CHANNEL
        if is_record(kprki_state) is yes then
            set kprki_scrub to kp_ring_key_zero_material_private(kprki_state)
        end
        set kprki_copy to nothing
        give back yes
    end

    private to kp_ring_key_state_private()
        set kprks_taken to kp_ring_key_channel_take_private()
        set kprks_old to kprks_taken.old
        set kprks_work to kprks_taken.work
        set kprks_copy to kp_ring_key_state_copy_private(kprks_work)
        kp_ring_key_channel_replace_private(kprks_old, kprks_work)
        if is_record(kprks_copy) is no then
            give back nothing
        end
        give back kprks_copy
    end

    private to kp_ring_key_ready_snapshot_private()
        set kprks_taken to kp_ring_key_channel_take_private()
        set kprks_old to kprks_taken.old
        set kprks_work to kprks_taken.work
        if kp_ring_key_state_fields_valid_private(kprks_work) is no then
            kp_ring_key_channel_replace_private(kprks_old, kprks_work)
            give back nothing
        end
        set kprks_snapshot to {
            status: "ready",
            key: kprks_work.key,
            ipad: kp_ring_key_bytes_copy_private(kprks_work.ipad),
            opad: kp_ring_key_bytes_copy_private(kprks_work.opad),
            epoch: kprks_work.epoch,
            counter: kprks_work.counter
        }
        kp_ring_key_channel_replace_private(kprks_old, kprks_work)
        give back kprks_snapshot
    end

    private to kp_ring_key_ready_private()
        set kprkr_snapshot to kp_ring_key_ready_snapshot_private()
        if is_record(kprkr_snapshot) is no then
            give back no
        end
        kp_ring_key_snapshot_scrub_private(kprkr_snapshot)
        give back yes
    end

    private to kp_resource_can_acquire_private(kpra_kind, kpra_count, kpra_delta_bytes)
        set kpca_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kpca_state) is no then
            send kpca_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        set kpca_ok to yes
        set kpca_next_bytes to kpca_state.queued_bytes + kpra_delta_bytes
        if kpca_next_bytes > KPIPE_GLOBAL_MAX_QUEUED_BYTES then
            set kpca_ok to no
        end
        if kpra_kind is "rings" then
            if kpca_state.rings + kpra_count > KPIPE_GLOBAL_MAX_RINGS then
                set kpca_ok to no
            end
        else if kpra_kind is "pipes" then
            if kpca_state.pipes + kpra_count > KPIPE_GLOBAL_MAX_PIPES then
                set kpca_ok to no
            end
        else if kpra_kind is "waiters" then
            if kpca_state.waiters + kpra_count > KPIPE_GLOBAL_MAX_WAITERS then
                set kpca_ok to no
            end
        else if kpra_kind is "completions" then
            if kpca_state.completions + kpra_count > KPIPE_GLOBAL_MAX_COMPLETIONS then
                set kpca_ok to no
            end
        else
            set kpca_ok to no
        end
        send kpca_state to KPIPE_RESOURCE_CHANNEL
        give back kpca_ok
    end

    private to kp_ring_key_zero_material_private(kprkz_old)
        if is_record(kprkz_old) is no then
            give back nothing
        end
        set kprkz_scrubbed_entries to []
        if is_list(kprkz_old.entries) is yes then
            for each kprkz_entry in kprkz_old.entries
                if is_record(kprkz_entry) is yes then
                    kp_ring_key_entry_scrub_private(kprkz_entry)
                    set kprkz_scrubbed_entries to push(kprkz_scrubbed_entries, kprkz_entry)
                end
            end
        end
        set kprkz_scrubbed_closed to []
        if is_list(kprkz_old.closed_entries) is yes then
            for each kprkz_entry in kprkz_old.closed_entries
                if is_record(kprkz_entry) is yes then
                    kp_ring_key_entry_scrub_private(kprkz_entry)
                    set kprkz_scrubbed_closed to push(kprkz_scrubbed_closed, kprkz_entry)
                end
            end
        end
        set kprkz_old.status to "wiped"
        set kprkz_old.key to "0000000000000000000000000000000000000000000000000000000000000000"
        set kprkz_old.ipad to kp_zero_list(64)
        set kprkz_old.opad to kp_zero_list(64)
        set kprkz_old.counter to 0
        set kprkz_old.entries to []
        set kprkz_old.closed_entries to []
        give back kprkz_old
    end

    private to kp_ring_key_release_private(kprkr_key)
        if is_record(kprkr_key) is no then
            give back no
        end
        if kp_is_integer(kprkr_key.key_epoch) is no or kprkr_key.key_epoch < 1 then
            give back no
        end
        if kp_is_integer(kprkr_key.key_id) is no or kprkr_key.key_id < 1 then
            give back no
        end
        if kp_ring_hex64_nonzero(kprkr_key.key_handle) is no then
            give back no
        end
        set kprkr_taken to kp_ring_key_channel_take_private()
        set kprkr_old to kprkr_taken.old
        set kprkr_state to kprkr_taken.work
        set kprkr_kept to []
        set kprkr_removed to no
        if is_list(kprkr_state.entries) is yes then
            for each kprkr_entry in kprkr_state.entries
                set kprkr_match to no
                if is_record(kprkr_entry) is yes then
                    if kprkr_entry.key_epoch is kprkr_key.key_epoch and kprkr_entry.key_id is kprkr_key.key_id then
                        if kprkr_entry.handle is kprkr_key.key_handle then
                            set kprkr_match to yes
                        end
                    end
                end
                if kprkr_match is yes and kprkr_removed is no then
                    set kprkr_removed to yes
                    kp_ring_key_entry_scrub_private(kprkr_entry)
                else
                    set kprkr_kept to push(kprkr_kept, kprkr_entry)
                end
            end
        end
        set kprkr_state.entries to kprkr_kept
        set kprkr_closed_kept to []
        if is_list(kprkr_state.closed_entries) is yes then
            for each kprkr_centry in kprkr_state.closed_entries
                set kprkr_cmatch to no
                if is_record(kprkr_centry) is yes then
                    if kprkr_centry.key_epoch is kprkr_key.key_epoch and kprkr_centry.key_id is kprkr_key.key_id then
                        if kprkr_centry.handle is kprkr_key.key_handle then
                            set kprkr_cmatch to yes
                        end
                    end
                end
                if kprkr_cmatch is yes and kprkr_removed is no then
                    set kprkr_removed to yes
                    kp_ring_key_entry_scrub_private(kprkr_centry)
                else
                    set kprkr_closed_kept to push(kprkr_closed_kept, kprkr_centry)
                end
            end
        end
        set kprkr_state.closed_entries to kprkr_closed_kept
        kp_ring_key_channel_replace_private(kprkr_old, kprkr_state)
        if kprkr_removed is yes then
            give back yes
        end
        give back no
    end

    private to kp_ring_key_archive_private(kprka_key)
        if is_record(kprka_key) is no then
            give back no
        end
        if kp_is_integer(kprka_key.key_epoch) is no or kprka_key.key_epoch < 1 then
            give back no
        end
        if kp_is_integer(kprka_key.key_id) is no or kprka_key.key_id < 1 then
            give back no
        end
        set kprka_taken to kp_ring_key_channel_take_private()
        set kprka_old to kprka_taken.old
        set kprka_state to kprka_taken.work
        set kprka_kept to []
        set kprka_found to nothing
        if is_list(kprka_state.entries) is yes then
            for each kprka_entry in kprka_state.entries
                set kprka_match to no
                if is_record(kprka_entry) is yes then
                    if kprka_entry.key_epoch is kprka_key.key_epoch and kprka_entry.key_id is kprka_key.key_id then
                        if kprka_entry.handle is kprka_key.key_handle then
                            set kprka_match to yes
                        end
                    end
                end
                if kprka_match is yes and kprka_found is nothing then
                    set kprka_found to kprka_entry
                else
                    set kprka_kept to push(kprka_kept, kprka_entry)
                end
            end
        end
        if kprka_found is nothing then
            kp_ring_key_channel_replace_private(kprka_old, kprka_state)
            give back no
        end
        set kprka_moved to kp_ring_key_entry_copy_private(kprka_found)
        if is_record(kprka_moved) is no then
            kp_ring_key_channel_replace_private(kprka_old, kprka_state)
            give back no
        end
        kp_ring_key_entry_scrub_private(kprka_found)
        set kprka_state.entries to kprka_kept
        set kprka_closed to []
        if is_list(kprka_state.closed_entries) is yes then
            set kprka_closed to kp_copy_list(kprka_state.closed_entries)
        end
        if length(kprka_closed) >= KPIPE_RING_MAX_KEY_ENTRIES then
            set kprka_closed to kp_list_slice_from(kprka_closed, 1)
        end
        set kprka_closed to push(kprka_closed, kprka_moved)
        set kprka_state.closed_entries to kprka_closed
        kp_ring_key_channel_replace_private(kprka_old, kprka_state)
        give back yes
    end

    to kp_ring_key_stats()
        set kprks_taken to kp_ring_key_channel_take_private()
        set kprks_old to kprks_taken.old
        set kprks_state to kprks_taken.work
        if is_record(kprks_state) is no then
            kp_ring_key_channel_replace_private(kprks_old, kp_ring_key_zero_state_private("unavailable"))
            give back {entries: 0, max_entries: KPIPE_RING_MAX_KEY_ENTRIES, epoch: 0, counter: 0, key: nothing, secret: nothing, status: "unavailable"}
        end
        set kprks_entries to 0
        if is_list(kprks_state.entries) is yes then
            set kprks_entries to length(kprks_state.entries)
        end
        set kprks_epoch to 0
        if kp_is_integer(kprks_state.epoch) is yes then
            set kprks_epoch to kprks_state.epoch
        end
        set kprks_counter to 0
        if kp_is_integer(kprks_state.counter) is yes then
            set kprks_counter to kprks_state.counter
        end
        set kprks_status to "unavailable"
        if is_text(kprks_state.status) is yes then
            set kprks_status to kprks_state.status
        end
        set kprks_key to nothing
        set kprks_secret to nothing
        if kprks_status is "ready" and kp_ring_hex64_nonzero(kprks_state.key) is yes then
            set kprks_key to kprks_state.key
            set kprks_secret to "present"
        end
        kp_ring_key_channel_replace_private(kprks_old, kprks_state)
        give back {
            entries: kprks_entries,
            max_entries: KPIPE_RING_MAX_KEY_ENTRIES,
            epoch: kprks_epoch,
            counter: kprks_counter,
            key: kprks_key,
            secret: kprks_secret,
            status: kprks_status
        }
    end

    private to kp_ring_key_acquire_private()
        set krak_taken to kp_ring_key_channel_take_private()
        set krak_old to krak_taken.old
        set krak_state to krak_taken.work
        if is_record(krak_state) is no then
            kp_ring_key_channel_replace_private(krak_old, kp_ring_key_zero_state_private("unavailable"))
            give back nothing
        end
        if kp_ring_key_state_fields_valid_private(krak_state) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_entries to krak_state.entries
        if length(krak_entries) >= KPIPE_RING_MAX_KEY_ENTRIES then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_next to kp_counter_inc_bounded(krak_state.counter)
        if krak_next is nothing then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_secret_text to "kpipe-ring-object-secret-v2|e:" + to_text(krak_state.epoch) + "|n:" + to_text(krak_next)
        set krak_secret_bytes to might fail bytes_from_text(krak_secret_text)
        if krak_secret_bytes is nothing or is_list(krak_secret_bytes) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_secret to kp_ring_hmac_pads_private(krak_state.ipad, krak_state.opad, krak_secret_bytes)
        if kp_ring_hex64_nonzero(krak_secret) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_handle_text to "kpipe-ring-object-handle-v2|e:" + to_text(krak_state.epoch) + "|n:" + to_text(krak_next)
        set krak_handle_bytes to might fail bytes_from_text(krak_handle_text)
        if krak_handle_bytes is nothing or is_list(krak_handle_bytes) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_key to kp_ring_hmac_pads_private(krak_state.ipad, krak_state.opad, krak_handle_bytes)
        if kp_ring_hex64_nonzero(krak_key) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_ipad to kp_ring_key_pad(krak_secret, 54)
        set krak_opad to kp_ring_key_pad(krak_secret, 92)
        if is_list(krak_ipad) is no or is_list(krak_opad) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        if length(krak_ipad) is not 64 or length(krak_opad) is not 64 then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        if kp_bytes_valid(krak_ipad) is no or kp_bytes_valid(krak_opad) is no then
            kp_ring_key_channel_replace_private(krak_old, krak_state)
            give back nothing
        end
        set krak_entry to {
            handle: krak_key,
            key_epoch: krak_state.epoch,
            key_id: krak_next,
            ipad: krak_ipad,
            opad: krak_opad
        }
        set krak_state.entries to push(krak_entries, krak_entry)
        set krak_state.counter to krak_next
        set krak_epoch to krak_state.epoch
        kp_ring_key_channel_replace_private(krak_old, krak_state)
        give back {
            key_handle: krak_key,
            key_epoch: krak_epoch,
            key_id: krak_next
        }
    end

    private to kp_ring_key_entry_valid_private(kpev_entry)
        if is_record(kpev_entry) is no then
            give back no
        end
        if is_list(kpev_entry.ipad) is no or is_list(kpev_entry.opad) is no then
            give back no
        end
        if length(kpev_entry.ipad) is not 64 or length(kpev_entry.opad) is not 64 then
            give back no
        end
        if kp_bytes_valid(kpev_entry.ipad) is no or kp_bytes_valid(kpev_entry.opad) is no then
            give back no
        end
        set kpev_ci to might fail hex.encode(kpev_entry.ipad)
        if kpev_ci is nothing then
            give back no
        end
        set kpev_co to might fail hex.encode(kpev_entry.opad)
        if kpev_co is nothing then
            give back no
        end
        give back yes
    end

    private to kp_ring_key_find_entry_private(kpfe_entries, kpfe_ring)
        if is_list(kpfe_entries) is no then
            give back nothing
        end
        set kpfe_i to length(kpfe_entries) - 1
        while kpfe_i >= 0
            set kpfe_entry to kpfe_entries[kpfe_i]
            if is_record(kpfe_entry) is yes then
                if kpfe_entry.key_epoch is kpfe_ring.key_epoch and kpfe_entry.key_id is kpfe_ring.key_id then
                    if is_text(kpfe_entry.handle) is yes and kpfe_entry.handle is kpfe_ring.key_handle then
                        if kp_ring_key_entry_valid_private(kpfe_entry) is yes then
                            give back kpfe_entry
                        end
                    end
                end
            end
            set kpfe_i to kpfe_i - 1
        end
        give back nothing
    end

    private to kp_ring_key_entry_private(kpre_ring)
        if is_record(kpre_ring) is no then
            give back nothing
        end
        if kp_ring_hex64_nonzero(kpre_ring.key_handle) is no then
            give back nothing
        end
        if kp_is_integer(kpre_ring.key_epoch) is no or kpre_ring.key_epoch < 1 then
            give back nothing
        end
        if kp_is_integer(kpre_ring.key_id) is no or kpre_ring.key_id < 1 then
            give back nothing
        end
        set kpre_taken to kp_ring_key_channel_take_private()
        set kpre_old to kpre_taken.old
        set kpre_state to kpre_taken.work
        if kp_ring_key_state_fields_valid_private(kpre_state) is no then
            kp_ring_key_channel_replace_private(kpre_old, kpre_state)
            give back nothing
        end
        if kp_is_integer(kpre_state.epoch) is no or kpre_state.epoch is not kpre_ring.key_epoch then
            kp_ring_key_channel_replace_private(kpre_old, kpre_state)
            give back nothing
        end
        set kpre_found to kp_ring_key_find_entry_private(kpre_state.entries, kpre_ring)
        if kpre_found is nothing then
            set kpre_found to kp_ring_key_find_entry_private(kpre_state.closed_entries, kpre_ring)
        end
        if kpre_found is nothing then
            kp_ring_key_channel_replace_private(kpre_old, kpre_state)
            give back nothing
        end
        set kpre_copy to kp_ring_key_entry_copy_private(kpre_found)
        kp_ring_key_channel_replace_private(kpre_old, kpre_state)
        if kp_ring_key_entry_valid_private(kpre_copy) is no then
            if is_record(kpre_copy) is yes then
                kp_ring_key_entry_scrub_private(kpre_copy)
            end
            give back nothing
        end
        give back kpre_copy
    end

    private to kp_resource_default_private()
        give back {
            rings: 0,
            pipes: 0,
            waiters: 0,
            completions: 0,
            queued_bytes: 0,
            live_rings: [],
            live_pipes: [],
            live_waiters: [],
            live_completions: [],
            reservations: [],
            next_token: 1
        }
    end

    private to kp_resource_store_initial_private(kprsi_state)
        send kprsi_state to KPIPE_RESOURCE_CHANNEL
        give back yes
    end

    to kp_global_resource_usage()
        set kpru_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kpru_state) is no then
            set kpru_state to kp_resource_default_private()
        end
        send kpru_state to KPIPE_RESOURCE_CHANNEL
        give back {
            rings: kpru_state.rings,
            pipes: kpru_state.pipes,
            waiters: kpru_state.waiters,
            completions: kpru_state.completions,
            queued_bytes: kpru_state.queued_bytes,
            max_rings: KPIPE_GLOBAL_MAX_RINGS,
            max_pipes: KPIPE_GLOBAL_MAX_PIPES,
            max_waiters: KPIPE_GLOBAL_MAX_WAITERS,
            max_completions: KPIPE_GLOBAL_MAX_COMPLETIONS,
            max_queued_bytes: KPIPE_GLOBAL_MAX_QUEUED_BYTES
        }
    end

    private to kp_resource_acquire_private(kpra_kind, kpra_count, kpra_bytes)
        set kpra_token to kp_resource_allocate_private(kpra_kind, kpra_count, kpra_bytes, nothing)
        if kpra_token is nothing then
            give back no
        end
        give back yes
    end

    to kp_resource_allocate(kpra_kind, kpra_count, kpra_bytes)
        give back kp_resource_allocate_private(kpra_kind, kpra_count, kpra_bytes, nothing)
    end

    private to kp_resource_token_live_private(kprt_kind, kprt_token)
        if is_text(kprt_token) is no then
            give back no
        end
        if length(kprt_token) is 0 then
            give back no
        end
        set kprt_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kprt_state) is no then
            send kprt_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        set kprt_ok to no
        if kprt_kind is "waiters" then
            if is_list(kprt_state.live_waiters) is yes then
                if kp_list_has_value(kprt_state.live_waiters, kprt_token) is yes then
                    set kprt_ok to yes
                end
            end
        else if kprt_kind is "completions" then
            if is_list(kprt_state.live_completions) is yes then
                if kp_list_has_value(kprt_state.live_completions, kprt_token) is yes then
                    set kprt_ok to yes
                end
            end
        else if kprt_kind is "rings" then
            if is_list(kprt_state.live_rings) is yes then
                if kp_list_has_value(kprt_state.live_rings, kprt_token) is yes then
                    set kprt_ok to yes
                end
            end
        else if kprt_kind is "pipes" then
            if is_list(kprt_state.live_pipes) is yes then
                if kp_list_has_value(kprt_state.live_pipes, kprt_token) is yes then
                    set kprt_ok to yes
                end
            end
        end
        send kprt_state to KPIPE_RESOURCE_CHANNEL
        give back kprt_ok
    end

    private to kp_text_less_private(kptl_a, kptl_b)
        if is_text(kptl_a) is no or is_text(kptl_b) is no then
            give back no
        end
        set kptl_ab to bytes_from_text(kptl_a)
        set kptl_bb to bytes_from_text(kptl_b)
        set kptl_alen to length(kptl_ab)
        set kptl_blen to length(kptl_bb)
        set kptl_min to kptl_alen
        if kptl_blen < kptl_min then
            set kptl_min to kptl_blen
        end
        set kptl_i to 0
        while kptl_i < kptl_min
            if kptl_ab[kptl_i] is not kptl_bb[kptl_i] then
                give back kptl_ab[kptl_i] < kptl_bb[kptl_i]
            end
            set kptl_i to kptl_i + 1
        end
        give back kptl_alen < kptl_blen
    end

    private to kp_sorted_text_has_private(kpst_items, kpst_target)
        if is_list(kpst_items) is no then
            give back no
        end
        if is_text(kpst_target) is no then
            give back no
        end
        set kpst_lo to 0
        set kpst_hi to length(kpst_items) - 1
        while kpst_lo <= kpst_hi
            set kpst_mid to floor((kpst_lo + kpst_hi) / 2)
            set kpst_item to kpst_items[kpst_mid]
            if kpst_item is kpst_target then
                give back yes
            end
            if kp_text_less_private(kpst_target, kpst_item) is yes then
                set kpst_hi to kpst_mid - 1
            else
                set kpst_lo to kpst_mid + 1
            end
        end
        give back no
    end

    private to kp_sorted_text_has_dup_private(kpsd_items)
        if is_list(kpsd_items) is no then
            give back no
        end
        set kpsd_sorted to sort(kpsd_items)
        set kpsd_i to 1
        while kpsd_i < length(kpsd_sorted)
            if kpsd_sorted[kpsd_i] is kpsd_sorted[kpsd_i - 1] then
                give back yes
            end
            set kpsd_i to kpsd_i + 1
        end
        give back no
    end

    private to kp_token_less_private(kptl_a, kptl_b)
        if is_text(kptl_a) is no or is_text(kptl_b) is no then
            give back no
        end
        set kptl_alen to length(kptl_a)
        set kptl_blen to length(kptl_b)
        if kptl_alen is not kptl_blen then
            give back kptl_alen < kptl_blen
        end
        give back kp_text_less_private(kptl_a, kptl_b)
    end

    private to kp_token_list_sublive_private(kptls_wanted, kptls_live)
        if is_list(kptls_wanted) is no or is_list(kptls_live) is no then
            give back no
        end
        if length(kptls_wanted) is 0 then
            give back yes
        end
        if length(kptls_wanted) > length(kptls_live) then
            give back no
        end
        set kptls_live_i to 0
        set kptls_want_i to 0
        set kptls_live_len to length(kptls_live)
        while kptls_want_i < length(kptls_wanted)
            set kptls_tok to kptls_wanted[kptls_want_i]
            if is_text(kptls_tok) is no then
                give back no
            end
            if length(kptls_tok) is 0 then
                give back no
            end
            set kptls_found to no
            while kptls_live_i < kptls_live_len and kptls_found is no
                set kptls_lv to kptls_live[kptls_live_i]
                if kptls_lv is kptls_tok then
                    set kptls_found to yes
                    set kptls_live_i to kptls_live_i + 1
                else if kp_token_less_private(kptls_lv, kptls_tok) is yes then
                    set kptls_live_i to kptls_live_i + 1
                else
                    give back no
                end
            end
            if kptls_found is no then
                give back no
            end
            set kptls_want_i to kptls_want_i + 1
        end
        give back yes
    end

    private to kp_pipe_tokens_batch_live_private(kpbt_waiter_tokens, kpbt_completion_tokens)
        set kpbt_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kpbt_state) is no then
            send kpbt_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        set kpbt_ok to yes
        if is_list(kpbt_state.live_waiters) is no or is_list(kpbt_state.live_completions) is no then
            set kpbt_ok to no
        end
        if kpbt_ok is yes then
            if kp_token_list_sublive_private(kpbt_waiter_tokens, kpbt_state.live_waiters) is no then
                set kpbt_ok to no
            end
        end
        if kpbt_ok is yes then
            if kp_token_list_sublive_private(kpbt_completion_tokens, kpbt_state.live_completions) is no then
                set kpbt_ok to no
            end
        end
        send kpbt_state to KPIPE_RESOURCE_CHANNEL
        give back kpbt_ok
    end

    private to kp_pipe_key_release_private(kpkr_pipe)
        if is_record(kpkr_pipe) is no then
            give back no
        end
        if is_record(kpkr_pipe.buffer) is no then
            give back no
        end
        give back kp_ring_key_archive_private({
            key_handle: kpkr_pipe.buffer.key_handle,
            key_epoch: kpkr_pipe.buffer.key_epoch,
            key_id: kpkr_pipe.buffer.key_id
        })
    end

    to kp_resource_release(kprr_kind, kprr_token, kprr_bytes)
        give back kp_resource_release_private(kprr_kind, kprr_token, kprr_bytes)
    end

    private to kp_resource_state_valid_private(kprsv_state)
        if is_record(kprsv_state) is no then
            give back no
        end
        if is_list(kprsv_state.live_rings) is no or is_list(kprsv_state.live_pipes) is no or is_list(kprsv_state.live_waiters) is no or is_list(kprsv_state.live_completions) is no or is_list(kprsv_state.reservations) is no then
            give back no
        end
        if kp_is_integer(kprsv_state.rings) is no or kprsv_state.rings < 0 then
            give back no
        end
        if kp_is_integer(kprsv_state.pipes) is no or kprsv_state.pipes < 0 then
            give back no
        end
        if kp_is_integer(kprsv_state.waiters) is no or kprsv_state.waiters < 0 then
            give back no
        end
        if kp_is_integer(kprsv_state.completions) is no or kprsv_state.completions < 0 then
            give back no
        end
        if kp_is_integer(kprsv_state.queued_bytes) is no or kprsv_state.queued_bytes < 0 then
            give back no
        end
        if kprsv_state.rings > KPIPE_GLOBAL_MAX_RINGS or kprsv_state.pipes > KPIPE_GLOBAL_MAX_PIPES or kprsv_state.waiters > KPIPE_GLOBAL_MAX_WAITERS or kprsv_state.completions > KPIPE_GLOBAL_MAX_COMPLETIONS or kprsv_state.queued_bytes > KPIPE_GLOBAL_MAX_QUEUED_BYTES then
            give back no
        end
        set kprsv_seen_live to []
        for each kprsv_list in [kprsv_state.live_rings, kprsv_state.live_pipes, kprsv_state.live_waiters, kprsv_state.live_completions]
            for each kprsv_tok in kprsv_list
                if is_text(kprsv_tok) is no or length(kprsv_tok) is 0 or length(kprsv_tok) > 256 then
                    give back no
                end
                if kp_list_has_value(kprsv_seen_live, kprsv_tok) is yes then
                    give back no
                end
                set kprsv_seen_live to push(kprsv_seen_live, kprsv_tok)
            end
        end
        set kprsv_seen_res to []
        for each kprsv_res in kprsv_state.reservations
            if is_record(kprsv_res) is no then
                give back no
            end
            if kprsv_res.kind is not "rings" and kprsv_res.kind is not "pipes" and kprsv_res.kind is not "waiters" and kprsv_res.kind is not "completions" then
                give back no
            end
            if is_text(kprsv_res.token) is no or length(kprsv_res.token) is 0 or length(kprsv_res.token) > 256 then
                give back no
            end
            if kp_is_integer(kprsv_res.count) is no or kprsv_res.count < 1 then
                give back no
            end
            if kp_is_integer(kprsv_res.bytes) is no or kprsv_res.bytes < 0 then
                give back no
            end
            if kp_list_has_value(kprsv_seen_res, kprsv_res.token) is yes then
                give back no
            end
            set kprsv_seen_res to push(kprsv_seen_res, kprsv_res.token)
            if kprsv_res.kind is "rings" then
                if kp_list_has_value(kprsv_state.live_rings, kprsv_res.token) is no then
                    give back no
                end
            else if kprsv_res.kind is "pipes" then
                if kp_list_has_value(kprsv_state.live_pipes, kprsv_res.token) is no then
                    give back no
                end
            else if kprsv_res.kind is "waiters" then
                if kp_list_has_value(kprsv_state.live_waiters, kprsv_res.token) is no then
                    give back no
                end
            else if kprsv_res.kind is "completions" then
                if kp_list_has_value(kprsv_state.live_completions, kprsv_res.token) is no then
                    give back no
                end
            end
        end
        give back yes
    end

    private to kp_resource_token_active_private(kprta_state, kprta_token)
        if is_record(kprta_state) is no or is_text(kprta_token) is no then
            give back yes
        end
        if length(kprta_token) is 0 or length(kprta_token) > 256 then
            give back yes
        end
        if kp_resource_state_valid_private(kprta_state) is no then
            give back yes
        end
        if kp_list_has_value(kprta_state.live_rings, kprta_token) is yes or kp_list_has_value(kprta_state.live_pipes, kprta_token) is yes or kp_list_has_value(kprta_state.live_waiters, kprta_token) is yes or kp_list_has_value(kprta_state.live_completions, kprta_token) is yes then
            give back yes
        end
        for each kprta_res in kprta_state.reservations
            if kprta_res.token is kprta_token then
                give back yes
            end
        end
        give back no
    end

    private to kp_resource_allocate_private(kpra_kind, kpra_count, kpra_bytes, kpra_token)
        set kpra_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kpra_state) is no then
            set kpra_state to kp_resource_default_private()
        end
        if is_list(kpra_state.reservations) is no then
            set kpra_state.reservations to []
        end
        if kp_resource_state_valid_private(kpra_state) is no then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kp_is_integer(kpra_count) is no then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kpra_count < 1 or kpra_count > KPIPE_MAX_SAFE_INT then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kp_is_integer(kpra_bytes) is no then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kpra_bytes < 0 or kpra_bytes > KPIPE_MAX_SAFE_INT then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kpra_state.queued_bytes + kpra_bytes > KPIPE_GLOBAL_MAX_QUEUED_BYTES then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        set kpra_cap to KPIPE_GLOBAL_MAX_WAITERS
        if kpra_kind is "rings" then
            set kpra_cap to KPIPE_GLOBAL_MAX_RINGS
            if kpra_state.rings + kpra_count > kpra_cap then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
        else if kpra_kind is "pipes" then
            set kpra_cap to KPIPE_GLOBAL_MAX_PIPES
            if kpra_state.pipes + kpra_count > kpra_cap then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
        else if kpra_kind is "waiters" then
            set kpra_cap to KPIPE_GLOBAL_MAX_WAITERS
            if kpra_state.waiters + kpra_count > kpra_cap then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
        else if kpra_kind is "completions" then
            set kpra_cap to KPIPE_GLOBAL_MAX_COMPLETIONS
            if kpra_state.completions + kpra_count > kpra_cap then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
        else
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        if kpra_state.rings < 0 or kpra_state.pipes < 0 or kpra_state.waiters < 0 or kpra_state.completions < 0 or kpra_state.queued_bytes < 0 then
            send kpra_state to KPIPE_RESOURCE_CHANNEL
            give back nothing
        end
        set kpra_has_token to no
        if kpra_token is not nothing then
            if is_text(kpra_token) is no then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
            if length(kpra_token) is 0 or length(kpra_token) > 256 then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
            set kpra_has_token to yes
        end
        if kpra_has_token is yes then
            if kp_resource_token_active_private(kpra_state, kpra_token) is yes then
                send kpra_state to KPIPE_RESOURCE_CHANNEL
                give back nothing
            end
        else
            set kpra_next to 1
            if kp_is_integer(kpra_state.next_token) is yes then
                if kpra_state.next_token >= 1 and kpra_state.next_token < KPIPE_MAX_SAFE_INT then
                    set kpra_next to kpra_state.next_token
                end
            end
            set kpra_candidate to "res:" + kpra_kind + ":" + to_text(kpra_next)
            while kp_resource_token_active_private(kpra_state, kpra_candidate) is yes
                if kpra_next >= KPIPE_MAX_SAFE_INT then
                    send kpra_state to KPIPE_RESOURCE_CHANNEL
                    give back nothing
                end
                set kpra_next to kpra_next + 1
                set kpra_candidate to "res:" + kpra_kind + ":" + to_text(kpra_next)
            end
            set kpra_token to kpra_candidate
            set kpra_state.next_token to kp_counter_inc_bounded(kpra_next)
            if kpra_state.next_token is nothing then
                set kpra_state.next_token to kpra_next
            end
        end
        if kpra_kind is "rings" then
            set kpra_state.rings to kpra_state.rings + kpra_count
            set kpra_state.live_rings to push(kpra_state.live_rings, kpra_token)
        else if kpra_kind is "pipes" then
            set kpra_state.pipes to kpra_state.pipes + kpra_count
            set kpra_state.live_pipes to push(kpra_state.live_pipes, kpra_token)
        else if kpra_kind is "waiters" then
            set kpra_state.waiters to kpra_state.waiters + kpra_count
            set kpra_state.live_waiters to push(kpra_state.live_waiters, kpra_token)
        else if kpra_kind is "completions" then
            set kpra_state.completions to kpra_state.completions + kpra_count
            set kpra_state.live_completions to push(kpra_state.live_completions, kpra_token)
        end
        set kpra_state.queued_bytes to kpra_state.queued_bytes + kpra_bytes
        set kpra_state.reservations to push(kpra_state.reservations, {
            kind: kpra_kind,
            token: kpra_token,
            count: kpra_count,
            bytes: kpra_bytes
        })
        send kpra_state to KPIPE_RESOURCE_CHANNEL
        give back kpra_token
    end

    private to kp_resource_remove_label_private(kprl_items, kprl_token)
        set kprl_out to []
        set kprl_removed to no
        if is_list(kprl_items) is yes then
            for each kprl_item in kprl_items
                if kprl_removed is no and kprl_item is kprl_token then
                    set kprl_removed to yes
                else
                    set kprl_out to push(kprl_out, kprl_item)
                end
            end
        end
        give back kprl_out
    end

    private to kp_resource_release_private(kprr_kind, kprr_token, kprr_bytes)
        set kprr_state to receive from KPIPE_RESOURCE_CHANNEL
        if is_record(kprr_state) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kp_resource_state_valid_private(kprr_state) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if is_text(kprr_token) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if length(kprr_token) is 0 or length(kprr_token) > 256 then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kprr_kind is not "rings" then
            if kprr_kind is not "pipes" then
                if kprr_kind is not "waiters" then
                    if kprr_kind is not "completions" then
                        send kprr_state to KPIPE_RESOURCE_CHANNEL
                        give back no
                    end
                end
            end
        end
        if kp_is_integer(kprr_bytes) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kprr_bytes < 0 or kprr_bytes > KPIPE_MAX_SAFE_INT then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if is_list(kprr_state.reservations) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        set kprr_found to -1
        set kprr_matches to 0
        set kprr_i to 0
        for each kprr_res in kprr_state.reservations
            if is_record(kprr_res) is yes then
                if kprr_res.kind is kprr_kind and kprr_res.token is kprr_token then
                    if kprr_found < 0 then
                        set kprr_found to kprr_i
                    end
                    set kprr_matches to kprr_matches + 1
                end
            end
            set kprr_i to kprr_i + 1
        end
        if kprr_found < 0 or kprr_matches is not 1 then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        set kprr_entry to kprr_state.reservations[kprr_found]
        if kp_is_integer(kprr_entry.count) is no or kprr_entry.count < 1 then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kp_is_integer(kprr_entry.bytes) is no or kprr_entry.bytes < 0 then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kprr_entry.bytes is not kprr_bytes then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if is_list(kprr_state.live_rings) is no or is_list(kprr_state.live_pipes) is no or is_list(kprr_state.live_waiters) is no or is_list(kprr_state.live_completions) is no then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kp_is_integer(kprr_state.queued_bytes) is no or kprr_state.queued_bytes < kprr_entry.bytes then
            send kprr_state to KPIPE_RESOURCE_CHANNEL
            give back no
        end
        if kprr_kind is "rings" then
            if kp_is_integer(kprr_state.rings) is no or kprr_state.rings < kprr_entry.count then
                send kprr_state to KPIPE_RESOURCE_CHANNEL
                give back no
            end
            set kprr_state.live_rings to kp_resource_remove_label_private(kprr_state.live_rings, kprr_token)
            set kprr_state.rings to kprr_state.rings - kprr_entry.count
        else if kprr_kind is "pipes" then
            if kp_is_integer(kprr_state.pipes) is no or kprr_state.pipes < kprr_entry.count then
                send kprr_state to KPIPE_RESOURCE_CHANNEL
                give back no
            end
            set kprr_state.live_pipes to kp_resource_remove_label_private(kprr_state.live_pipes, kprr_token)
            set kprr_state.pipes to kprr_state.pipes - kprr_entry.count
        else if kprr_kind is "waiters" then
            if kp_is_integer(kprr_state.waiters) is no or kprr_state.waiters < kprr_entry.count then
                send kprr_state to KPIPE_RESOURCE_CHANNEL
                give back no
            end
            set kprr_state.live_waiters to kp_resource_remove_label_private(kprr_state.live_waiters, kprr_token)
            set kprr_state.waiters to kprr_state.waiters - kprr_entry.count
        else
            if kp_is_integer(kprr_state.completions) is no or kprr_state.completions < kprr_entry.count then
                send kprr_state to KPIPE_RESOURCE_CHANNEL
                give back no
            end
            set kprr_state.live_completions to kp_resource_remove_label_private(kprr_state.live_completions, kprr_token)
            set kprr_state.completions to kprr_state.completions - kprr_entry.count
        end
        set kprr_state.reservations to kp_list_remove_at(kprr_state.reservations, kprr_found)
        set kprr_state.queued_bytes to kprr_state.queued_bytes - kprr_entry.bytes
        send kprr_state to KPIPE_RESOURCE_CHANNEL
        give back yes
    end

    private to kp_waiter_release_private(kpwr_waiter, kpwr_bytes)
        if is_record(kpwr_waiter) is no then
            give back no
        end
        if is_text(kpwr_waiter.token) is no then
            give back no
        end
        set kpwr_len to kpwr_bytes
        if kp_is_integer(kpwr_len) is no then
            set kpwr_len to 0
        end
        if kpwr_len < 0 then
            set kpwr_len to 0
        end
        give back kp_resource_release_private("waiters", kpwr_waiter.token, kpwr_len)
    end

    to kp_ring_key_status()
        set kprky_taken to kp_ring_key_channel_take_private()
        set kprky_old to kprky_taken.old
        set kprky_state to kprky_taken.work
        set kprky_status to "unavailable"
        if is_record(kprky_state) is yes then
            if is_text(kprky_state.status) is yes then
                set kprky_status to kprky_state.status
            end
        end
        kp_ring_key_channel_replace_private(kprky_old, kprky_state)
        give back kprky_status
    end

    private to kp_ring_key_preserved_epoch_private(kprpe_old)
        if is_record(kprpe_old) is no then
            give back 0
        end
        if kp_is_integer(kprpe_old.epoch) is no then
            give back 0
        end
        if kprpe_old.epoch < 0 then
            give back 0
        end
        give back kprpe_old.epoch
    end

    to kp_ring_key_wipe()
        set kprkw_taken to kp_ring_key_channel_take_private()
        set kprkw_old to kprkw_taken.old
        set kprkw_work to kprkw_taken.work
        set kprkw_epoch to kp_ring_key_preserved_epoch_private(kprkw_work)
        set kprkw_fresh to kp_ring_key_zero_state_private("wiped")
        set kprkw_fresh.epoch to kprkw_epoch
        set kprkw_work_scrub to kp_ring_key_zero_material_private(kprkw_work)
        kp_ring_key_channel_replace_private(kprkw_old, kprkw_fresh)
        give back yes
    end

    to kp_ring_key_reset()
        set kprkr_taken to kp_ring_key_channel_take_private()
        set kprkr_old to kprkr_taken.old
        set kprkr_work to kprkr_taken.work
        set kprkr_epoch to kp_ring_key_preserved_epoch_private(kprkr_work)
        set kprkr_fresh to kp_ring_key_zero_state_private("reset")
        set kprkr_fresh.epoch to kprkr_epoch
        set kprkr_work_scrub to kp_ring_key_zero_material_private(kprkr_work)
        kp_ring_key_channel_replace_private(kprkr_old, kprkr_fresh)
        give back yes
    end

    to kp_ring_key_reinit()
        set kprkn_taken to kp_ring_key_channel_take_private()
        set kprkn_old to kprkn_taken.old
        set kprkn_work to kprkn_taken.work
        set kprkn_old_epoch to kp_ring_key_preserved_epoch_private(kprkn_work)
        set kprkn_next_epoch to kp_counter_inc_bounded(kprkn_old_epoch)
        set kprkn_work_scrub to kp_ring_key_zero_material_private(kprkn_work)
        if kprkn_next_epoch is nothing then
            kp_ring_key_channel_replace_private(kprkn_old, kp_ring_key_zero_state_private("unavailable"))
            give back no
        end
        set kprkn_fresh to kp_ring_key_boot_with_epoch_private(kprkn_next_epoch)
        if is_record(kprkn_fresh) is no then
            kp_ring_key_channel_replace_private(kprkn_old, kp_ring_key_zero_state_private("unavailable"))
            give back no
        end
        if kprkn_fresh.status is not "ready" then
            kp_ring_key_channel_replace_private(kprkn_old, kp_ring_key_zero_state_private("unavailable"))
            give back no
        end
        if kp_is_integer(kprkn_fresh.epoch) is no or kprkn_fresh.epoch is not kprkn_next_epoch then
            kp_ring_key_channel_replace_private(kprkn_old, kp_ring_key_zero_state_private("unavailable"))
            give back no
        end
        set kprkn_fresh.counter to 0
        kp_ring_key_channel_replace_private(kprkn_old, kprkn_fresh)
        give back yes
    end

    private to kp_ring_hmac_bytes(kph_data)
        if is_list(kph_data) is no then
            give back nothing
        end
        if length(kph_data) > KPIPE_MAX_HMAC_BYTES then
            give back nothing
        end
        if kp_bytes_valid(kph_data) is no then
            give back nothing
        end
        set kph_state to kp_ring_key_ready_snapshot_private()
        if is_record(kph_state) is no then
            give back nothing
        end
        set kph_result to kp_ring_hmac_pads_private(kph_state.ipad, kph_state.opad, kph_data)
        kp_ring_key_snapshot_scrub_private(kph_state)
        give back kph_result
    end

    private to kp_ring_hmac_key_hex(kpkh_key_hex, kpkh_data)
        if kp_ring_hex64_nonzero(kpkh_key_hex) is no then
            give back nothing
        end
        if is_list(kpkh_data) is no then
            give back nothing
        end
        if length(kpkh_data) > KPIPE_MAX_HMAC_BYTES then
            give back nothing
        end
        if kp_bytes_valid(kpkh_data) is no then
            give back nothing
        end
        set kpkh_ipad to kp_ring_key_pad(kpkh_key_hex, 54)
        set kpkh_opad to kp_ring_key_pad(kpkh_key_hex, 92)
        if is_list(kpkh_ipad) is no or is_list(kpkh_opad) is no then
            give back nothing
        end
        give back kp_ring_hmac_pads_private(kpkh_ipad, kpkh_opad, kpkh_data)
    end

    private to kp_ring_hmac_text(kpht_text)
        if is_text(kpht_text) is no then
            give back nothing
        end
        if length(kpht_text) > KPIPE_MAX_HMAC_BYTES then
            give back nothing
        end
        set kpht_bytes to might fail bytes_from_text(kpht_text)
        if kpht_bytes is nothing or is_list(kpht_bytes) is no then
            give back nothing
        end
        if length(kpht_bytes) > KPIPE_MAX_HMAC_BYTES then
            give back nothing
        end
        give back kp_ring_hmac_bytes(kpht_bytes)
    end

    to kp_ring_crypto_selftest()
        set kpsf_key to "0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b000000000000000000000000"
        set kpsf_ipad to kp_ring_key_pad(kpsf_key, 54)
        set kpsf_opad to kp_ring_key_pad(kpsf_key, 92)
        set kpsf_vector to kp_ring_hmac_pads_private(kpsf_ipad, kpsf_opad, [72, 105, 32, 84, 104, 101, 114, 101])
        set kpsf_vector_ok to no
        if kpsf_vector is "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7" then
            set kpsf_vector_ok to yes
        end
        set kpsf_e_bytes to might fail bytes_from_text("é")
        set kpsf_unicode_ok to no
        if kpsf_e_bytes is not nothing and is_list(kpsf_e_bytes) is yes then
            if length(kpsf_e_bytes) is 2 then
                set kpsf_e_mac to kp_ring_hmac_pads_private(kpsf_ipad, kpsf_opad, kpsf_e_bytes)
                if kpsf_e_mac is "4cdf24958ecd062c1bd90aa8876e12ac7f21bd1b1bc918def1dc5cc1a31229d8" then
                    set kpsf_unicode_ok to yes
                end
            end
        end
        set kpsf_bounds_ok to no
        if kp_ring_hmac_pads_private(kpsf_ipad, kpsf_opad, [1, 300]) is nothing then
            if kp_ring_hmac_pads_private(kpsf_ipad, kpsf_opad, "bad") is nothing then
                if kp_ring_hmac_pads_private([1], kpsf_opad, [1]) is nothing then
                    set kpsf_bounds_ok to yes
                end
            end
        end
        set kpsf_entropy_ok to no
        set kpsf_uuid to "00000000-0000-4000-8000-000000000001"
        if kp_ring_entropy_clean(kpsf_uuid) is kpsf_uuid then
            if kp_ring_entropy_clean(kpsf_uuid + "\n") is kpsf_uuid then
                if kp_ring_entropy_clean("é" + kpsf_uuid) is nothing then
                    if kp_ring_entropy_clean("00000000-0000-4000-8000-00000000000A") is nothing then
                        if kp_ring_entropy_clean("00000000-0000-3000-8000-000000000001") is nothing then
                            if kp_ring_entropy_clean("00000000-0000-4000-7000-000000000001") is nothing then
                                set kpsf_entropy_ok to yes
                            end
                        end
                    end
                end
            end
        end
        set kpsf_ready to kp_ring_key_ready_private()
        set kpsf_text_ok to no
        if kpsf_ready is yes then
            set kpsf_text_mac to kp_ring_hmac_text("é")
            set kpsf_bytes_mac to kp_ring_hmac_bytes([195, 169])
            if is_text(kpsf_text_mac) is yes and is_text(kpsf_bytes_mac) is yes then
                if kpsf_text_mac is kpsf_bytes_mac and kp_ring_hex64_ok(kpsf_text_mac) is yes then
                    if kp_ring_hmac_text("ééé") is not kpsf_text_mac then
                        if kp_ring_hmac_text(123) is nothing and kp_ring_hmac_bytes([1, 300]) is nothing then
                            set kpsf_text_ok to yes
                        end
                    end
                end
            end
        else
            if kp_ring_hmac_text("abc") is nothing and kp_ring_hmac_bytes([1]) is nothing then
                set kpsf_text_ok to yes
            end
        end
        set kpsf_ok to no
        if kpsf_vector_ok is yes and kpsf_unicode_ok is yes and kpsf_bounds_ok is yes and kpsf_entropy_ok is yes and kpsf_text_ok is yes then
            set kpsf_ok to yes
        end
        give back {
            ok: kpsf_ok,
            standard_hmac: kpsf_vector_ok,
            unicode_bytes: kpsf_unicode_ok,
            bounds: kpsf_bounds_ok,
            entropy_parser: kpsf_entropy_ok,
            hmac_text: kpsf_text_ok,
            key_ready: kpsf_ready
        }
    end

    to kp_u_le_bytes(kpub_value, kpub_width)
        if kp_is_integer(kpub_value) is no or kp_is_integer(kpub_width) is no then
            give back nothing
        end
        if kpub_value < 0 or kpub_value > KPIPE_MAX_SAFE_INT then
            give back nothing
        end
        if kpub_width < 1 or kpub_width > 8 then
            give back nothing
        end
        if kpub_width < 7 then
            set kpub_limit to 1
            set kpub_i to 0
            while kpub_i < kpub_width
                set kpub_limit to kpub_limit * 256
                set kpub_i to kpub_i + 1
            end
            if kpub_value >= kpub_limit then
                give back nothing
            end
        end
        set kpub_out to []
        set kpub_left to floor(kpub_value)
        set kpub_i to 0
        while kpub_i < kpub_width
            set kpub_out to push(kpub_out, kpub_left mod 256)
            set kpub_left to floor(kpub_left / 256)
            set kpub_i to kpub_i + 1
        end
        if length(kpub_out) is not kpub_width then
            give back nothing
        end
        if kp_bytes_valid(kpub_out) is no then
            give back nothing
        end
        give back kpub_out
    end

    to kp_enc_int(kpei_value)
        if kp_is_integer(kpei_value) is no then
            give back nothing
        end
        if kpei_value < 0 or kpei_value > KPIPE_MAX_SAFE_INT then
            give back nothing
        end
        give back kp_u_le_bytes(kpei_value, 8)
    end

    to kp_enc_flag(kpef_value)
        if kp_is_flag(kpef_value) is no then
            give back nothing
        end
        if kpef_value is yes then
            give back [1]
        end
        give back [0]
    end

    to kp_enc_text(kpet_value)
        if is_text(kpet_value) is no then
            give back nothing
        end
        if length(kpet_value) > 4294967295 then
            give back nothing
        end
        set kpet_bytes to might fail bytes_from_text(kpet_value)
        if kpet_bytes is nothing or is_list(kpet_bytes) is no then
            give back nothing
        end
        if length(kpet_bytes) > 4294967295 then
            give back nothing
        end
        if kp_bytes_valid(kpet_bytes) is no then
            give back nothing
        end
        set kpet_len to kp_u_le_bytes(length(kpet_bytes), 4)
        if kpet_len is nothing then
            give back nothing
        end
        give back chain(kpet_len, kpet_bytes)
    end

    to kp_enc_blob(kpeb_value)
        if is_list(kpeb_value) is no then
            give back nothing
        end
        if length(kpeb_value) > 4294967295 then
            give back nothing
        end
        if kp_bytes_valid(kpeb_value) is no then
            give back nothing
        end
        set kpeb_len to kp_u_le_bytes(length(kpeb_value), 4)
        if kpeb_len is nothing then
            give back nothing
        end
        give back chain(kpeb_len, kpeb_value)
    end

    to kp_bytes_append(kpba_left, kpba_right)
        if is_list(kpba_left) is no or is_list(kpba_right) is no then
            give back nothing
        end
        give back chain(kpba_left, kpba_right)
    end

    to kp_ring_flag_text(kpft_value)
        if kp_is_flag(kpft_value) is no then
            give back nothing
        end
        if kpft_value is yes then
            give back "1"
        end
        give back "0"
    end

    private to kp_ring_scalar_text_unchecked_private(kprsu_ring)
        set kprsu_parts to [
            "kpipe_ring_scalar_v2",
            "t:" + to_text(length(kprsu_ring.kind)) + ":" + kprsu_ring.kind,
            "h:" + kprsu_ring.key_handle,
            "e:" + to_text(kprsu_ring.key_epoch),
            "n:" + to_text(kprsu_ring.key_id),
            "u:" + to_text(kprsu_ring.capacity),
            "b:" + kp_ring_flag_text(kprsu_ring.chunked),
            "u:" + to_text(kprsu_ring.chunk_size),
            "b:" + kp_ring_flag_text(kprsu_ring.sealed),
            "u:" + to_text(kprsu_ring.head),
            "u:" + to_text(kprsu_ring.tail),
            "u:" + to_text(kprsu_ring.count),
            "u:" + to_text(kprsu_ring.high_water),
            "u:" + to_text(kprsu_ring.writes),
            "u:" + to_text(kprsu_ring.reads),
            "u:" + to_text(kprsu_ring.bytes_written),
            "u:" + to_text(kprsu_ring.bytes_read),
            "u:" + to_text(kprsu_ring.full_count),
            "u:" + to_text(kprsu_ring.empty_count),
            "u:" + to_text(kprsu_ring.read_wraps),
            "u:" + to_text(kprsu_ring.write_wraps),
            "B1:" + to_text(length(kprsu_ring.buffer)),
            "C1:" + to_text(length(kprsu_ring.chunks))
        ]
        for each kprsu_ch in kprsu_ring.chunks
            set kprsu_parts to push(kprsu_parts, "c1:" + to_text(length(kprsu_ch)))
        end
        give back join(kprsu_parts, "|")
    end

    to kp_ring_scalar_text(kprs_ring)
        if is_record(kprs_ring) is no then
            give back nothing
        end
        if kp_ring_scalar_valid(kprs_ring) is no then
            give back nothing
        end
        if kprs_ring.sealed is not yes then
            give back nothing
        end
        give back kp_ring_scalar_text_unchecked_private(kprs_ring)
    end

    private to kp_ring_scalar_bytes(kprs_ring)
        set kprs_text to kp_ring_scalar_text_unchecked_private(kprs_ring)
        set kprs_bytes to might fail bytes_from_text(kprs_text)
        if kprs_bytes is nothing or is_list(kprs_bytes) is no then
            give back nothing
        end
        give back kprs_bytes
    end

    private to kp_ring_digest_parts(kprd_ring, kprd_cap, kprd_chunk_digests)
        if is_record(kprd_ring) is no then
            give back nothing
        end
        set kprd_parts to kp_enc_text("kpipe_ring_digest_v1")
        set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_int(kprd_cap))
        set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_flag(kprd_ring.sealed))
        set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_text(kprd_ring.kind))
        if is_list(kprd_chunk_digests) is yes then
            if length(kprd_chunk_digests) > KPIPE_MAX_CAPACITY then
                give back nothing
            end
            for each kprd_d in kprd_chunk_digests
                if kp_ring_hex64_ok(kprd_d) is no then
                    give back nothing
                end
            end
            set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_flag(yes))
            set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_int(length(kprd_chunk_digests)))
            set kprd_joined to might fail bytes_from_text(join(kprd_chunk_digests, "|"))
            if kprd_joined is nothing or is_list(kprd_joined) is no then
                give back nothing
            end
            set kprd_parts to kp_bytes_append(kprd_parts, kprd_joined)
        else
            set kprd_parts to kp_bytes_append(kprd_parts, kp_enc_flag(no))
        end
        if kprd_parts is nothing then
            give back nothing
        end
        give back kprd_parts
    end

    private to kp_ring_auth_parts(kpra_ring, kpra_cap, kpra_digest, kpra_chunk_digests)
        if is_record(kpra_ring) is no then
            give back nothing
        end
        set kpra_parts to kp_ring_scalar_bytes(kpra_ring)
        if is_list(kpra_parts) is no then
            give back nothing
        end
        set kpra_tail to "kpipe_ring_auth_v2|" + to_text(kpra_cap) + "|" + to_text(length(kpra_chunk_digests)) + "|" + kpra_digest
        set kpra_tail_bytes to might fail bytes_from_text(kpra_tail)
        if kpra_tail_bytes is nothing or is_list(kpra_tail_bytes) is no then
            give back nothing
        end
        give back chain(kpra_parts, kpra_tail_bytes)
    end

    private to kp_ring_chunk_digest_pads_private(kpcd_chunk, kpcd_index, kpcd_ipad, kpcd_opad)
        if is_list(kpcd_chunk) is no then
            give back nothing
        end
        if length(kpcd_chunk) > KPIPE_MAX_CAPACITY then
            give back nothing
        end
        if is_number(kpcd_index) is no or floor(kpcd_index) is not kpcd_index then
            give back nothing
        end
        if kpcd_index < 0 or kpcd_index > KPIPE_MAX_SAFE_INT then
            give back nothing
        end
        set kpcd_chk to might fail hex.encode(kpcd_chunk)
        if kpcd_chk is nothing then
            give back nothing
        end
        set kpcd_header to "kpipe_ring_chunk_v2|i:" + to_text(kpcd_index) + "|l:" + to_text(length(kpcd_chunk)) + "|"
        set kpcd_header_bytes to might fail bytes_from_text(kpcd_header)
        if kpcd_header_bytes is nothing or is_list(kpcd_header_bytes) is no then
            give back nothing
        end
        set kpcd_payload to chain(kpcd_header_bytes, kpcd_chunk)
        set kpcd_result to kp_ring_hmac_pads_private(kpcd_ipad, kpcd_opad, kpcd_payload)
        if is_text(kpcd_result) is no then
            give back nothing
        end
        give back kpcd_result
    end

    private to kp_ring_chunk_digest(kpcd_chunk, kpcd_index)
        set kpcd_state to kp_ring_key_ready_snapshot_private()
        if is_record(kpcd_state) is no then
            give back nothing
        end
        set kpcd_result to kp_ring_chunk_digest_pads_private(kpcd_chunk, kpcd_index, kpcd_state.ipad, kpcd_state.opad)
        kp_ring_key_snapshot_scrub_private(kpcd_state)
        give back kpcd_result
    end

    private to kp_ring_content_digest_pads_private(kpcn_chunk_digests, kpcn_ipad, kpcn_opad)
        if is_list(kpcn_chunk_digests) is no then
            give back nothing
        end
        if length(kpcn_chunk_digests) > KPIPE_MAX_CAPACITY then
            give back nothing
        end
        for each kpcn_d in kpcn_chunk_digests
            if is_text(kpcn_d) is no then
                give back nothing
            end
            if length(kpcn_d) is not 64 then
                give back nothing
            end
            if lowercase(kpcn_d) is not kpcn_d then
                give back nothing
            end
            set kpcn_dec to might fail hex.decode(kpcn_d)
            if kpcn_dec is nothing or is_list(kpcn_dec) is no or length(kpcn_dec) is not 32 then
                give back nothing
            end
        end
        set kpcn_hex to join(kpcn_chunk_digests, "|")
        set kpcn_text to "kpipe_ring_digest_v2|" + kpcn_hex
        set kpcn_bytes to might fail bytes_from_text(kpcn_text)
        if kpcn_bytes is nothing or is_list(kpcn_bytes) is no then
            give back nothing
        end
        set kpcn_result to kp_ring_hmac_pads_private(kpcn_ipad, kpcn_opad, kpcn_bytes)
        if is_text(kpcn_result) is no then
            give back nothing
        end
        give back kpcn_result
    end

    private to kp_ring_content_digest(kpcn_chunk_digests)
        set kpcn_state to kp_ring_key_ready_snapshot_private()
        if is_record(kpcn_state) is no then
            give back nothing
        end
        set kpcn_result to kp_ring_content_digest_pads_private(kpcn_chunk_digests, kpcn_state.ipad, kpcn_state.opad)
        kp_ring_key_snapshot_scrub_private(kpcn_state)
        give back kpcn_result
    end

    private to kp_ring_compute_chunk_digests_pads_private(kprc_ring, kprc_ipad, kprc_opad)
        if is_record(kprc_ring) is no then
            give back nothing
        end
        set kprc_out to []
        if kprc_ring.chunked is no then
            if is_list(kprc_ring.buffer) is no then
                give back nothing
            end
            set kprc_d to kp_ring_chunk_digest_pads_private(kprc_ring.buffer, 0, kprc_ipad, kprc_opad)
            if is_text(kprc_d) is no then
                give back nothing
            end
            set kprc_out to push(kprc_out, kprc_d)
            give back kprc_out
        end
        if is_list(kprc_ring.chunks) is no then
            give back nothing
        end
        set kprc_index to 0
        for each kprc_chunk in kprc_ring.chunks
            set kprc_d to kp_ring_chunk_digest_pads_private(kprc_chunk, kprc_index, kprc_ipad, kprc_opad)
            if is_text(kprc_d) is no then
                give back nothing
            end
            set kprc_out to push(kprc_out, kprc_d)
            set kprc_index to kprc_index + 1
        end
        give back kprc_out
    end

    private to kp_ring_compute_chunk_digests(kprc_ring)
        if is_record(kprc_ring) is no then
            give back nothing
        end
        set kprc_entry to kp_ring_key_entry_private(kprc_ring)
        if is_record(kprc_entry) is no then
            give back nothing
        end
        give back kp_ring_compute_chunk_digests_pads_private(kprc_ring, kprc_entry.ipad, kprc_entry.opad)
    end

    private to kp_ring_resign_meta_only_private(kprg_ring)
        if is_record(kprg_ring) is no then
            give back nothing
        end
        if kp_ring_scalar_valid(kprg_ring) is no then
            give back nothing
        end
        set kprg_entry to kp_ring_key_entry_private(kprg_ring)
        if is_record(kprg_entry) is no then
            give back nothing
        end
        set kprg_auth_parts to kp_ring_auth_parts(kprg_ring, kprg_ring.capacity, kprg_ring.digest, kprg_ring.chunk_digests)
        if is_list(kprg_auth_parts) is no then
            give back nothing
        end
        set kprg_auth to kp_ring_hmac_pads_private(kprg_entry.ipad, kprg_entry.opad, kprg_auth_parts)
        if is_text(kprg_auth) is no then
            give back nothing
        end
        set kprg_ring.seal_auth to kprg_auth
        set kprg_ring.seal to kprg_auth
        give back kprg_ring
    end

    private to kp_ring_resign_content_private(kprg_ring)
        if is_record(kprg_ring) is no then
            give back nothing
        end
        if kp_ring_scalar_valid(kprg_ring) is no then
            give back nothing
        end
        set kprg_entry to kp_ring_key_entry_private(kprg_ring)
        if is_record(kprg_entry) is no then
            give back nothing
        end
        set kprg_digest to kp_ring_content_digest_pads_private(kprg_ring.chunk_digests, kprg_entry.ipad, kprg_entry.opad)
        if is_text(kprg_digest) is no then
            give back nothing
        end
        set kprg_ring.digest to kprg_digest
        set kprg_auth_parts to kp_ring_auth_parts(kprg_ring, kprg_ring.capacity, kprg_digest, kprg_ring.chunk_digests)
        if is_list(kprg_auth_parts) is no then
            give back nothing
        end
        set kprg_auth to kp_ring_hmac_pads_private(kprg_entry.ipad, kprg_entry.opad, kprg_auth_parts)
        if is_text(kprg_auth) is no then
            give back nothing
        end
        set kprg_ring.seal_auth to kprg_auth
        set kprg_ring.seal to kprg_auth
        give back kprg_ring
    end

    private to kp_ring_resign(kprg_ring)
        if is_record(kprg_ring) is no then
            give back nothing
        end
        if kp_ring_scalar_valid(kprg_ring) is no then
            give back nothing
        end
        if kp_ring_storage_bytes_valid(kprg_ring) is no then
            give back nothing
        end
        set kprg_cds to kp_ring_compute_chunk_digests(kprg_ring)
        if is_list(kprg_cds) is no then
            give back nothing
        end
        set kprg_ring.chunk_digests to kprg_cds
        give back kp_ring_resign_content_private(kprg_ring)
    end


    constant READ_END to "read"
    constant WRITE_END to "write"

    constant SIGPIPE to 13

    to kp_list_set(kp001_items, kp001_index, kp001_value)
        if is_list(kp001_items) is no then
            give back []
        end
        if kp_is_integer(kp001_index) is no then
            give back take(kp001_items, length(kp001_items))
        end
        set kp001_out to []
        set kp001_i to 0
        for each kp001_item in kp001_items
            if kp001_i is kp001_index then
                set kp001_out to push(kp001_out, kp001_value)
            else
                set kp001_out to push(kp001_out, kp001_item)
            end
            set kp001_i to kp001_i + 1
        end
        give back kp001_out
    end

    to kp_list_remove_at(kp002_items, kp002_index)
        if is_list(kp002_items) is no then
            give back []
        end
        if kp_is_integer(kp002_index) is no then
            give back take(kp002_items, length(kp002_items))
        end
        set kp002_out to []
        set kp002_i to 0
        for each kp002_item in kp002_items
            if kp002_i is not kp002_index then
                set kp002_out to push(kp002_out, kp002_item)
            end
            set kp002_i to kp002_i + 1
        end
        give back kp002_out
    end

    to kp_list_slice_from(kp003_items, kp003_start)
        if is_list(kp003_items) is no then
            give back []
        end
        if kp_is_integer(kp003_start) is no then
            give back []
        end
        set kp003_out to []
        set kp003_i to kp003_start
        if kp003_i < 0 then
            set kp003_i to 0
        end
        while kp003_i < length(kp003_items)
            set kp003_out to push(kp003_out, kp003_items[kp003_i])
            set kp003_i to kp003_i + 1
        end
        give back kp003_out
    end

    to kp_is_integer(kp004_value)
        if is_number(kp004_value) is no then
            give back no
        end
        if kp004_value is not kp004_value then
            give back no
        end
        if kp004_value - kp004_value is not 0 then
            give back no
        end
        if kp004_value < 0 - KPIPE_MAX_SAFE_INT or kp004_value > KPIPE_MAX_SAFE_INT then
            give back no
        end
        if floor(kp004_value) is not kp004_value then
            give back no
        end
        give back yes
    end

    to kp_is_flag(kp004f_value)
        if kp004f_value is yes then
            give back yes
        end
        if kp004f_value is no then
            give back yes
        end
        give back no
    end

    to kp_valid_tid(kp004t_tid)
        if kp_is_integer(kp004t_tid) is no then
            give back no
        end
        if kp004t_tid < 0 then
            give back no
        end
        give back yes
    end

    to kp_clamp_byte(kp004b_value)
        if kp_is_integer(kp004b_value) is no then
            give back nothing
        end
        if kp004b_value < 0 or kp004b_value > 255 then
            give back nothing
        end
        give back floor(kp004b_value) + 0
    end

    to kp_clamp_positive(kp004_value, kp004_fallback)
        if kp_is_integer(kp004_value) is no then
            give back kp004_fallback
        end
        if kp004_value <= 0 then
            give back kp004_fallback
        end
        give back kp004_value
    end

    to kp_sat_add(kp004s_value, kp004s_delta)
        if kp_is_integer(kp004s_value) is no then
            give back 0
        end
        if kp_is_integer(kp004s_delta) is no then
            give back kp004s_value
        end
        if kp004s_delta <= 0 then
            give back kp004s_value
        end
        if kp004s_value >= KPIPE_MAX_SAFE_INT - kp004s_delta then
            give back KPIPE_MAX_SAFE_INT
        end
        give back kp004s_value + kp004s_delta
    end

    to kp_sat_inc(kp004t_value)
        give back kp_sat_add(kp004t_value, 1)
    end

    to kp_counter_inc_bounded(kp004b_value)
        if kp_is_integer(kp004b_value) is no then
            give back nothing
        end
        if kp004b_value < 0 then
            give back nothing
        end
        if kp004b_value >= KPIPE_MAX_SAFE_INT then
            give back nothing
        end
        give back kp004b_value + 1
    end

    to kp_counter_valid(kp004u_value)
        if kp_is_integer(kp004u_value) is no then
            give back no
        end
        if kp004u_value < 0 or kp004u_value > KPIPE_MAX_SAFE_INT then
            give back no
        end
        give back yes
    end

    to kp_clamp_capacity(kp004_value)
        set kp004_size to kp_clamp_positive(kp004_value, KPIPE_DEFAULT_CAPACITY)
        if kp004_size > KPIPE_MAX_CAPACITY then
            give back KPIPE_MAX_CAPACITY
        end
        give back kp004_size
    end

    to kp_clamp_table_capacity(kp004_value)
        set kp004_size to kp_clamp_positive(kp004_value, KPIPE_DEFAULT_TABLE_CAPACITY)
        if kp004_size > KPIPE_MAX_PIPES then
            give back KPIPE_MAX_PIPES
        end
        give back kp004_size
    end

    to kp_data_len(kp004_data)
        if is_list(kp004_data) is no then
            give back 0
        end
        give back length(kp004_data)
    end

    to kp_ensure_count(kp004_value)
        if kp_is_integer(kp004_value) is no then
            give back 0
        end
        if kp004_value < 0 then
            give back 0
        end
        if kp004_value > KPIPE_MAX_SAFE_INT then
            give back 0
        end
        set kp004_count to floor(kp004_value)
        if kp004_count > KPIPE_MAX_CAPACITY then
            give back KPIPE_MAX_CAPACITY
        end
        give back kp004_count
    end

    to kp_zero_list(kp005_count)
        if kp_is_integer(kp005_count) is no then
            give back []
        end
        if kp005_count <= 0 then
            give back []
        end
        if kp005_count > KPIPE_MAX_ZERO_LIST then
            give back []
        end
        set kp005_remaining to floor(kp005_count)
        set kp005_out to []
        set kp005_block to [0]
        while kp005_remaining > 0
            if kp005_remaining mod 2 is 1 then
                set kp005_out to chain(kp005_out, kp005_block)
            end
            set kp005_remaining to floor(kp005_remaining / 2)
            if kp005_remaining > 0 then
                set kp005_block to chain(kp005_block, kp005_block)
            end
        end
        give back kp005_out
    end

    to kp_bytes_valid(kp006_data)
        if is_list(kp006_data) is no then
            give back no
        end
        set kp006_encoded to might fail hex.encode(kp006_data)
        if kp006_encoded is nothing then
            give back no
        end
        give back yes
    end

    to kp_bytes_valid_prefix(kp006_data, kp006_count)
        give back kp_bytes_valid_range(kp006_data, 0, kp006_count)
    end

    to kp_bytes_valid_range(kp006_data, kp006_start, kp006_count)
        if is_list(kp006_data) is no then
            give back no
        end
        if kp_is_integer(kp006_start) is no then
            give back no
        end
        if kp_is_integer(kp006_count) is no then
            give back no
        end
        if kp006_start < 0 or kp006_count < 0 then
            give back no
        end
        set kp006_len to length(kp006_data)
        if kp006_start > kp006_len then
            give back no
        end
        if kp006_count > kp006_len - kp006_start then
            give back no
        end
        if kp006_count is 0 then
            give back yes
        end
        set kp006_part to kp006_data
        if kp006_start > 0 or kp006_count < kp006_len then
            if kp006_start is 0 then
                set kp006_part to take(kp006_data, kp006_count)
            else
                set kp006_part to []
                set kp006_i to kp006_start
                set kp006_end to kp006_start + kp006_count
                while kp006_i < kp006_end
                    set kp006_part to push(kp006_part, kp006_data[kp006_i])
                    set kp006_i to kp006_i + 1
                end
            end
        end
        set kp006_encoded to might fail hex.encode(kp006_part)
        if kp006_encoded is nothing then
            give back no
        end
        give back yes
    end

    to kp_bytes_valid_range_clamped(kp006c_data, kp006c_start, kp006c_count)
        if is_list(kp006c_data) is no then
            give back no
        end
        if kp_is_integer(kp006c_start) is no then
            give back no
        end
        if kp_is_integer(kp006c_count) is no then
            give back no
        end
        set kp006c_len to length(kp006c_data)
        set kp006c_begin to kp_ensure_count(kp006c_start)
        if kp006c_begin > kp006c_len then
            set kp006c_begin to kp006c_len
        end
        set kp006c_limit to kp_ensure_count(kp006c_count)
        if kp006c_begin + kp006c_limit > kp006c_len then
            set kp006c_limit to kp006c_len - kp006c_begin
        end
        give back kp_bytes_valid_range(kp006c_data, kp006c_begin, kp006c_limit)
    end

    to kp_ring_scalar_valid(kpsv_ring)
        if is_record(kpsv_ring) is no then
            give back no
        end
        if kpsv_ring.kind is not "kpipe_ring" then
            give back no
        end
        for each kpsv_key in keys(kpsv_ring)
            if kpsv_key is "ipad" or kpsv_key is "opad" or kpsv_key is "secret" or kpsv_key is "key" then
                give back no
            end
        end
        if is_text(kpsv_ring.key_handle) is no then
            give back no
        end
        if length(kpsv_ring.key_handle) is not 64 then
            give back no
        end
        if lowercase(kpsv_ring.key_handle) is not kpsv_ring.key_handle then
            give back no
        end
        if kpsv_ring.key_handle is "0000000000000000000000000000000000000000000000000000000000000000" then
            give back no
        end
        set kpsv_key_bytes to might fail hex.decode(kpsv_ring.key_handle)
        if kpsv_key_bytes is nothing or is_list(kpsv_key_bytes) is no or length(kpsv_key_bytes) is not 32 then
            give back no
        end
        if is_number(kpsv_ring.key_epoch) is no or floor(kpsv_ring.key_epoch) is not kpsv_ring.key_epoch then
            give back no
        end
        if kpsv_ring.key_epoch < 1 or kpsv_ring.key_epoch > KPIPE_MAX_SAFE_INT then
            give back no
        end
        if is_number(kpsv_ring.key_id) is no or floor(kpsv_ring.key_id) is not kpsv_ring.key_id then
            give back no
        end
        if kpsv_ring.key_id < 1 or kpsv_ring.key_id > KPIPE_MAX_SAFE_INT then
            give back no
        end
        if is_number(kpsv_ring.capacity) is no or floor(kpsv_ring.capacity) is not kpsv_ring.capacity then
            give back no
        end
        if kpsv_ring.capacity <= 0 or kpsv_ring.capacity > KPIPE_MAX_CAPACITY then
            give back no
        end
        if kpsv_ring.chunked is not yes and kpsv_ring.chunked is not no then
            give back no
        end
        if is_number(kpsv_ring.chunk_size) is no or kpsv_ring.chunk_size is not KPIPE_RING_CHUNK then
            give back no
        end
        if is_list(kpsv_ring.buffer) is no then
            give back no
        end
        if is_list(kpsv_ring.chunks) is no then
            give back no
        end
        if kpsv_ring.chunked is no then
            if length(kpsv_ring.buffer) is not kpsv_ring.capacity then
                give back no
            end
            if length(kpsv_ring.chunks) is not 0 then
                give back no
            end
        else
            if length(kpsv_ring.buffer) is not 0 then
                give back no
            end
            set kpsv_expected_chunks to floor((kpsv_ring.capacity + KPIPE_RING_CHUNK - 1) / KPIPE_RING_CHUNK)
            if length(kpsv_ring.chunks) is not kpsv_expected_chunks then
                give back no
            end
            set kpsv_chunk_index to 0
            for each kpsv_chunk in kpsv_ring.chunks
                if is_list(kpsv_chunk) is no then
                    give back no
                end
                set kpsv_expected_len to KPIPE_RING_CHUNK
                if kpsv_chunk_index is kpsv_expected_chunks - 1 then
                    set kpsv_expected_len to kpsv_ring.capacity - kpsv_chunk_index * KPIPE_RING_CHUNK
                end
                if length(kpsv_chunk) is not kpsv_expected_len then
                    give back no
                end
                set kpsv_chunk_index to kpsv_chunk_index + 1
            end
        end
        if is_number(kpsv_ring.head) is no or floor(kpsv_ring.head) is not kpsv_ring.head then
            give back no
        end
        if is_number(kpsv_ring.tail) is no or floor(kpsv_ring.tail) is not kpsv_ring.tail then
            give back no
        end
        if is_number(kpsv_ring.count) is no or floor(kpsv_ring.count) is not kpsv_ring.count then
            give back no
        end
        if kpsv_ring.count < 0 or kpsv_ring.count > kpsv_ring.capacity then
            give back no
        end
        if kpsv_ring.head < 0 or kpsv_ring.head >= kpsv_ring.capacity then
            give back no
        end
        if kpsv_ring.tail < 0 or kpsv_ring.tail >= kpsv_ring.capacity then
            give back no
        end
        if (kpsv_ring.head + kpsv_ring.count) mod kpsv_ring.capacity is not kpsv_ring.tail then
            give back no
        end
        if is_number(kpsv_ring.high_water) is no or floor(kpsv_ring.high_water) is not kpsv_ring.high_water then
            give back no
        end
        if kpsv_ring.high_water < 0 or kpsv_ring.high_water > kpsv_ring.capacity or kpsv_ring.high_water < kpsv_ring.count then
            give back no
        end
        for each kpsv_counter in [kpsv_ring.writes, kpsv_ring.reads, kpsv_ring.bytes_written, kpsv_ring.bytes_read, kpsv_ring.full_count, kpsv_ring.empty_count, kpsv_ring.read_wraps, kpsv_ring.write_wraps]
            if is_number(kpsv_counter) is no or floor(kpsv_counter) is not kpsv_counter then
                give back no
            end
            if kpsv_counter < 0 or kpsv_counter > KPIPE_MAX_SAFE_INT then
                give back no
            end
        end
        give back yes
    end

    to kp_ring_storage_bytes_valid(kprb_ring)
        if is_record(kprb_ring) is no then
            give back no
        end
        if kprb_ring.chunked is no then
            if is_list(kprb_ring.buffer) is no then
                give back no
            end
            set kprb_chk to might fail hex.encode(kprb_ring.buffer)
            if kprb_chk is nothing then
                give back no
            end
            give back yes
        end
        if is_list(kprb_ring.chunks) is no then
            give back no
        end
        for each kprb_chunk in kprb_ring.chunks
            if is_list(kprb_chunk) is no then
                give back no
            end
            set kprb_chk to might fail hex.encode(kprb_chunk)
            if kprb_chk is nothing then
                give back no
            end
        end
        give back yes
    end

    to kp_ring_digests_shape_valid(kprd_ring)
        if is_record(kprd_ring) is no then
            give back no
        end
        if is_list(kprd_ring.chunk_digests) is no then
            give back no
        end
        set kprd_expected to 1
        if kprd_ring.chunked is yes then
            if is_list(kprd_ring.chunks) is no then
                give back no
            end
            set kprd_expected to length(kprd_ring.chunks)
        end
        if length(kprd_ring.chunk_digests) is not kprd_expected then
            give back no
        end
        for each kprd_d in kprd_ring.chunk_digests
            if is_text(kprd_d) is no then
                give back no
            end
            if length(kprd_d) is not 64 then
                give back no
            end
            if lowercase(kprd_d) is not kprd_d then
                give back no
            end
            set kprd_dec to might fail hex.decode(kprd_d)
            if kprd_dec is nothing or is_list(kprd_dec) is no or length(kprd_dec) is not 32 then
                give back no
            end
        end
        give back yes
    end

    private to kp_ring_scalar_auth_valid_private(kprm_ring)
        if is_record(kprm_ring) is no then
            give back no
        end
        if kp_ring_scalar_valid(kprm_ring) is no then
            give back no
        end
        if kprm_ring.sealed is not yes then
            give back no
        end
        if kp_ring_hex64_nonzero(kprm_ring.digest) is no then
            give back no
        end
        if kp_ring_hex64_nonzero(kprm_ring.seal_auth) is no then
            give back no
        end
        if kp_ring_digests_shape_valid(kprm_ring) is no then
            give back no
        end
        if kprm_ring.trusted_buffer is not kprm_ring.buffer then
            give back no
        end
        if kprm_ring.trusted_chunks is not kprm_ring.chunks then
            give back no
        end
        if kprm_ring.auth_buffer is not kprm_ring.buffer then
            give back no
        end
        if kprm_ring.auth_chunks is not kprm_ring.chunks then
            give back no
        end
        set kprm_entry to kp_ring_key_entry_private(kprm_ring)
        if is_record(kprm_entry) is no then
            give back no
        end
        set kprm_auth_parts to kp_ring_auth_parts(kprm_ring, kprm_ring.capacity, kprm_ring.digest, kprm_ring.chunk_digests)
        if is_list(kprm_auth_parts) is no then
            give back no
        end
        set kprm_auth to kp_ring_hmac_pads_private(kprm_entry.ipad, kprm_entry.opad, kprm_auth_parts)
        if is_text(kprm_auth) is no then
            give back no
        end
        if kp_ct_equal_text(kprm_ring.seal_auth, kprm_auth) is no then
            give back no
        end
        if kp_ct_equal_text(kprm_ring.seal, kprm_ring.seal_auth) is no then
            give back no
        end
        give back yes
    end

    private to kp_ring_content_auth_valid_private(kprm_ring)
        if kp_ring_scalar_auth_valid_private(kprm_ring) is no then
            give back no
        end
        set kprm_entry to kp_ring_key_entry_private(kprm_ring)
        if is_record(kprm_entry) is no then
            give back no
        end
        set kprm_digest to kp_ring_content_digest_pads_private(kprm_ring.chunk_digests, kprm_entry.ipad, kprm_entry.opad)
        if is_text(kprm_digest) is no then
            give back no
        end
        if kp_ct_equal_text(kprm_ring.digest, kprm_digest) is no then
            give back no
        end
        give back yes
    end

    private to kp_ring_payload_auth_valid_private(kprm_ring)
        set kprm_entry to kp_ring_key_entry_private(kprm_ring)
        if is_record(kprm_entry) is no then
            give back no
        end
        set kprm_computed to kp_ring_compute_chunk_digests_pads_private(kprm_ring, kprm_entry.ipad, kprm_entry.opad)
        if is_list(kprm_computed) is no then
            give back no
        end
        if length(kprm_computed) is not length(kprm_ring.chunk_digests) then
            give back no
        end
        set kprm_ci to 0
        while kprm_ci < length(kprm_computed)
            if kp_ct_equal_text(kprm_computed[kprm_ci], kprm_ring.chunk_digests[kprm_ci]) is no then
                give back no
            end
            set kprm_ci to kprm_ci + 1
        end
        give back yes
    end

    private to kp_ring_meta_auth_valid_private(kprm_ring)
        give back kp_ring_auth_metadata_valid(kprm_ring)
    end

    private to kp_ring_hot_valid_private(kprm_ring)
        give back kp_ring_auth_metadata_valid(kprm_ring)
    end

    to kp_ring_auth_metadata_valid(kprm_ring)
        if is_record(kprm_ring) is no then
            give back no
        end
        if kp_ring_content_auth_valid_private(kprm_ring) is no then
            give back no
        end
        if kp_ring_storage_bytes_valid(kprm_ring) is no then
            give back no
        end
        if kp_ring_payload_auth_valid_private(kprm_ring) is no then
            give back no
        end
        give back yes
    end

    to kp_ring_core_valid(kprc_ring)
        give back kp_ring_auth_metadata_valid(kprc_ring)
    end

    to kp_ring_copy_list(kpcl_items)
        set kpcl_out to []
        if is_list(kpcl_items) is no then
            give back kpcl_out
        end
        for each kpcl_item in kpcl_items
            set kpcl_out to push(kpcl_out, kpcl_item)
        end
        give back kpcl_out
    end

    to kp_ring_copy(kprcp_ring)
        if kp_ring_core_valid(kprcp_ring) is no then
            give back nothing
        end
        give back {
            kind: kprcp_ring.kind,
            key_handle: kprcp_ring.key_handle,
            key_epoch: kprcp_ring.key_epoch,
            key_id: kprcp_ring.key_id,
            capacity: kprcp_ring.capacity,
            buffer: kprcp_ring.buffer,
            trusted_buffer: kprcp_ring.buffer,
            auth_buffer: kprcp_ring.buffer,
            chunked: kprcp_ring.chunked,
            chunk_size: kprcp_ring.chunk_size,
            chunks: kprcp_ring.chunks,
            trusted_chunks: kprcp_ring.chunks,
            auth_chunks: kprcp_ring.chunks,
            head: kprcp_ring.head,
            tail: kprcp_ring.tail,
            count: kprcp_ring.count,
            high_water: kprcp_ring.high_water,
            writes: kprcp_ring.writes,
            reads: kprcp_ring.reads,
            bytes_written: kprcp_ring.bytes_written,
            bytes_read: kprcp_ring.bytes_read,
            full_count: kprcp_ring.full_count,
            empty_count: kprcp_ring.empty_count,
            read_wraps: kprcp_ring.read_wraps,
            write_wraps: kprcp_ring.write_wraps,
            sealed: kprcp_ring.sealed,
            digest: kprcp_ring.digest,
            chunk_digests: kprcp_ring.chunk_digests,
            seal_auth: kprcp_ring.seal_auth,
            seal: kprcp_ring.seal
        }
    end

    to kp_ring_cache_key(kprck_ring, kprck_cap)
        set kprck_body to to_text(kprck_ring.sealed) + "|" + to_text(kprck_cap) + "|" + to_text(kprck_ring.kind) + "|" + to_text(kprck_ring.digest) + "|" + to_text(kprck_ring.seal_auth)
        if is_list(kprck_ring.chunk_digests) is yes then
            set kprck_body to kprck_body + "|" + join(kprck_ring.chunk_digests, "|")
        end
        give back hash.sha256(kprck_body)
    end

    to kp_ring_chunks_canonical(kprcc_ring, kprcc_cap)
        if kp_is_integer(kprcc_cap) is no then
            give back no
        end
        if kp_ring_valid(kprcc_ring) is no then
            give back no
        end
        if kprcc_ring.capacity is not kprcc_cap then
            give back no
        end
        if kprcc_ring.sealed is not yes then
            give back no
        end
        if kp_ring_storage_bytes_valid(kprcc_ring) is no then
            give back no
        end
        give back yes
    end

    to kp_read_waiter_valid(kp007w_w)
        if is_record(kp007w_w) is no then
            give back no
        end
        set kp007w_keys to keys(kp007w_w)
        if is_list(kp007w_keys) is no then
            give back no
        end
        for each kp007w_key in kp007w_keys
            if kp007w_key is not "tid" and kp007w_key is not "count" and kp007w_key is not "token" and kp007w_key is not "kind" then
                give back no
            end
        end
        if kp_list_has_value(kp007w_keys, "tid") is no or kp_list_has_value(kp007w_keys, "count") is no then
            give back no
        end
        if kp_valid_tid(kp007w_w.tid) is no then
            give back no
        end
        if kp_counter_valid(kp007w_w.count) is no then
            give back no
        end
        if kp_list_has_value(kp007w_keys, "token") is yes then
            if is_text(kp007w_w.token) is no then
                give back no
            end
            if length(kp007w_w.token) is 0 then
                give back no
            end
        end
        if kp_list_has_value(kp007w_keys, "kind") is yes then
            if kp007w_w.kind is not READ_END then
                give back no
            end
        end
        give back yes
    end

    to kp_write_waiter_valid(kp007x_w)
        if is_record(kp007x_w) is no then
            give back no
        end
        set kp007x_keys to keys(kp007x_w)
        if is_list(kp007x_keys) is no then
            give back no
        end
        for each kp007x_key in kp007x_keys
            if kp007x_key is not "tid" and kp007x_key is not "kind" and kp007x_key is not "data" and kp007x_key is not "written" and kp007x_key is not "offset" and kp007x_key is not "validated" and kp007x_key is not "token" then
                give back no
            end
        end
        if kp_list_has_value(kp007x_keys, "tid") is no then
            give back no
        end
        if kp_list_has_value(kp007x_keys, "data") is no then
            give back no
        end
        if kp_list_has_value(kp007x_keys, "written") is no then
            give back no
        end
        if kp_list_has_value(kp007x_keys, "kind") is yes then
            if kp007x_w.kind is not WRITE_END then
                give back no
            end
        end
        if kp_valid_tid(kp007x_w.tid) is no then
            give back no
        end
        if is_list(kp007x_w.data) is no then
            give back no
        end
        set kp007x_len to length(kp007x_w.data)
        if kp007x_len > KPIPE_MAX_WAITER_BYTES then
            give back no
        end
        if kp_bytes_valid(kp007x_w.data) is no then
            give back no
        end
        if kp_is_integer(kp007x_w.written) is no then
            give back no
        end
        if kp007x_w.written < 0 or kp007x_w.written > kp007x_len then
            give back no
        end
        if kp_list_has_value(kp007x_keys, "offset") is yes then
            if kp_is_integer(kp007x_w.offset) is no then
                give back no
            end
            if kp007x_w.offset < 0 or kp007x_w.offset > kp007x_len then
                give back no
            end
            if kp007x_w.written is not kp007x_w.offset then
                give back no
            end
        else if kp007x_w.written > 0 then
            give back no
        end
        if kp_list_has_value(kp007x_keys, "validated") is yes then
            if kp_is_flag(kp007x_w.validated) is no then
                give back no
            end
        end
        if kp_list_has_value(kp007x_keys, "token") is yes then
            if is_text(kp007x_w.token) is no then
                give back no
            end
            if length(kp007x_w.token) is 0 then
                give back no
            end
        end
        give back yes
    end

    to kp_completion_data_len(kp007c_completion)
        if is_record(kp007c_completion) is no then
            give back 0
        end
        if is_list(kp007c_completion.data) is no then
            give back 0
        end
        give back length(kp007c_completion.data)
    end

    to kp_reason_valid(kprev_value)
        if is_text(kprev_value) is no then
            give back no
        end
        if length(kprev_value) > KPIPE_MAX_REASON_LEN then
            give back no
        end
        set kprev_bytes to might fail bytes_from_text(kprev_value)
        if kprev_bytes is nothing or is_list(kprev_bytes) is no then
            give back no
        end
        if length(kprev_bytes) > KPIPE_MAX_REASON_LEN then
            give back no
        end
        for each kprev_byte in kprev_bytes
            if kprev_byte < 32 or kprev_byte > 126 then
                give back no
            end
        end
        if kp_bytes_valid(kprev_bytes) is no then
            give back no
        end
        give back yes
    end

    to kp_completion_has_unknown_fields(kpuk_completion)
        if is_record(kpuk_completion) is no then
            give back yes
        end
        set kpuk_allowed to ["tid", "kind", "ok", "data", "count", "written", "remaining", "eof", "reason", "signal"]
        set kpuk_keys to keys(kpuk_completion)
        if is_list(kpuk_keys) is no then
            give back yes
        end
        for each kpuk_key in kpuk_keys
            set kpuk_found to no
            for each kpuk_allowed_key in kpuk_allowed
                if kpuk_key is kpuk_allowed_key then
                    set kpuk_found to yes
                end
            end
            if kpuk_found is no then
                give back yes
            end
        end
        give back no
    end

    to kp_completion_keys_exact(kpck_completion, kpck_allowed)
        if is_record(kpck_completion) is no then
            give back no
        end
        if is_list(kpck_allowed) is no then
            give back no
        end
        set kpck_keys to keys(kpck_completion)
        if is_list(kpck_keys) is no then
            give back no
        end
        if length(kpck_keys) is not length(kpck_allowed) then
            give back no
        end
        for each kpck_key in kpck_keys
            if kp_list_has_value(kpck_allowed, kpck_key) is no then
                give back no
            end
        end
        for each kpck_need in kpck_allowed
            if kp_list_has_value(kpck_keys, kpck_need) is no then
                give back no
            end
        end
        give back yes
    end

    to kp_completion_valid(kp045c_completion)
        if is_record(kp045c_completion) is no then
            give back no
        end
        if kp_completion_has_unknown_fields(kp045c_completion) is yes then
            give back no
        end
        if kp_valid_tid(kp045c_completion.tid) is no then
            give back no
        end
        if kp045c_completion.kind is not READ_END and kp045c_completion.kind is not WRITE_END then
            give back no
        end
        if kp_is_flag(kp045c_completion.ok) is no then
            give back no
        end
        if kp_counter_valid(kp045c_completion.remaining) is no then
            give back no
        end
        if kp_reason_valid(kp045c_completion.reason) is no then
            give back no
        end
        if kp045c_completion.kind is READ_END then
            if kp_completion_keys_exact(kp045c_completion, ["tid", "kind", "ok", "data", "count", "remaining", "eof", "reason"]) is no then
                give back no
            end
            if is_list(kp045c_completion.data) is no then
                give back no
            end
            if length(kp045c_completion.data) > KPIPE_MAX_COMPLETION_BYTES then
                give back no
            end
            if kp_bytes_valid(kp045c_completion.data) is no then
                give back no
            end
            if kp_counter_valid(kp045c_completion.count) is no then
                give back no
            end
            if kp045c_completion.count is not length(kp045c_completion.data) then
                give back no
            end
            if kp_is_flag(kp045c_completion.eof) is no then
                give back no
            end
            if kp045c_completion.ok is yes then
                if kp045c_completion.eof is yes then
                    if length(kp045c_completion.data) is not 0 or kp045c_completion.count is not 0 then
                        give back no
                    end
                    if kp045c_completion.reason is not "eof" then
                        give back no
                    end
                    if kp045c_completion.remaining is not 0 then
                        give back no
                    end
                else
                    if kp045c_completion.reason is not "ok" then
                        give back no
                    end
                end
            else
                if kp045c_completion.eof is yes then
                    give back no
                end
                if length(kp045c_completion.data) is not 0 or kp045c_completion.count is not 0 then
                    give back no
                end
                if kp045c_completion.reason is "ok" or kp045c_completion.reason is "eof" then
                    give back no
                end
                if kp045c_completion.remaining is not 0 then
                    give back no
                end
            end
        else
            if kp_completion_keys_exact(kp045c_completion, ["tid", "kind", "ok", "written", "remaining", "reason", "signal"]) is no then
                give back no
            end
            if kp_counter_valid(kp045c_completion.written) is no then
                give back no
            end
            if kp_counter_valid(kp045c_completion.signal) is no then
                give back no
            end
            if kp045c_completion.signal is not 0 and kp045c_completion.signal is not SIGPIPE then
                give back no
            end
            if kp045c_completion.ok is yes then
                if kp045c_completion.reason is not "ok" then
                    give back no
                end
                if kp045c_completion.signal is not 0 then
                    give back no
                end
                if kp045c_completion.remaining is not 0 then
                    give back no
                end
            else
                if kp045c_completion.reason is "ok" or kp045c_completion.reason is "eof" then
                    give back no
                end
                if kp045c_completion.reason is "broken_pipe" then
                    if kp045c_completion.signal is not SIGPIPE then
                        give back no
                    end
                else if kp045c_completion.signal is not 0 then
                    give back no
                end
            end
        end
        give back yes
    end

    to kp_completion_copy(kp045d_completion)
        if is_record(kp045d_completion) is no then
            give back kp045d_completion
        end
        if kp045d_completion.kind is READ_END then
            set kp045d_data to kp045d_completion.data
            give back {
                tid: kp045d_completion.tid,
                kind: kp045d_completion.kind,
                ok: kp045d_completion.ok,
                data: kp045d_data,
                count: kp045d_completion.count,
                remaining: kp045d_completion.remaining,
                eof: kp045d_completion.eof,
                reason: kp045d_completion.reason
            }
        end
        give back {
            tid: kp045d_completion.tid,
            kind: kp045d_completion.kind,
            ok: kp045d_completion.ok,
            written: kp045d_completion.written,
            remaining: kp045d_completion.remaining,
            reason: kp045d_completion.reason,
            signal: kp045d_completion.signal
        }
    end

    to kp_ring_shape_valid(kp007s_ring)
        if kp_ring_scalar_valid(kp007s_ring) is no then
            give back no
        end
        if kp007s_ring.sealed is not yes then
            give back no
        end
        if kp007s_ring.trusted_buffer is not kp007s_ring.buffer then
            give back no
        end
        if kp007s_ring.auth_buffer is not kp007s_ring.buffer then
            give back no
        end
        if kp007s_ring.trusted_chunks is not kp007s_ring.chunks then
            give back no
        end
        if kp007s_ring.auth_chunks is not kp007s_ring.chunks then
            give back no
        end
        give back yes
    end

    to kp_ring_valid(kp007_ring)
        give back kp_ring_auth_metadata_valid(kp007_ring)
    end

    private to kp_pipe_tokens_live_private(kppt_items, kppt_kind, kppt_require_token)
        for each kppt_item in kppt_items
            set kppt_token to nothing
            if is_record(kppt_item) is yes then
                set kppt_token to kppt_item.token
            end
            if kppt_require_token is yes then
                if is_text(kppt_token) is no then
                    give back no
                end
                if length(kppt_token) is 0 then
                    give back no
                end
            end
            if is_text(kppt_token) is yes then
                if length(kppt_token) > 0 then
                    if kp_resource_token_live_private(kppt_kind, kppt_token) is no then
                        give back no
                    end
                end
            end
        end
        give back yes
    end

    private to kp_pipe_schema_valid_private(kp008_pipe, kp008_allow_released)
        if is_record(kp008_pipe) is no then
            give back no
        end
        if kp008_pipe.kind is not "kpipe" then
            give back no
        end
        if kp_is_integer(kp008_pipe.capacity) is no then
            give back no
        end
        if kp008_pipe.capacity <= 0 or kp008_pipe.capacity > KPIPE_MAX_CAPACITY then
            give back no
        end
        if kp_ring_meta_auth_valid_private(kp008_pipe.buffer) is no then
            give back no
        end
        if kp008_pipe.buffer.capacity is not kp008_pipe.capacity then
            give back no
        end
        if kp_is_integer(kp008_pipe.read_fd) is no or kp_is_integer(kp008_pipe.write_fd) is no then
            give back no
        end
        if kp008_pipe.read_fd < -1 or kp008_pipe.read_fd > KPIPE_FD_MAX then
            give back no
        end
        if kp008_pipe.write_fd < -1 or kp008_pipe.write_fd > KPIPE_FD_MAX then
            give back no
        end
        if kp_is_flag(kp008_pipe.read_open) is no or kp_is_flag(kp008_pipe.write_open) is no then
            give back no
        end
        if kp_is_flag(kp008_pipe.closed) is no then
            give back no
        end
        if kp008_pipe.closed is yes then
            if kp008_pipe.read_open is yes or kp008_pipe.write_open is yes then
                give back no
            end
        else
            if kp008_pipe.read_open is no and kp008_pipe.write_open is no then
                give back no
            end
        end
        if is_list(kp008_pipe.read_waiters) is no then
            give back no
        end
        if is_list(kp008_pipe.write_waiters) is no then
            give back no
        end
        if is_list(kp008_pipe.completions) is no then
            give back no
        end
        if is_list(kp008_pipe.completion_tokens) is no then
            give back no
        end
        if length(kp008_pipe.completion_tokens) > KPIPE_MAX_COMPLETIONS then
            give back no
        end
        if length(kp008_pipe.read_waiters) > KPIPE_MAX_WAITERS then
            give back no
        end
        if length(kp008_pipe.write_waiters) > KPIPE_MAX_WAITERS then
            give back no
        end
        if length(kp008_pipe.completions) > KPIPE_MAX_COMPLETIONS then
            give back no
        end
        if kp008_pipe.closed is yes then
            for each kp008_rw in kp008_pipe.read_waiters
                if kp_read_waiter_valid(kp008_rw) is no then
                    give back no
                end
            end
            for each kp008_ww in kp008_pipe.write_waiters
                if kp_write_waiter_valid(kp008_ww) is no then
                    give back no
                end
            end
        end
        if kp008_pipe.closed is yes then
            set kp008_waiter_tokens to []
            for each kp008_rw2 in kp008_pipe.read_waiters
                if is_record(kp008_rw2) is yes then
                    if is_text(kp008_rw2.token) is yes then
                        if length(kp008_rw2.token) > 0 then
                            set kp008_waiter_tokens to push(kp008_waiter_tokens, kp008_rw2.token)
                        end
                    end
                end
            end
            for each kp008_ww2 in kp008_pipe.write_waiters
                if is_record(kp008_ww2) is yes then
                    if is_text(kp008_ww2.token) is yes then
                        if length(kp008_ww2.token) > 0 then
                            set kp008_waiter_tokens to push(kp008_waiter_tokens, kp008_ww2.token)
                        end
                    end
                end
            end
            set kp008_completion_tokens to []
            for each kp008_ctok in kp008_pipe.completion_tokens
                if is_text(kp008_ctok) is yes then
                    if length(kp008_ctok) > 0 then
                        set kp008_completion_tokens to push(kp008_completion_tokens, kp008_ctok)
                    end
                end
            end
            if length(kp008_waiter_tokens) > 0 or length(kp008_completion_tokens) > 0 then
                if kp_pipe_tokens_batch_live_private(kp008_waiter_tokens, kp008_completion_tokens) is no then
                    give back no
                end
            end
        end
        if kp_counter_valid(kp008_pipe.completions_dropped) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.reads) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.writes) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.bytes_read) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.bytes_written) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.eofs) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.epipes) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.blocked_reads) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.blocked_writes) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.woken_readers) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.woken_writers) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.atomic_writes) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.partial_writes) is no then
            give back no
        end
        if kp_counter_valid(kp008_pipe.sigpipe_pending) is no then
            give back no
        end
        give back yes
    end

    to kp_pipe_valid(kp008_pipe)
        give back kp_pipe_schema_valid_private(kp008_pipe, "closed")
    end

    to kp_table_valid(kp009_table)
        if is_record(kp009_table) is no then
            give back no
        end
        if kp009_table.kind is not "kpipe_table" then
            give back no
        end
        if kp_is_integer(kp009_table.capacity) is no then
            give back no
        end
        if kp009_table.capacity <= 0 or kp009_table.capacity > KPIPE_MAX_PIPES then
            give back no
        end
        if is_list(kp009_table.pipes) is no then
            give back no
        end
        if is_list(kp009_table.free_read_fds) is no then
            give back no
        end
        if is_list(kp009_table.free_write_fds) is no then
            give back no
        end
        if is_list(kp009_table.retired) is no then
            give back no
        end
        if length(kp009_table.pipes) > kp009_table.capacity then
            give back no
        end
        if length(kp009_table.retired) > KPIPE_MAX_RETIRED then
            give back no
        end
        if length(kp009_table.free_read_fds) > KPIPE_MAX_FREE_FDS or length(kp009_table.free_write_fds) > KPIPE_MAX_FREE_FDS then
            give back no
        end
        if length(kp009_table.free_read_fds) + length(kp009_table.free_write_fds) > KPIPE_MAX_FREE_FDS then
            give back no
        end
        set kp009_seen to []
        for each kp009_pipe in kp009_table.pipes
            if kp_pipe_valid(kp009_pipe) is no then
                give back no
            end
            if kp009_pipe.closed is yes then
                give back no
            end
            if kp_is_integer(kp009_pipe.read_fd) is no or kp_is_integer(kp009_pipe.write_fd) is no then
                give back no
            end
            if kp009_pipe.read_fd < 0 or kp009_pipe.read_fd > KPIPE_FD_MAX or kp009_pipe.write_fd < 0 or kp009_pipe.write_fd > KPIPE_FD_MAX then
                give back no
            end
            if kp009_pipe.read_fd is kp009_pipe.write_fd then
                give back no
            end
            if kp_list_has_value(kp009_seen, kp009_pipe.read_fd) is yes or kp_list_has_value(kp009_seen, kp009_pipe.write_fd) is yes then
                give back no
            end
            set kp009_seen to push(kp009_seen, kp009_pipe.read_fd)
            set kp009_seen to push(kp009_seen, kp009_pipe.write_fd)
        end
        for each kp009_ret in kp009_table.retired
            if is_record(kp009_ret) is no then
                give back no
            end
            if kp_pipe_valid(kp009_ret.pipe) is no then
                give back no
            end
            if kp_is_integer(kp009_ret.read_fd) is no or kp_is_integer(kp009_ret.write_fd) is no then
                give back no
            end
            if kp009_ret.read_fd < 0 or kp009_ret.read_fd > KPIPE_FD_MAX or kp009_ret.write_fd < 0 or kp009_ret.write_fd > KPIPE_FD_MAX then
                give back no
            end
            if kp009_ret.read_fd is kp009_ret.write_fd then
                give back no
            end
            if kp009_ret.read_fd is not kp009_ret.pipe.read_fd or kp009_ret.write_fd is not kp009_ret.pipe.write_fd then
                give back no
            end
            if kp_list_has_value(kp009_seen, kp009_ret.read_fd) is yes or kp_list_has_value(kp009_seen, kp009_ret.write_fd) is yes then
                give back no
            end
            set kp009_seen to push(kp009_seen, kp009_ret.read_fd)
            set kp009_seen to push(kp009_seen, kp009_ret.write_fd)
        end
        if kp_is_integer(kp009_table.next_fd) is no then
            give back no
        end
        if kp009_table.next_fd < 0 or kp009_table.next_fd > KPIPE_FD_MAX then
            give back no
        end
        for each kp009_rfd in kp009_table.free_read_fds
            if kp_is_integer(kp009_rfd) is no then
                give back no
            end
            if kp009_rfd < 0 or kp009_rfd > KPIPE_FD_MAX then
                give back no
            end
            if kp_list_has_value(kp009_seen, kp009_rfd) is yes then
                give back no
            end
            set kp009_seen to push(kp009_seen, kp009_rfd)
        end
        for each kp009_wfd in kp009_table.free_write_fds
            if kp_is_integer(kp009_wfd) is no then
                give back no
            end
            if kp009_wfd < 0 or kp009_wfd > KPIPE_FD_MAX then
                give back no
            end
            if kp_list_has_value(kp009_seen, kp009_wfd) is yes then
                give back no
            end
            set kp009_seen to push(kp009_seen, kp009_wfd)
        end
        if kp_counter_valid(kp009_table.created) is no then
            give back no
        end
        if kp_counter_valid(kp009_table.closed) is no then
            give back no
        end
        if kp_counter_valid(kp009_table.sigpipes) is no then
            give back no
        end
        give back yes
    end

    to kp_copy_list(kp007d_items)
        if is_list(kp007d_items) is no then
            give back []
        end
        set kp007d_out to []
        for each kp007d_item in kp007d_items
            set kp007d_out to push(kp007d_out, kp007d_item)
        end
        give back kp007d_out
    end

    to kp_completion_exists(kp007e_pipe, kp007e_tid)
        if is_record(kp007e_pipe) is no then
            give back no
        end
        if is_list(kp007e_pipe.completions) is no then
            give back no
        end
        for each kp007e_c in kp007e_pipe.completions
            if is_record(kp007e_c) is yes then
                if kp007e_c.tid is kp007e_tid then
                    give back yes
                end
            end
        end
        give back no
    end

    to kp_pending_tid_exists(kp007f_pipe, kp007f_tid)
        if is_record(kp007f_pipe) is no then
            give back no
        end
        if is_list(kp007f_pipe.read_waiters) is yes then
            for each kp007f_w in kp007f_pipe.read_waiters
                if is_record(kp007f_w) is yes then
                    if kp007f_w.tid is kp007f_tid then
                        give back yes
                    end
                end
            end
        end
        if is_list(kp007f_pipe.write_waiters) is yes then
            for each kp007f_w in kp007f_pipe.write_waiters
                if is_record(kp007f_w) is yes then
                    if kp007f_w.tid is kp007f_tid then
                        give back yes
                    end
                end
            end
        end
        if kp_completion_exists(kp007f_pipe, kp007f_tid) is yes then
            give back yes
        end
        give back no
    end

    to kp_ring_resource_token(kprt_ring)
        if is_record(kprt_ring) is no then
            give back nothing
        end
        if kp_is_integer(kprt_ring.key_epoch) is no or kprt_ring.key_epoch < 1 then
            give back nothing
        end
        if kp_is_integer(kprt_ring.key_id) is no or kprt_ring.key_id < 1 then
            give back nothing
        end
        give back "ring-key:" + to_text(kprt_ring.key_epoch) + ":" + to_text(kprt_ring.key_id)
    end

    to kp_pipe_resource_token(kprt_pipe)
        if is_record(kprt_pipe) is no then
            give back nothing
        end
        if is_record(kprt_pipe.buffer) is no then
            give back nothing
        end
        if kp_is_integer(kprt_pipe.buffer.key_epoch) is no or kprt_pipe.buffer.key_epoch < 1 then
            give back nothing
        end
        if kp_is_integer(kprt_pipe.buffer.key_id) is no or kprt_pipe.buffer.key_id < 1 then
            give back nothing
        end
        give back "pipe-key:" + to_text(kprt_pipe.buffer.key_epoch) + ":" + to_text(kprt_pipe.buffer.key_id)
    end

    to kpipe_ring_new(kp010_capacity)
        if kp_resource_can_acquire_private("rings", 1, 0) is no then
            give back nothing
        end
        set kp010_key to kp_ring_key_acquire_private()
        if is_record(kp010_key) is no then
            give back nothing
        end
        set kp010_rtoken to "ring-key:" + to_text(kp010_key.key_epoch) + ":" + to_text(kp010_key.key_id)
        set kp010_alloc to kp_resource_allocate_private("rings", 1, 0, kp010_rtoken)
        if kp010_alloc is nothing then
            set kp010_key_rel to kp_ring_key_release_private(kp010_key)
            give back nothing
        end
        set kp010_size to kp_clamp_capacity(kp010_capacity)
        set kp010_chunked to no
        set kp010_chunks to []
        if kp010_size > KPIPE_BUF then
            set kp010_chunked to yes
            set kp010_chunk_count to floor((kp010_size + KPIPE_RING_CHUNK - 1) / KPIPE_RING_CHUNK)
            set kp010_chunks to map(enumerate(kp_zero_list(kp010_chunk_count)), to (kp010_pair)
                set kp010_chunk_index to kp010_pair[0]
                set kp010_chunk_len to KPIPE_RING_CHUNK
                if kp010_chunk_index is kp010_chunk_count - 1 then
                    set kp010_chunk_len to kp010_size - kp010_chunk_index * KPIPE_RING_CHUNK
                end
                give back kp_zero_list(kp010_chunk_len)
            end)
        end
        set kp010_buffer to []
        if kp010_chunked is no then
            set kp010_buffer to kp_zero_list(kp010_size)
        end
        set kp010_ring to {
            kind: "kpipe_ring",
            key_handle: kp010_key.key_handle,
            key_epoch: kp010_key.key_epoch,
            key_id: kp010_key.key_id,
            capacity: kp010_size,
            buffer: kp010_buffer,
            trusted_buffer: kp010_buffer,
            auth_buffer: kp010_buffer,
            chunked: kp010_chunked,
            chunk_size: KPIPE_RING_CHUNK,
            chunks: kp010_chunks,
            trusted_chunks: kp010_chunks,
            auth_chunks: kp010_chunks,
            head: 0,
            tail: 0,
            count: 0,
            high_water: 0,
            writes: 0,
            reads: 0,
            bytes_written: 0,
            bytes_read: 0,
            full_count: 0,
            empty_count: 0,
            read_wraps: 0,
            write_wraps: 0,
            sealed: yes,
            digest: "",
            chunk_digests: [],
            seal_auth: "",
            seal: ""
        }
        set kp010_ring to kp_ring_resign(kp010_ring)
        if is_record(kp010_ring) is no then
            set kp010_rel to kp_resource_release_private("rings", kp010_rtoken, 0)
            set kp010_key_rel to kp_ring_key_release_private(kp010_key)
            give back nothing
        end
        give back kp010_ring
    end

    to kpipe_ring_make(kp011_capacity)
        give back kpipe_ring_new(kp011_capacity)
    end

    to kpipe_ring_new_default()
        give back kpipe_ring_new(KPIPE_DEFAULT_CAPACITY)
    end

    to kpipe_ring_destroy(kp011d_ring)
        if is_record(kp011d_ring) is no then
            give back no
        end
        if kp_ring_scalar_valid(kp011d_ring) is no then
            give back no
        end
        set kp011d_entry to kp_ring_key_entry_private(kp011d_ring)
        if is_record(kp011d_entry) is no then
            give back no
        end
        set kp011d_rtoken to kp_ring_resource_token(kp011d_ring)
        if kp011d_rtoken is nothing then
            give back no
        end
        set kp011d_rrel to kp_resource_release_private("rings", kp011d_rtoken, 0)
        set kp011d_krel to kp_ring_key_release_private({
            key_handle: kp011d_ring.key_handle,
            key_epoch: kp011d_ring.key_epoch,
            key_id: kp011d_ring.key_id
        })
        if kp011d_rrel is yes or kp011d_krel is yes then
            give back yes
        end
        give back no
    end

    to kpipe_ring_capacity(kp012_ring)
        if kp_ring_hot_valid_private(kp012_ring) is no then
            give back 0
        end
        give back kp012_ring.capacity
    end

    to kpipe_ring_count(kp013_ring)
        if kp_ring_hot_valid_private(kp013_ring) is no then
            give back 0
        end
        give back kp013_ring.count
    end

    to kpipe_ring_free(kp014_ring)
        if kp_ring_hot_valid_private(kp014_ring) is no then
            give back 0
        end
        give back kp014_ring.capacity - kp014_ring.count
    end

    to kpipe_ring_is_empty(kp015_ring)
        if kp_ring_hot_valid_private(kp015_ring) is no then
            give back no
        end
        if kp015_ring.count is 0 then
            give back yes
        end
        give back no
    end

    to kpipe_ring_is_full(kp016_ring)
        if kp_ring_hot_valid_private(kp016_ring) is no then
            give back no
        end
        if kp016_ring.count >= kp016_ring.capacity then
            give back yes
        end
        give back no
    end

    private to kp_ring_chunk_digest_matches_private(kprm_ring, kprm_index)
        if kprm_index < 0 or kprm_index >= length(kprm_ring.chunk_digests) then
            give back no
        end
        set kprm_chunk to nothing
        if kprm_ring.chunked is no then
            if kprm_index is not 0 then
                give back no
            end
            set kprm_chunk to kprm_ring.buffer
        else
            if kprm_index >= length(kprm_ring.chunks) then
                give back no
            end
            set kprm_chunk to kprm_ring.chunks[kprm_index]
        end
        if is_list(kprm_chunk) is no then
            give back no
        end
        set kprm_entry to kp_ring_key_entry_private(kprm_ring)
        if is_record(kprm_entry) is no then
            give back no
        end
        set kprm_d to kp_ring_chunk_digest_pads_private(kprm_chunk, kprm_index, kprm_entry.ipad, kprm_entry.opad)
        if is_text(kprm_d) is no then
            give back no
        end
        give back kp_ct_equal_text(kprm_d, kprm_ring.chunk_digests[kprm_index])
    end

    private to kp_ring_slots_payload_valid_private(kprm_ring, kprm_start, kprm_count)
        if kprm_count <= 0 then
            give back yes
        end
        if kprm_ring.chunked is no then
            give back kp_ring_chunk_digest_matches_private(kprm_ring, 0)
        end
        set kprm_seen to []
        set kprm_pos to kprm_start mod kprm_ring.capacity
        set kprm_left to kprm_count
        while kprm_left > 0
            set kprm_ci to floor(kprm_pos / kprm_ring.chunk_size)
            if kp_list_has_value(kprm_seen, kprm_ci) is no then
                set kprm_seen to push(kprm_seen, kprm_ci)
                if kp_ring_chunk_digest_matches_private(kprm_ring, kprm_ci) is no then
                    give back no
                end
            end
            set kprm_boundary to (kprm_ci + 1) * kprm_ring.chunk_size
            if kprm_boundary > kprm_ring.capacity then
                set kprm_boundary to kprm_ring.capacity
            end
            set kprm_step to kprm_boundary - kprm_pos
            if kprm_step > kprm_left then
                set kprm_step to kprm_left
            end
            if kprm_step <= 0 then
                give back no
            end
            set kprm_pos to (kprm_pos + kprm_step) mod kprm_ring.capacity
            set kprm_left to kprm_left - kprm_step
        end
        give back yes
    end

    to kp_ring_free_trusted(kp014t_ring)
        if is_record(kp014t_ring) is no then
            give back 0
        end
        if kp_is_integer(kp014t_ring.capacity) is no or kp_is_integer(kp014t_ring.count) is no then
            give back 0
        end
        give back kp014t_ring.capacity - kp014t_ring.count
    end

    to kp_ring_write_at(kp020_ring, kp020_data, kp020_start)
        if is_list(kp020_data) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: 0,
                reason: "bad_data"
            }
        end
        if kp_ring_meta_auth_valid_private(kp020_ring) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: length(kp020_data),
                reason: "invalid_ring"
            }
        end
        if kp_counter_valid(kp020_start) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: length(kp020_data),
                reason: "bad_offset"
            }
        end
        give back kp_ring_write_at_core(kp020_ring, kp020_data, kp020_start)
    end

    to kp_ring_write_at_core(kp020_ring, kp020_data, kp020_start)
        if is_list(kp020_data) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: 0,
                reason: "bad_data"
            }
        end
        if kp_ring_meta_auth_valid_private(kp020_ring) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: length(kp020_data),
                reason: "invalid_ring"
            }
        end
        if kp_counter_valid(kp020_start) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: length(kp020_data),
                reason: "bad_offset"
            }
        end
        set kp020_begin to kp020_start
        if kp020_begin > length(kp020_data) then
            set kp020_begin to length(kp020_data)
        end
        set kp020_total to length(kp020_data) - kp020_begin
        if kp020_total is 0 then
            give back {
                ok: yes,
                ring: kp020_ring,
                written: 0,
                remaining: 0,
                reason: "ok"
            }
        end
        set kp020_free to kp020_ring.capacity - kp020_ring.count
        if kp020_free <= 0 then
            if kp_ring_slots_payload_valid_private(kp020_ring, kp020_ring.tail, 1) is no then
                give back {
                    ok: no,
                    ring: kp020_ring,
                    written: 0,
                    remaining: kp020_total,
                    reason: "invalid_ring"
                }
            end
            set kp020_fail_work to kp020_ring
            set kp020_fail_work.full_count to kp_sat_inc(kp020_fail_work.full_count)
            set kp020_fail_signed to kp_ring_resign_meta_only_private(kp020_fail_work)
            if is_record(kp020_fail_signed) is yes then
                give back {
                    ok: no,
                    ring: kp020_fail_signed,
                    written: 0,
                    remaining: kp020_total,
                    reason: "full"
                }
            end
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: kp020_total,
                reason: "full"
            }
        end
        if length(kp020_data) > KPIPE_MAX_WRITE_BYTES then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: kp020_total,
                reason: "resource_limit"
            }
        end
        set kp020_take to kp020_total
        if kp020_take > kp020_free then
            set kp020_take to kp020_free
        end
        if kp_bytes_valid_range(kp020_data, kp020_begin, kp020_take) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: kp020_total,
                reason: "bad_byte"
            }
        end
        if kp_ring_slots_payload_valid_private(kp020_ring, kp020_ring.tail, kp020_take) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: kp020_total,
                reason: "invalid_ring"
            }
        end
        set kp020_work to kp020_ring
        set kp020_end to kp020_work.tail + kp020_take
        if kp020_work.chunked is no then
            if kp020_end <= kp020_work.capacity then
                set kp020_seg1 to []
                set kp020_index to 0
                while kp020_index < kp020_take
                    set kp020_seg1 to push(kp020_seg1, floor(kp020_data[kp020_begin + kp020_index]) + 0)
                    set kp020_index to kp020_index + 1
                end
                set kp020_work.buffer to chain(chain(take(kp020_work.buffer, kp020_work.tail), kp020_seg1), kp_list_slice_from(kp020_work.buffer, kp020_end))
                set kp020_work.trusted_buffer to kp020_work.buffer
                set kp020_work.auth_buffer to kp020_work.buffer
            else
                set kp020_first_len to kp020_work.capacity - kp020_work.tail
                set kp020_wrap_len to kp020_end - kp020_work.capacity
                set kp020_seg1 to []
                set kp020_index to 0
                while kp020_index < kp020_first_len
                    set kp020_seg1 to push(kp020_seg1, floor(kp020_data[kp020_begin + kp020_index]) + 0)
                    set kp020_index to kp020_index + 1
                end
                set kp020_seg2 to []
                set kp020_index to 0
                while kp020_index < kp020_wrap_len
                    set kp020_seg2 to push(kp020_seg2, floor(kp020_data[kp020_begin + kp020_first_len + kp020_index]) + 0)
                    set kp020_index to kp020_index + 1
                end
                set kp020_mid to take(kp_list_slice_from(kp020_work.buffer, kp020_wrap_len), kp020_work.tail - kp020_wrap_len)
                set kp020_work.buffer to chain(chain(kp020_seg2, kp020_mid), kp020_seg1)
                set kp020_work.trusted_buffer to kp020_work.buffer
                set kp020_work.auth_buffer to kp020_work.buffer
            end
            set kp020_entry to kp_ring_key_entry_private(kp020_work)
            if is_record(kp020_entry) is no then
                give back {
                    ok: no,
                    ring: kp020_ring,
                    written: 0,
                    remaining: kp020_total,
                    reason: "invalid_ring"
                }
            end
            set kp020_chunk_d to kp_ring_chunk_digest_pads_private(kp020_work.buffer, 0, kp020_entry.ipad, kp020_entry.opad)
            if is_text(kp020_chunk_d) is no then
                give back {
                    ok: no,
                    ring: kp020_ring,
                    written: 0,
                    remaining: kp020_total,
                    reason: "invalid_ring"
                }
            end
            set kp020_work.chunk_digests to kp_list_set(kp020_work.chunk_digests, 0, kp020_chunk_d)
        else
            set kp020_entry to kp_ring_key_entry_private(kp020_work)
            if is_record(kp020_entry) is no then
                give back {
                    ok: no,
                    ring: kp020_ring,
                    written: 0,
                    remaining: kp020_total,
                    reason: "invalid_ring"
                }
            end
            set kp020_chunks to kp020_work.chunks
            set kp020_digests to kp020_work.chunk_digests
            set kp020_remaining to kp020_take
            set kp020_offset to 0
            while kp020_remaining > 0
                set kp020_slot to (kp020_work.tail + kp020_offset) mod kp020_work.capacity
                set kp020_chunk_index to floor(kp020_slot / kp020_work.chunk_size)
                set kp020_chunk_start to kp020_chunk_index * kp020_work.chunk_size
                set kp020_old_chunk to kp020_chunks[kp020_chunk_index]
                set kp020_chunk_len to length(kp020_old_chunk)
                set kp020_within to kp020_slot - kp020_chunk_start
                set kp020_seg to kp020_remaining
                if kp020_seg > kp020_chunk_len - kp020_within then
                    set kp020_seg to kp020_chunk_len - kp020_within
                end
                set kp020_seg_list to []
                set kp020_j to 0
                while kp020_j < kp020_seg
                    set kp020_seg_list to push(kp020_seg_list, floor(kp020_data[kp020_begin + kp020_offset + kp020_j]) + 0)
                    set kp020_j to kp020_j + 1
                end
                set kp020_new_chunk to kp020_seg_list
                if kp020_within > 0 then
                    set kp020_new_chunk to chain(take(kp020_old_chunk, kp020_within), kp020_new_chunk)
                end
                set kp020_after to kp020_within + kp020_seg
                if kp020_after < kp020_chunk_len then
                    set kp020_new_chunk to chain(kp020_new_chunk, kp_list_slice_from(kp020_old_chunk, kp020_after))
                end
                set kp020_chunks to kp_list_set(kp020_chunks, kp020_chunk_index, kp020_new_chunk)
                set kp020_new_d to kp_ring_chunk_digest_pads_private(kp020_new_chunk, kp020_chunk_index, kp020_entry.ipad, kp020_entry.opad)
                if is_text(kp020_new_d) is no then
                    give back {
                        ok: no,
                        ring: kp020_ring,
                        written: 0,
                        remaining: kp020_total,
                        reason: "invalid_ring"
                    }
                end
                set kp020_digests to kp_list_set(kp020_digests, kp020_chunk_index, kp020_new_d)
                set kp020_offset to kp020_offset + kp020_seg
                set kp020_remaining to kp020_remaining - kp020_seg
            end
            set kp020_work.chunks to kp020_chunks
            set kp020_work.trusted_chunks to kp020_chunks
            set kp020_work.auth_chunks to kp020_chunks
            set kp020_work.chunk_digests to kp020_digests
        end
        set kp020_next to (kp020_work.tail + kp020_take) mod kp020_work.capacity
        set kp020_work.tail to kp020_next
        if kp020_end >= kp020_work.capacity then
            set kp020_work.write_wraps to kp_sat_inc(kp020_work.write_wraps)
        end
        set kp020_work.count to kp020_work.count + kp020_take
        if kp020_work.count > kp020_work.high_water then
            set kp020_work.high_water to kp020_work.count
        end
        set kp020_work.bytes_written to kp_sat_add(kp020_work.bytes_written, kp020_take)
        set kp020_work.writes to kp_sat_inc(kp020_work.writes)
        set kp020_reason to "ok"
        if kp020_take < kp020_total then
            set kp020_work.full_count to kp_sat_inc(kp020_work.full_count)
            set kp020_reason to "partial"
        end
        set kp020_signed to kp_ring_resign_content_private(kp020_work)
        if is_record(kp020_signed) is no then
            give back {
                ok: no,
                ring: kp020_ring,
                written: 0,
                remaining: kp020_total,
                reason: "auth_failed"
            }
        end
        give back {
            ok: yes,
            ring: kp020_signed,
            written: kp020_take,
            remaining: kp020_total - kp020_take,
            reason: kp020_reason
        }
    end

    to kpipe_ring_write(kp020_ring, kp020_data)
        give back kp_ring_write_at(kp020_ring, kp020_data, 0)
    end

    to kp_ring_slot_raw(kp021r_ring, kp021r_slot)
        if kp_ring_valid(kp021r_ring) is no then
            give back nothing
        end
        if kp_is_integer(kp021r_slot) is no then
            give back nothing
        end
        if kp021r_slot < 0 or kp021r_slot >= kp021r_ring.capacity then
            give back nothing
        end
        if kp021r_ring.chunked is no then
            give back kp021r_ring.buffer[kp021r_slot]
        end
        set kp021r_chunk_index to floor(kp021r_slot / kp021r_ring.chunk_size)
        set kp021r_local to kp021r_slot - kp021r_chunk_index * kp021r_ring.chunk_size
        give back kp021r_ring.chunks[kp021r_chunk_index][kp021r_local]
    end

    to kp_ring_slot_value(kp021_ring, kp021_slot)
        if kp_ring_valid(kp021_ring) is no then
            give back nothing
        end
        if kp_is_integer(kp021_slot) is no then
            give back nothing
        end
        if kp021_slot < 0 or kp021_slot >= kp021_ring.capacity then
            give back nothing
        end
        if kp021_ring.chunked is no then
            give back kp021_ring.buffer[kp021_slot]
        end
        set kp021_chunk_index to floor(kp021_slot / kp021_ring.chunk_size)
        set kp021_local to kp021_slot - kp021_chunk_index * kp021_ring.chunk_size
        if kp021_chunk_index < 0 or kp021_chunk_index >= length(kp021_ring.chunks) then
            give back nothing
        end
        set kp021_chunk to kp021_ring.chunks[kp021_chunk_index]
        if kp021_local < 0 or kp021_local >= length(kp021_chunk) then
            give back nothing
        end
        give back kp021_chunk[kp021_local]
    end

    to kpipe_ring_read(kp021_ring, kp021_count)
        give back kp_ring_read_core(kp021_ring, kp021_count)
    end

    to kp_ring_read_core(kp021_ring, kp021_count)
        if kp_ring_meta_auth_valid_private(kp021_ring) is no then
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: 0,
                reason: "invalid_ring"
            }
        end
        if kp_counter_valid(kp021_count) is no then
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: kp021_ring.count,
                reason: "bad_count"
            }
        end
        if kp021_count > kp021_ring.capacity then
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: kp021_ring.count,
                reason: "bad_count"
            }
        end
        set kp021_want to kp021_count
        if kp021_want is 0 then
            give back {
                ok: yes,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: kp021_ring.count,
                reason: "ok"
            }
        end
        set kp021_take to kp021_want
        if kp021_take > kp021_ring.count then
            set kp021_take to kp021_ring.count
        end
        if kp021_take is 0 then
            set kp021_fail_work to kp021_ring
            set kp021_fail_work.empty_count to kp_sat_inc(kp021_fail_work.empty_count)
            set kp021_fail_signed to kp_ring_resign_meta_only_private(kp021_fail_work)
            if is_record(kp021_fail_signed) is yes then
                give back {
                    ok: no,
                    ring: kp021_fail_signed,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "empty"
                }
            end
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: 0,
                reason: "empty"
            }
        end
        if kp_ring_slots_payload_valid_private(kp021_ring, kp021_ring.head, kp021_take) is no then
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: 0,
                reason: "invalid_ring"
            }
        end
        set kp021_work to kp021_ring
        set kp021_data to []
        set kp021_index to 0
        while kp021_index < kp021_take
            set kp021_slot to (kp021_work.head + kp021_index) mod kp021_work.capacity
            if kp021_work.chunked is no then
                set kp021_value to kp021_work.buffer[kp021_slot]
            else
                set kp021_ci to floor(kp021_slot / kp021_work.chunk_size)
                set kp021_local to kp021_slot - kp021_ci * kp021_work.chunk_size
                set kp021_value to kp021_work.chunks[kp021_ci][kp021_local]
            end
            set kp021_data to push(kp021_data, kp021_value)
            set kp021_index to kp021_index + 1
        end
        set kp021_wrap to kp021_work.head + kp021_take
        set kp021_work.head to kp021_wrap mod kp021_work.capacity
        if kp021_wrap >= kp021_work.capacity then
            set kp021_work.read_wraps to kp_sat_inc(kp021_work.read_wraps)
        end
        set kp021_work.count to kp021_work.count - kp021_take
        set kp021_work.bytes_read to kp_sat_add(kp021_work.bytes_read, kp021_take)
        set kp021_work.reads to kp_sat_inc(kp021_work.reads)
        set kp021_signed to kp_ring_resign_meta_only_private(kp021_work)
        if is_record(kp021_signed) is no then
            give back {
                ok: no,
                ring: kp021_ring,
                data: [],
                count: 0,
                remaining: kp021_ring.count,
                reason: "auth_failed"
            }
        end
        give back {
            ok: yes,
            ring: kp021_signed,
            data: kp021_data,
            count: kp021_take,
            remaining: kp021_signed.count,
            reason: "ok"
        }
    end

    to kpipe_ring_peek(kp022_ring, kp022_count)
        give back kp_ring_peek_core(kp022_ring, kp022_count)
    end

    to kp_ring_peek_core(kp022_ring, kp022_count)
        if kp_ring_meta_auth_valid_private(kp022_ring) is no then
            give back {
                ok: no,
                ring: kp022_ring,
                data: [],
                count: 0,
                remaining: 0,
                reason: "invalid_ring"
            }
        end
        if kp_counter_valid(kp022_count) is no then
            give back {
                ok: no,
                ring: kp022_ring,
                data: [],
                count: 0,
                remaining: kp022_ring.count,
                reason: "bad_count"
            }
        end
        set kp022_want to kp022_count
        set kp022_take to kp022_want
        if kp022_take > kp022_ring.count then
            set kp022_take to kp022_ring.count
        end
        if kp022_take > 0 then
            if kp_ring_slots_payload_valid_private(kp022_ring, kp022_ring.head, kp022_take) is no then
                give back {
                    ok: no,
                    ring: kp022_ring,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "invalid_ring"
                }
            end
        end
        set kp022_data to []
        set kp022_index to 0
        while kp022_index < kp022_take
            set kp022_slot to (kp022_ring.head + kp022_index) mod kp022_ring.capacity
            if kp022_ring.chunked is no then
                set kp022_value to kp022_ring.buffer[kp022_slot]
            else
                set kp022_ci to floor(kp022_slot / kp022_ring.chunk_size)
                set kp022_local to kp022_slot - kp022_ci * kp022_ring.chunk_size
                set kp022_value to kp022_ring.chunks[kp022_ci][kp022_local]
            end
            set kp022_data to push(kp022_data, kp022_value)
            set kp022_index to kp022_index + 1
        end
        give back {
            ok: yes,
            ring: kp022_ring,
            data: kp022_data,
            count: kp022_take,
            remaining: kp022_ring.count,
            reason: "ok"
        }
    end

    to kpipe_ring_to_list(kp023_ring)
        if kp_ring_meta_auth_valid_private(kp023_ring) is no then
            give back []
        end
        set kp023_peeked to kp_ring_peek_core(kp023_ring, kp023_ring.count)
        give back kp023_peeked.data
    end

    to kpipe_ring_clear(kp024_ring)
        if kp_ring_valid(kp024_ring) is no then
            give back kp024_ring
        end
        give back kp_ring_clear_core(kp024_ring)
    end

    to kp_ring_clear_core(kp024_ring)
        if kp_ring_meta_auth_valid_private(kp024_ring) is no then
            give back kp024_ring
        end
        set kp024_work to kp024_ring
        if kp024_work.chunked is no then
            set kp024_work.buffer to kp_zero_list(kp024_work.capacity)
            set kp024_work.trusted_buffer to kp024_work.buffer
            set kp024_work.auth_buffer to kp024_work.buffer
        else
            set kp024_work.buffer to []
            set kp024_work.trusted_buffer to kp024_work.buffer
            set kp024_work.auth_buffer to kp024_work.buffer
            set kp024_work.chunks to map(enumerate(kp024_work.chunks), to (kp024_pair)
                give back kp_zero_list(length(kp024_pair[1]))
            end)
            set kp024_work.trusted_chunks to kp024_work.chunks
            set kp024_work.auth_chunks to kp024_work.chunks
        end
        set kp024_work.head to 0
        set kp024_work.tail to 0
        set kp024_work.count to 0
        set kp024_signed to kp_ring_resign(kp024_work)
        if is_record(kp024_signed) is no then
            give back kp024_ring
        end
        give back kp024_signed
    end

    to kpipe_ring_write_byte(kp025_ring, kp025_byte)
        give back kpipe_ring_write(kp025_ring, [kp025_byte])
    end

    to kpipe_ring_read_byte(kp026_ring)
        set kp026_result to kpipe_ring_read(kp026_ring, 1)
        set kp026_byte to nothing
        if kp026_result.count is 1 then
            set kp026_byte to kp026_result.data[0]
        end
        give back {
            ok: kp026_result.ok,
            ring: kp026_result.ring,
            byte: kp026_byte,
            reason: kp026_result.reason
        }
    end

    to kpipe_new(kp030_capacity)
        if kp_resource_can_acquire_private("rings", 1, 0) is no then
            give back nothing
        end
        if kp_resource_can_acquire_private("pipes", 1, 0) is no then
            give back nothing
        end
        set kp030_size to kp_clamp_capacity(kp030_capacity)
        set kp030_ring to kpipe_ring_new(kp030_size)
        if is_record(kp030_ring) is no then
            give back nothing
        end
        set kp030_ptoken to "pipe-key:" + to_text(kp030_ring.key_epoch) + ":" + to_text(kp030_ring.key_id)
        set kp030_alloc to kp_resource_allocate_private("pipes", 1, 0, kp030_ptoken)
        if kp030_alloc is nothing then
            set kp030_rtoken to kp_ring_resource_token(kp030_ring)
            set kp030_rel to kp_resource_release_private("rings", kp030_rtoken, 0)
            set kp030_key_rel to kp_ring_key_release_private({key_handle: kp030_ring.key_handle, key_epoch: kp030_ring.key_epoch, key_id: kp030_ring.key_id})
            give back nothing
        end
        give back {
            kind: "kpipe",
            capacity: kp030_size,
            buffer: kp030_ring,
            read_fd: 0,
            write_fd: 1,
            read_open: yes,
            write_open: yes,
            closed: no,
            state: "open",
            close_reason: "",
            read_waiters: [],
            write_waiters: [],
            completions: [],
            completion_tokens: [],
            completions_dropped: 0,
            reads: 0,
            writes: 0,
            bytes_read: 0,
            bytes_written: 0,
            eofs: 0,
            epipes: 0,
            blocked_reads: 0,
            blocked_writes: 0,
            woken_readers: 0,
            woken_writers: 0,
            atomic_writes: 0,
            partial_writes: 0,
            sigpipe_pending: 0,
            last_reason: ""
        }
    end

    to kpipe_make(kp031_capacity)
        give back kpipe_new(kp031_capacity)
    end

    to kpipe_new_with_fds(kp032_capacity, kp032_read_fd, kp032_write_fd)
        set kp032_pipe to kpipe_new(kp032_capacity)
        if is_record(kp032_pipe) is no then
            give back nothing
        end
        if kp_is_integer(kp032_read_fd) is yes and kp_is_integer(kp032_write_fd) is yes then
            if kp032_read_fd >= 0 and kp032_read_fd <= KPIPE_FD_MAX and kp032_write_fd >= 0 and kp032_write_fd <= KPIPE_FD_MAX and kp032_read_fd is not kp032_write_fd then
                set kp032_pipe.read_fd to kp032_read_fd
                set kp032_pipe.write_fd to kp032_write_fd
                give back kp032_pipe
            end
        end
        set kp032_pipe.read_fd to KPIPE_FD_INVALID
        set kp032_pipe.write_fd to KPIPE_FD_INVALID
        set kp032_pipe.read_open to no
        set kp032_pipe.write_open to no
        set kp032_pipe.closed to yes
        set kp032_ptoken to kp_pipe_resource_token(kp032_pipe)
        set kp032_rtoken to kp_ring_resource_token(kp032_pipe.buffer)
        set kp032_prel to kp_resource_release_private("pipes", kp032_ptoken, 0)
        set kp032_rrel to kp_resource_release_private("rings", kp032_rtoken, 0)
        set kp032_krel to kp_pipe_key_release_private(kp032_pipe)
        give back kp032_pipe
    end

    to kpipe_capacity(kp033_pipe)
        if kp_pipe_valid(kp033_pipe) is no then
            give back 0
        end
        give back kp033_pipe.capacity
    end

    to kpipe_buffered(kp034_pipe)
        if kp_pipe_valid(kp034_pipe) is no then
            give back 0
        end
        give back kp034_pipe.buffer.count
    end

    to kpipe_free(kp035_pipe)
        if kp_pipe_valid(kp035_pipe) is no then
            give back 0
        end
        give back kpipe_ring_free(kp035_pipe.buffer)
    end

    to kpipe_is_empty(kp036_pipe)
        if kp_pipe_valid(kp036_pipe) is no then
            give back no
        end
        give back kpipe_ring_is_empty(kp036_pipe.buffer)
    end

    to kpipe_is_full(kp037_pipe)
        if kp_pipe_valid(kp037_pipe) is no then
            give back no
        end
        give back kpipe_ring_is_full(kp037_pipe.buffer)
    end

    to kpipe_read_open(kp038_pipe)
        if kp_pipe_valid(kp038_pipe) is no then
            give back no
        end
        give back kp038_pipe.read_open
    end

    to kpipe_write_open(kp039_pipe)
        if kp_pipe_valid(kp039_pipe) is no then
            give back no
        end
        give back kp039_pipe.write_open
    end

    to kpipe_is_closed(kp040_pipe)
        if kp_pipe_valid(kp040_pipe) is no then
            give back no
        end
        give back kp040_pipe.closed
    end

    to kpipe_read_waiters(kp041_pipe)
        if kp_pipe_valid(kp041_pipe) is no then
            give back 0
        end
        give back length(kp041_pipe.read_waiters)
    end

    to kpipe_write_waiters(kp042_pipe)
        if kp_pipe_valid(kp042_pipe) is no then
            give back 0
        end
        give back length(kp042_pipe.write_waiters)
    end

    to kpipe_completion_count(kp043_pipe)
        if kp_pipe_valid(kp043_pipe) is no then
            give back 0
        end
        give back length(kp043_pipe.completions)
    end

    to kp_empty_stats()
        give back {
            capacity: 0,
            buffered: 0,
            reads: 0,
            writes: 0,
            bytes_read: 0,
            bytes_written: 0,
            eofs: 0,
            epipes: 0,
            blocked_reads: 0,
            blocked_writes: 0,
            woken_readers: 0,
            woken_writers: 0,
            read_waiters: 0,
            write_waiters: 0,
            completions: 0,
            completions_dropped: 0,
            atomic_writes: 0,
            partial_writes: 0,
            sigpipe_pending: 0,
            high_water: 0,
            read_wraps: 0,
            write_wraps: 0
        }
    end

    to kpipe_stats(kp044_pipe)
        if kp_pipe_valid(kp044_pipe) is no then
            give back kp_empty_stats()
        end
        give back {
            capacity: kp044_pipe.capacity,
            buffered: kp044_pipe.buffer.count,
            reads: kp044_pipe.reads,
            writes: kp044_pipe.writes,
            bytes_read: kp044_pipe.bytes_read,
            bytes_written: kp044_pipe.bytes_written,
            eofs: kp044_pipe.eofs,
            epipes: kp044_pipe.epipes,
            blocked_reads: kp044_pipe.blocked_reads,
            blocked_writes: kp044_pipe.blocked_writes,
            woken_readers: kp044_pipe.woken_readers,
            woken_writers: kp044_pipe.woken_writers,
            read_waiters: length(kp044_pipe.read_waiters),
            write_waiters: length(kp044_pipe.write_waiters),
            completions: length(kp044_pipe.completions),
            completions_dropped: kp044_pipe.completions_dropped,
            atomic_writes: kp044_pipe.atomic_writes,
            partial_writes: kp044_pipe.partial_writes,
            sigpipe_pending: kp044_pipe.sigpipe_pending,
            high_water: kp044_pipe.buffer.high_water,
            read_wraps: kp044_pipe.buffer.read_wraps,
            write_wraps: kp044_pipe.buffer.write_wraps
        }
    end

    to kp_completions_full(kp045_pipe)
        if kp_pipe_valid(kp045_pipe) is no then
            give back yes
        end
        if length(kp045_pipe.completions) >= KPIPE_MAX_COMPLETIONS then
            give back yes
        end
        give back no
    end

    to kp_pipe_completion_bytes(kp045e_pipe)
        if is_record(kp045e_pipe) is no then
            give back 0
        end
        if is_list(kp045e_pipe.completions) is no then
            give back 0
        end
        set kp045e_total to 0
        for each kp045e_completion in kp045e_pipe.completions
            if is_record(kp045e_completion) is yes then
                if is_list(kp045e_completion.data) is yes then
                    set kp045e_total to kp045e_total + length(kp045e_completion.data)
                end
            end
        end
        give back kp045e_total
    end

    to kp_pipe_waiter_bytes(kp045f_pipe)
        if is_record(kp045f_pipe) is no then
            give back 0
        end
        if is_list(kp045f_pipe.write_waiters) is no then
            give back 0
        end
        set kp045f_total to 0
        for each kp045f_waiter in kp045f_pipe.write_waiters
            if is_record(kp045f_waiter) is yes then
                if is_list(kp045f_waiter.data) is yes then
                    set kp045f_total to kp045f_total + length(kp045f_waiter.data)
                end
            end
        end
        give back kp045f_total
    end

    to kp_pipe_queued_bytes(kp045g_pipe)
        give back kp_pipe_completion_bytes(kp045g_pipe) + kp_pipe_waiter_bytes(kp045g_pipe)
    end

    to kp_completion_fits(kp045h_pipe, kp045h_completion)
        if is_record(kp045h_pipe) is no then
            give back no
        end
        if is_list(kp045h_pipe.completions) is no then
            give back no
        end
        if is_list(kp045h_pipe.write_waiters) is no then
            give back no
        end
        if kp_completion_valid(kp045h_completion) is no then
            give back no
        end
        if kp_completion_exists(kp045h_pipe, kp045h_completion.tid) is yes then
            give back no
        end
        if length(kp045h_pipe.completions) >= KPIPE_MAX_COMPLETIONS then
            give back no
        end
        set kp045h_extra to kp_completion_data_len(kp045h_completion)
        if kp_pipe_completion_bytes(kp045h_pipe) + kp045h_extra > KPIPE_MAX_COMPLETION_BYTES then
            give back no
        end
        if kp_pipe_queued_bytes(kp045h_pipe) + kp045h_extra > KPIPE_MAX_QUEUED_BYTES then
            give back no
        end
        if kp_resource_can_acquire_private("completions", 1, kp045h_extra) is no then
            give back no
        end
        give back yes
    end

    to kp_completion_fits_replacing(kp045r_pipe, kp045r_completion, kp045r_replaced)
        if is_record(kp045r_pipe) is no then
            give back no
        end
        if is_list(kp045r_pipe.completions) is no then
            give back no
        end
        if is_list(kp045r_pipe.write_waiters) is no then
            give back no
        end
        if kp_completion_valid(kp045r_completion) is no then
            give back no
        end
        if kp_completion_exists(kp045r_pipe, kp045r_completion.tid) is yes then
            give back no
        end
        if length(kp045r_pipe.completions) >= KPIPE_MAX_COMPLETIONS then
            give back no
        end
        set kp045r_extra to kp_completion_data_len(kp045r_completion)
        if kp_pipe_completion_bytes(kp045r_pipe) + kp045r_extra > KPIPE_MAX_COMPLETION_BYTES then
            give back no
        end
        set kp045r_queued to kp_pipe_queued_bytes(kp045r_pipe)
        set kp045r_drop to 0
        if kp_is_integer(kp045r_replaced) is yes and kp045r_replaced > 0 then
            set kp045r_drop to kp045r_replaced
        end
        if kp045r_drop > kp045r_queued then
            set kp045r_queued to 0
        else
            set kp045r_queued to kp045r_queued - kp045r_drop
        end
        if kp045r_queued + kp045r_extra > KPIPE_MAX_QUEUED_BYTES then
            give back no
        end
        if kp_resource_can_acquire_private("completions", 1, kp045r_extra - kp045r_drop) is no then
            give back no
        end
        give back yes
    end

    to kpipe_add_completion(kp045_pipe, kp045_completion)
        if kp_pipe_valid(kp045_pipe) is no then
            give back kp045_pipe
        end
        give back kp_pipe_add_completion_core(kp045_pipe, kp045_completion)
    end

    to kp_pipe_copy(kpcp_pipe)
        if is_record(kpcp_pipe) is no then
            give back kpcp_pipe
        end
        give back {
            kind: kpcp_pipe.kind,
            capacity: kpcp_pipe.capacity,
            buffer: kpcp_pipe.buffer,
            read_fd: kpcp_pipe.read_fd,
            write_fd: kpcp_pipe.write_fd,
            read_open: kpcp_pipe.read_open,
            write_open: kpcp_pipe.write_open,
            closed: kpcp_pipe.closed,
            state: kpcp_pipe.state,
            close_reason: kpcp_pipe.close_reason,
            read_waiters: kpcp_pipe.read_waiters,
            write_waiters: kpcp_pipe.write_waiters,
            completions: kpcp_pipe.completions,
            completion_tokens: kpcp_pipe.completion_tokens,
            completions_dropped: kpcp_pipe.completions_dropped,
            reads: kpcp_pipe.reads,
            writes: kpcp_pipe.writes,
            bytes_read: kpcp_pipe.bytes_read,
            bytes_written: kpcp_pipe.bytes_written,
            eofs: kpcp_pipe.eofs,
            epipes: kpcp_pipe.epipes,
            blocked_reads: kpcp_pipe.blocked_reads,
            blocked_writes: kpcp_pipe.blocked_writes,
            woken_readers: kpcp_pipe.woken_readers,
            woken_writers: kpcp_pipe.woken_writers,
            atomic_writes: kpcp_pipe.atomic_writes,
            partial_writes: kpcp_pipe.partial_writes,
            sigpipe_pending: kpcp_pipe.sigpipe_pending,
            last_reason: kpcp_pipe.last_reason
        }
    end

    to kp_table_copy(kpct_table)
        if is_record(kpct_table) is no then
            give back kpct_table
        end
        set kpct_retired to []
        if is_list(kpct_table.retired) is yes then
            for each kpct_ret in kpct_table.retired
                if is_record(kpct_ret) is yes then
                    set kpct_retired to push(kpct_retired, {
                        read_fd: kpct_ret.read_fd,
                        write_fd: kpct_ret.write_fd,
                        pipe: kpct_ret.pipe
                    })
                else
                    set kpct_retired to push(kpct_retired, kpct_ret)
                end
            end
        end
        give back {
            kind: kpct_table.kind,
            capacity: kpct_table.capacity,
            pipes: kp_copy_list(kpct_table.pipes),
            free_read_fds: kp_copy_list(kpct_table.free_read_fds),
            free_write_fds: kp_copy_list(kpct_table.free_write_fds),
            retired: kpct_retired,
            next_fd: kpct_table.next_fd,
            created: kpct_table.created,
            closed: kpct_table.closed,
            sigpipes: kpct_table.sigpipes
        }
    end

    to kp_pipe_add_completion_core(kp045_pipe, kp045_completion)
        set kp045_work to kp_pipe_copy(kp045_pipe)
        if is_record(kp045_work) is no then
            give back kp045_pipe
        end
        if kp_completion_valid(kp045_completion) is no then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            set kp045_work.last_reason to "bad_completion"
            give back kp045_work
        end
        if kp_completion_exists(kp045_work, kp045_completion.tid) is yes then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            give back kp045_work
        end
        if kp_completions_full(kp045_work) is yes then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            give back kp045_work
        end
        set kp045_extra to kp_completion_data_len(kp045_completion)
        if kp_pipe_completion_bytes(kp045_work) + kp045_extra > KPIPE_MAX_COMPLETION_BYTES then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            give back kp045_work
        end
        if kp_pipe_queued_bytes(kp045_work) + kp045_extra > KPIPE_MAX_QUEUED_BYTES then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            give back kp045_work
        end
        set kp045_ctoken to kp_resource_allocate_private("completions", 1, kp045_extra, nothing)
        if kp045_ctoken is nothing then
            set kp045_work.completions_dropped to kp_sat_inc(kp045_work.completions_dropped)
            set kp045_work.last_reason to "resource_limit"
            give back kp045_work
        end
        set kp045_tokens to kp045_work.completion_tokens
        while length(kp045_tokens) < length(kp045_work.completions)
            set kp045_tokens to push(kp045_tokens, nothing)
        end
        set kp045_tokens to push(kp045_tokens, kp045_ctoken)
        set kp045_work.completion_tokens to kp045_tokens
        set kp045_work.completions to push(kp045_work.completions, kp_completion_copy(kp045_completion))
        give back kp045_work
    end

    to kp_waiter_data_len(kp049d_waiter)
        if is_record(kp049d_waiter) is no then
            give back 0
        end
        if is_list(kp049d_waiter.data) is no then
            give back 0
        end
        give back length(kp049d_waiter.data)
    end

    to kp_waiter_offset(kp049e_waiter)
        set kp049e_len to kp_waiter_data_len(kp049e_waiter)
        if is_record(kp049e_waiter) is no then
            give back 0
        end
        if kp_is_integer(kp049e_waiter.offset) is no then
            give back 0
        end
        if kp049e_waiter.offset < 0 then
            give back 0
        end
        if kp049e_waiter.offset > kp049e_len then
            give back kp049e_len
        end
        give back floor(kp049e_waiter.offset)
    end

    to kp_waiter_written(kp049f_waiter)
        set kp049f_len to kp_waiter_data_len(kp049f_waiter)
        if is_record(kp049f_waiter) is no then
            give back 0
        end
        if kp_is_integer(kp049f_waiter.written) is no then
            give back 0
        end
        if kp049f_waiter.written < 0 then
            give back 0
        end
        if kp049f_waiter.written > kp049f_len then
            give back kp049f_len
        end
        give back floor(kp049f_waiter.written)
    end

    to kp_waiter_remaining(kp049g_waiter)
        set kp049g_len to kp_waiter_data_len(kp049g_waiter)
        set kp049g_off to kp_waiter_offset(kp049g_waiter)
        if kp049g_off >= kp049g_len then
            give back 0
        end
        give back kp049g_len - kp049g_off
    end

    to kpipe_service_readers(kp050_pipe)
        if kp_pipe_valid(kp050_pipe) is no then
            give back kp050_pipe
        end
        set kp050_pipe to kp_pipe_copy(kp050_pipe)
        give back kp_pipe_service_readers_core(kp050_pipe)
    end

    to kp_pipe_service_readers_core(kp050_pipe)
        if is_record(kp050_pipe) is no then
            give back nothing
        end
        set kp050_progress to yes
        while kp050_progress is yes and length(kp050_pipe.read_waiters) > 0 and kp050_pipe.buffer.count > 0
            set kp050_progress to no
            if kp_completions_full(kp050_pipe) is yes then
                set kp050_progress to no
            else
                set kp050_waiter to kp050_pipe.read_waiters[0]
                if is_record(kp050_waiter) is no then
                    set kp050_pipe.read_waiters to kp_list_remove_at(kp050_pipe.read_waiters, 0)
                    set kp050_pipe_wrel to kp_waiter_release_private(kp050_waiter, 0)
                    set kp050_pipe.last_reason to "bad_waiter"
                    set kp050_progress to yes
                else if kp_valid_tid(kp050_waiter.tid) is no then
                    set kp050_pipe.read_waiters to kp_list_remove_at(kp050_pipe.read_waiters, 0)
                    set kp050_pipe_wrel to kp_waiter_release_private(kp050_waiter, 0)
                    set kp050_pipe.last_reason to "bad_waiter"
                    set kp050_progress to yes
                else if kp_completion_exists(kp050_pipe, kp050_waiter.tid) is yes then
                    set kp050_pipe.read_waiters to kp_list_remove_at(kp050_pipe.read_waiters, 0)
                    set kp050_pipe_wrel to kp_waiter_release_private(kp050_waiter, 0)
                    set kp050_pipe.last_reason to "bad_waiter"
                    set kp050_progress to yes
                else
                    set kp050_want to kp_ensure_count(kp050_waiter.count)
                    set kp050_preview to kp_ring_peek_core(kp050_pipe.buffer, kp050_want)
                    if kp050_preview.ok is no then
                        set kp050_progress to no
                    else
                        set kp050_planned to {
                            tid: kp050_waiter.tid,
                            kind: READ_END,
                            ok: yes,
                            data: kp050_preview.data,
                            count: kp050_preview.count,
                            remaining: kp050_preview.remaining,
                            eof: no,
                            reason: "ok"
                        }
                        if kp_completion_fits(kp050_pipe, kp050_planned) is no then
                            set kp050_progress to no
                        else
                            set kp050_old_waiters to kp050_pipe.read_waiters
                            set kp050_old_buffer to kp050_pipe.buffer
                            set kp050_old_reads to kp050_pipe.reads
                            set kp050_old_bytes_read to kp050_pipe.bytes_read
                            set kp050_old_woken_readers to kp050_pipe.woken_readers
                            set kp050_old_last_reason to kp050_pipe.last_reason
                            set kp050_old_dropped to kp050_pipe.completions_dropped
                            set kp050_before_completions to length(kp050_pipe.completions)
                            set kp050_pipe.read_waiters to kp_list_remove_at(kp050_pipe.read_waiters, 0)
                            set kp050_result to kp_ring_read_core(kp050_pipe.buffer, kp050_want)
                            if kp050_result.ok is no and (kp050_result.reason is "invalid_ring" or kp050_result.reason is "auth_failed") then
                                set kp050_pipe.read_waiters to kp050_old_waiters
                                set kp050_pipe.buffer to kp050_old_buffer
                                set kp050_pipe.reads to kp050_old_reads
                                set kp050_pipe.bytes_read to kp050_old_bytes_read
                                set kp050_pipe.woken_readers to kp050_old_woken_readers
                                set kp050_pipe.last_reason to kp050_result.reason
                                set kp050_pipe.completions_dropped to kp050_old_dropped
                                set kp050_progress to no
                            else
                            set kp050_pipe.buffer to kp050_result.ring
                            if kp050_result.count > 0 then
                                set kp050_pipe.reads to kp_sat_inc(kp050_pipe.reads)
                                set kp050_pipe.bytes_read to kp_sat_add(kp050_pipe.bytes_read, kp050_result.count)
                                set kp050_pipe.woken_readers to kp_sat_inc(kp050_pipe.woken_readers)
                            end
                            set kp050_pipe.last_reason to "ok"
                            set kp050_pipe to kp_pipe_add_completion_core(kp050_pipe, {
                                tid: kp050_waiter.tid,
                                kind: READ_END,
                                ok: yes,
                                data: kp050_result.data,
                                count: kp050_result.count,
                                remaining: kp050_result.remaining,
                                eof: no,
                                reason: "ok"
                            })
                            if length(kp050_pipe.completions) > kp050_before_completions then
                                set kp050_pipe_wrel to kp_waiter_release_private(kp050_waiter, 0)
                                set kp050_progress to yes
                            else
                                set kp050_pipe.read_waiters to kp050_old_waiters
                                set kp050_pipe.buffer to kp050_old_buffer
                                set kp050_pipe.reads to kp050_old_reads
                                set kp050_pipe.bytes_read to kp050_old_bytes_read
                                set kp050_pipe.woken_readers to kp050_old_woken_readers
                                set kp050_pipe.last_reason to kp050_old_last_reason
                                set kp050_pipe.completions_dropped to kp050_old_dropped
                                set kp050_progress to no
                            end
                            end
                        end
                    end
                end
            end
        end
        give back kp050_pipe
    end

    to kpipe_service_writers(kp051_pipe)
        if kp_pipe_valid(kp051_pipe) is no then
            give back kp051_pipe
        end
        set kp051_pipe to kp_pipe_copy(kp051_pipe)
        give back kp_pipe_service_writers_core(kp051_pipe)
    end

    to kp_pipe_service_writers_core(kp051_pipe)
        if is_record(kp051_pipe) is no then
            give back nothing
        end
        set kp051_progress to yes
        while kp051_progress is yes and length(kp051_pipe.write_waiters) > 0
            set kp051_progress to no
            if kp_completions_full(kp051_pipe) is yes then
                set kp051_progress to no
            else
                set kp051_waiter to kp051_pipe.write_waiters[0]
                if is_record(kp051_waiter) is no then
                    set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                    set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                    set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                    set kp051_pipe.last_reason to "bad_waiter"
                    set kp051_progress to yes
                else if kp_valid_tid(kp051_waiter.tid) is no then
                    set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                    set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                    set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                    set kp051_pipe.last_reason to "bad_waiter"
                    set kp051_progress to yes
                else if kp_completion_exists(kp051_pipe, kp051_waiter.tid) is yes then
                    set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                    set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                    set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                    set kp051_pipe.last_reason to "bad_waiter"
                    set kp051_progress to yes
                else if is_list(kp051_waiter.data) is no then
                    set kp051_planned to {
                        tid: kp051_waiter.tid,
                        kind: WRITE_END,
                        ok: no,
                        written: kp_waiter_written(kp051_waiter),
                        remaining: 0,
                        reason: "bad_waiter",
                        signal: 0
                    }
                    if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is yes then
                        set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                        set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                        set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                        set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                        set kp051_pipe.last_reason to "bad_waiter"
                        set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, kp051_planned)
                        set kp051_progress to yes
                    end
                else if length(kp051_waiter.data) > KPIPE_MAX_WAITER_BYTES then
                    set kp051_planned to {
                        tid: kp051_waiter.tid,
                        kind: WRITE_END,
                        ok: no,
                        written: kp_waiter_written(kp051_waiter),
                        remaining: kp_waiter_remaining(kp051_waiter),
                        reason: "bad_waiter",
                        signal: 0
                    }
                    if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is yes then
                        set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                        set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                        set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                        set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                        set kp051_pipe.last_reason to "bad_waiter"
                        set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, kp051_planned)
                        set kp051_progress to yes
                    end
                else
                    set kp051_data to kp051_waiter.data
                    set kp051_offset to kp_waiter_offset(kp051_waiter)
                    set kp051_written to kp_waiter_written(kp051_waiter)
                    set kp051_total to length(kp051_data) - kp051_offset
                    set kp051_byte_failed to no
                    if kp051_waiter.validated is not yes then
                        if kp_bytes_valid_range(kp051_data, kp051_offset, kp051_total) is no then
                            set kp051_planned to {
                                tid: kp051_waiter.tid,
                                kind: WRITE_END,
                                ok: no,
                                written: kp051_written,
                                remaining: kp051_total,
                                reason: "bad_byte",
                                signal: 0
                            }
                            if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is yes then
                                set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                                set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                                set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                                set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                                set kp051_pipe.last_reason to "bad_byte"
                                set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, kp051_planned)
                                set kp051_byte_failed to yes
                                set kp051_progress to yes
                            end
                        end
                    end
                    if kp051_byte_failed is no then
                    set kp051_limit to KPIPE_BUF
                    if kp051_pipe.capacity < kp051_limit then
                        set kp051_limit to kp051_pipe.capacity
                    end
                    if kp051_total is 0 then
                        set kp051_planned to {
                            tid: kp051_waiter.tid,
                            kind: WRITE_END,
                            ok: yes,
                            written: kp051_written,
                            remaining: 0,
                            reason: "ok",
                            signal: 0
                        }
                        if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is yes then
                            set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                            set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                            set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                            set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                            set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, kp051_planned)
                            set kp051_progress to yes
                        end
                    else if kp051_total <= kp051_limit and kp051_total > kp_ring_free_trusted(kp051_pipe.buffer) then
                        set kp051_progress to no
                    else if kp_ring_free_trusted(kp051_pipe.buffer) <= 0 then
                        set kp051_progress to no
                    else
                        set kp051_chunk_len to kp051_total
                        set kp051_free_now to kp_ring_free_trusted(kp051_pipe.buffer)
                        if kp051_chunk_len > kp051_free_now then
                            set kp051_chunk_len to kp051_free_now
                        end
                        set kp051_will_complete to no
                        if kp051_offset + kp051_chunk_len >= length(kp051_data) then
                            set kp051_will_complete to yes
                        end
                        set kp051_can_write to yes
                        if kp051_will_complete is yes then
                            set kp051_planned to {
                                tid: kp051_waiter.tid,
                                kind: WRITE_END,
                                ok: yes,
                                written: kp051_written + kp051_chunk_len,
                                remaining: 0,
                                reason: "ok",
                                signal: 0
                            }
                            if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is no then
                                set kp051_can_write to no
                                set kp051_progress to no
                            end
                        end
                        if kp051_can_write is yes then
                            set kp051_result to kp_ring_write_at_core(kp051_pipe.buffer, kp051_data, kp051_offset)
                            if kp051_result.ok is no and (kp051_result.reason is "invalid_ring" or kp051_result.reason is "auth_failed") then
                                set kp051_pipe.last_reason to kp051_result.reason
                                set kp051_progress to no
                            else if kp051_result.reason is "bad_byte" then
                                set kp051_planned to {
                                    tid: kp051_waiter.tid,
                                    kind: WRITE_END,
                                    ok: no,
                                    written: kp051_written,
                                    remaining: kp051_total,
                                    reason: "bad_byte",
                                    signal: 0
                                }
                                if kp_completion_fits_replacing(kp051_pipe, kp051_planned, kp_waiter_data_len(kp051_waiter)) is yes then
                                    set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                                    set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                                    set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                                    set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                                    set kp051_pipe.last_reason to "bad_byte"
                                    set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, kp051_planned)
                                    set kp051_progress to yes
                                end
                            else
                                set kp051_pipe.buffer to kp051_result.ring
                                if kp051_result.written > 0 then
                                    set kp051_pipe.writes to kp_sat_inc(kp051_pipe.writes)
                                    set kp051_pipe.bytes_written to kp_sat_add(kp051_pipe.bytes_written, kp051_result.written)
                                    if kp051_total <= kp051_limit then
                                        set kp051_pipe.atomic_writes to kp_sat_inc(kp051_pipe.atomic_writes)
                                    else if kp051_result.written < kp051_total then
                                        set kp051_pipe.partial_writes to kp_sat_inc(kp051_pipe.partial_writes)
                                    end
                                end
                                set kp051_new_written to kp051_written + kp051_result.written
                                if kp051_offset + kp051_result.written >= length(kp051_data) then
                                    set kp051_pipe_wdlen to kp_waiter_data_len(kp051_pipe.write_waiters[0])
                                    set kp051_pipe.write_waiters to kp_list_remove_at(kp051_pipe.write_waiters, 0)
                                    set kp051_pipe_wrel to kp_waiter_release_private(kp051_waiter, kp051_pipe_wdlen)
                                    set kp051_pipe.woken_writers to kp_sat_inc(kp051_pipe.woken_writers)
                                    set kp051_pipe.last_reason to "ok"
                                    set kp051_pipe to kp_pipe_add_completion_core(kp051_pipe, {
                                        tid: kp051_waiter.tid,
                                        kind: WRITE_END,
                                        ok: yes,
                                        written: kp051_new_written,
                                        remaining: 0,
                                        reason: "ok",
                                        signal: 0
                                    })
                                    set kp051_progress to yes
                                else
                                    set kp051_normalized to {
                                        tid: kp051_waiter.tid,
                                        data: kp051_data,
                                        written: kp051_new_written,
                                        offset: kp051_offset + kp051_result.written,
                                        validated: yes,
                                        token: kp051_waiter.token
                                    }
                                    set kp051_pipe.write_waiters to kp_list_set(kp051_pipe.write_waiters, 0, kp051_normalized)
                                    set kp051_progress to no
                                end
                            end
                        end
                    end
                    end
                end
            end
        end
        set kp051_pipe to kp_pipe_service_readers_core(kp051_pipe)
        give back kp051_pipe
    end

    to kpipe_service_closed(kp049_pipe)
        if kp_pipe_valid(kp049_pipe) is no then
            give back kp049_pipe
        end
        set kp049_pipe to kp_pipe_copy(kp049_pipe)
        give back kp_pipe_service_closed_core(kp049_pipe)
    end

    to kp_pipe_service_closed_core(kp049_pipe)
        if is_record(kp049_pipe) is no then
            give back nothing
        end
        if kp049_pipe.write_open is no then
            set kp049_wprogress to yes
            while kp049_wprogress is yes and length(kp049_pipe.write_waiters) > 0
                set kp049_wprogress to no
                set kp049_closing_writer to kp049_pipe.write_waiters[0]
                if is_record(kp049_closing_writer) is no then
                    set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                    set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_closing_writer, kp049_pipe_wdlen)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_wprogress to yes
                else if kp_valid_tid(kp049_closing_writer.tid) is no then
                    set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                    set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_closing_writer, kp049_pipe_wdlen)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_wprogress to yes
                else if kp_completion_exists(kp049_pipe, kp049_closing_writer.tid) is yes then
                    set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                    set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_closing_writer, kp049_pipe_wdlen)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_wprogress to yes
                else
                    set kp049_planned_waiter to kp049_closing_writer
                    set kp049_planned to {
                        tid: kp049_closing_writer.tid,
                        kind: WRITE_END,
                        ok: no,
                        written: kp_waiter_written(kp049_closing_writer),
                        remaining: kp_waiter_remaining(kp049_closing_writer),
                        reason: "bad_fd",
                        signal: 0
                    }
                    if kp_completion_fits_replacing(kp049_pipe, kp049_planned, kp_waiter_data_len(kp049_planned_waiter)) is yes then
                        set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                        set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_closing_writer, kp049_pipe_wdlen)
                        set kp049_pipe.woken_writers to kp_sat_inc(kp049_pipe.woken_writers)
                        set kp049_pipe to kp_pipe_add_completion_core(kp049_pipe, kp049_planned)
                        set kp049_wprogress to yes
                    end
                end
            end
        end
        if kp049_pipe.read_open is no then
            set kp049_rprogress to yes
            while kp049_rprogress is yes and length(kp049_pipe.read_waiters) > 0
                set kp049_rprogress to no
                set kp049_reader to kp049_pipe.read_waiters[0]
                if is_record(kp049_reader) is no then
                    set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_reader, 0)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_rprogress to yes
                else if kp_valid_tid(kp049_reader.tid) is no then
                    set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_reader, 0)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_rprogress to yes
                else if kp_completion_exists(kp049_pipe, kp049_reader.tid) is yes then
                    set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                    set kp049_pipe_wrel to kp_waiter_release_private(kp049_reader, 0)
                    set kp049_pipe.last_reason to "bad_waiter"
                    set kp049_rprogress to yes
                else
                    set kp049_planned_waiter to kp049_reader
                    set kp049_planned to {
                        tid: kp049_reader.tid,
                        kind: READ_END,
                        ok: no,
                        data: [],
                        count: 0,
                        remaining: 0,
                        eof: no,
                        reason: "bad_fd"
                    }
                    if kp_completion_fits_replacing(kp049_pipe, kp049_planned, kp_waiter_data_len(kp049_planned_waiter)) is yes then
                        set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_reader, 0)
                        set kp049_pipe.woken_readers to kp_sat_inc(kp049_pipe.woken_readers)
                        set kp049_pipe to kp_pipe_add_completion_core(kp049_pipe, kp049_planned)
                        set kp049_rprogress to yes
                    end
                end
            end
            if kp049_pipe.write_open is yes then
                set kp049_bprogress to yes
                while kp049_bprogress is yes and length(kp049_pipe.write_waiters) > 0
                    set kp049_bprogress to no
                    set kp049_writer to kp049_pipe.write_waiters[0]
                    if is_record(kp049_writer) is no then
                        set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                        set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_writer, kp049_pipe_wdlen)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_bprogress to yes
                    else if kp_valid_tid(kp049_writer.tid) is no then
                        set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                        set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_writer, kp049_pipe_wdlen)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_bprogress to yes
                    else if kp_completion_exists(kp049_pipe, kp049_writer.tid) is yes then
                        set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                        set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_writer, kp049_pipe_wdlen)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_bprogress to yes
                    else
                        set kp049_planned_waiter to kp049_writer
                        set kp049_planned to {
                            tid: kp049_writer.tid,
                            kind: WRITE_END,
                            ok: no,
                            written: kp_waiter_written(kp049_writer),
                            remaining: kp_waiter_remaining(kp049_writer),
                            reason: "broken_pipe",
                            signal: SIGPIPE
                        }
                        if kp_completion_fits_replacing(kp049_pipe, kp049_planned, kp_waiter_data_len(kp049_planned_waiter)) is yes then
                            set kp049_pipe_wdlen to kp_waiter_data_len(kp049_pipe.write_waiters[0])
                            set kp049_pipe.write_waiters to kp_list_remove_at(kp049_pipe.write_waiters, 0)
                            set kp049_pipe_wrel to kp_waiter_release_private(kp049_writer, kp049_pipe_wdlen)
                            set kp049_pipe.epipes to kp_sat_inc(kp049_pipe.epipes)
                            set kp049_pipe.sigpipe_pending to kp_sat_inc(kp049_pipe.sigpipe_pending)
                            set kp049_pipe.woken_writers to kp_sat_inc(kp049_pipe.woken_writers)
                            set kp049_pipe to kp_pipe_add_completion_core(kp049_pipe, kp049_planned)
                            set kp049_bprogress to yes
                        end
                    end
                end
            end
        end
        if kp049_pipe.write_open is no then
            if kp049_pipe.read_open is yes then
                set kp049_pipe to kp_pipe_service_readers_core(kp049_pipe)
                set kp049_eprogress to yes
                while kp049_eprogress is yes and length(kp049_pipe.read_waiters) > 0
                    set kp049_eprogress to no
                    set kp049_waiter to kp049_pipe.read_waiters[0]
                    if is_record(kp049_waiter) is no then
                        set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_waiter, 0)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_eprogress to yes
                    else if kp_valid_tid(kp049_waiter.tid) is no then
                        set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_waiter, 0)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_eprogress to yes
                    else if kp_completion_exists(kp049_pipe, kp049_waiter.tid) is yes then
                        set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                        set kp049_pipe_wrel to kp_waiter_release_private(kp049_waiter, 0)
                        set kp049_pipe.last_reason to "bad_waiter"
                        set kp049_eprogress to yes
                    else
                        set kp049_planned_waiter to kp049_waiter
                        set kp049_planned to {
                            tid: kp049_waiter.tid,
                            kind: READ_END,
                            ok: yes,
                            data: [],
                            count: 0,
                            remaining: 0,
                            eof: yes,
                            reason: "eof"
                        }
                        if kp_completion_fits_replacing(kp049_pipe, kp049_planned, kp_waiter_data_len(kp049_planned_waiter)) is yes then
                            set kp049_pipe.read_waiters to kp_list_remove_at(kp049_pipe.read_waiters, 0)
                            set kp049_pipe_wrel to kp_waiter_release_private(kp049_waiter, 0)
                            set kp049_pipe.eofs to kp_sat_inc(kp049_pipe.eofs)
                            set kp049_pipe.woken_readers to kp_sat_inc(kp049_pipe.woken_readers)
                            set kp049_pipe to kp_pipe_add_completion_core(kp049_pipe, kp049_planned)
                            set kp049_eprogress to yes
                        end
                    end
                end
            end
        end
        give back kp049_pipe
    end

    to kpipe_service_pending(kp049b_pipe)
        if kp_pipe_valid(kp049b_pipe) is no then
            give back kp049b_pipe
        end
        set kp049b_pipe to kp_pipe_copy(kp049b_pipe)
        give back kp_pipe_service_pending_core(kp049b_pipe)
    end

    to kp_pipe_service_pending_core(kp049b_pipe)
        if is_record(kp049b_pipe) is no then
            give back nothing
        end
        if kp049b_pipe.read_open is yes and kp049b_pipe.write_open is yes then
            set kp049b_pipe to kp_pipe_service_writers_core(kp049b_pipe)
        else
            set kp049b_pipe to kp_pipe_service_closed_core(kp049b_pipe)
        end
        give back kp049b_pipe
    end

    to kpipe_write(kp052_pipe, kp052_data)
        if kp_pipe_valid(kp052_pipe) is no then
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp_data_len(kp052_data),
                reason: "invalid_pipe",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        set kp052_pipe to kp_pipe_copy(kp052_pipe)
        if is_list(kp052_data) is no then
            set kp052_pipe.last_reason to "bad_data"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: 0,
                reason: "bad_data",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        set kp052_total to length(kp052_data)
        set kp052_limit to KPIPE_BUF
        if kp052_pipe.capacity < kp052_limit then
            set kp052_limit to kp052_pipe.capacity
        end
        set kp052_free to kp_ring_free_trusted(kp052_pipe.buffer)
        set kp052_validate to kp052_total
        if kp052_total <= kp052_limit and kp052_total > kp052_free then
            set kp052_validate to 0
        else if kp052_validate > kp052_free then
            set kp052_validate to kp052_free
        end
        if kp_bytes_valid_prefix(kp052_data, kp052_validate) is no then
            set kp052_pipe.last_reason to "bad_byte"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: "bad_byte",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        if kp052_pipe.write_open is no then
            set kp052_pipe.last_reason to "bad_fd"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: "bad_fd",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        if kp052_pipe.read_open is no then
            set kp052_pipe.epipes to kp_sat_inc(kp052_pipe.epipes)
            set kp052_pipe.sigpipe_pending to kp_sat_inc(kp052_pipe.sigpipe_pending)
            set kp052_pipe.last_reason to "broken_pipe"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: "broken_pipe",
                eof: no,
                blocked: no,
                signal: SIGPIPE
            }
        end
        if kp052_total <= kp052_limit then
            if kp052_total > kp052_free then
                set kp052_pipe to kp_pipe_service_readers_core(kp052_pipe)
                set kp052_free to kp_ring_free_trusted(kp052_pipe.buffer)
                if kp052_total > kp052_free then
                    set kp052_pipe.blocked_writes to kp_sat_inc(kp052_pipe.blocked_writes)
                    set kp052_pipe.last_reason to "would_block"
                    give back {
                        ok: no,
                        pipe: kp052_pipe,
                        written: 0,
                        remaining: kp052_total,
                        reason: "would_block",
                        eof: no,
                        blocked: yes,
                        signal: 0
                    }
                end
            end
        else
            if kp052_free <= 0 then
                set kp052_pipe to kp_pipe_service_readers_core(kp052_pipe)
                set kp052_free to kp_ring_free_trusted(kp052_pipe.buffer)
                if kp052_free <= 0 then
                    set kp052_pipe.blocked_writes to kp_sat_inc(kp052_pipe.blocked_writes)
                    set kp052_pipe.last_reason to "would_block"
                    give back {
                        ok: no,
                        pipe: kp052_pipe,
                        written: 0,
                        remaining: kp052_total,
                        reason: "would_block",
                        eof: no,
                        blocked: yes,
                        signal: 0
                    }
                end
            end
        end
        if kp052_total > KPIPE_MAX_WRITE_BYTES then
            set kp052_pipe.last_reason to "resource_limit"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: "resource_limit",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        set kp052_result to kp_ring_write_at_core(kp052_pipe.buffer, kp052_data, 0)
        set kp052_pipe.buffer to kp052_result.ring
        if kp052_result.ok is no and (kp052_result.reason is "invalid_ring" or kp052_result.reason is "auth_failed") then
            set kp052_pipe.last_reason to kp052_result.reason
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: kp052_result.reason,
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        if kp052_result.reason is "bad_byte" then
            set kp052_pipe.last_reason to "bad_byte"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_result.remaining,
                reason: "bad_byte",
                eof: no,
                blocked: no,
                signal: 0
            }
        end
        if kp052_result.written > 0 then
            set kp052_pipe.writes to kp_sat_inc(kp052_pipe.writes)
            set kp052_pipe.bytes_written to kp_sat_add(kp052_pipe.bytes_written, kp052_result.written)
            if kp052_total <= kp052_limit then
                if kp052_result.written < kp052_total then
                    set kp052_pipe.partial_writes to kp_sat_inc(kp052_pipe.partial_writes)
                else
                    set kp052_pipe.atomic_writes to kp_sat_inc(kp052_pipe.atomic_writes)
                end
            else if kp052_result.written < kp052_total then
                set kp052_pipe.partial_writes to kp_sat_inc(kp052_pipe.partial_writes)
            end
        end
        set kp052_pipe to kp_pipe_service_readers_core(kp052_pipe)
        if kp052_result.written is 0 and kp052_total > 0 then
            if kp_ring_free_trusted(kp052_pipe.buffer) > 0 then
                set kp052_result to kp_ring_write_at_core(kp052_pipe.buffer, kp052_data, 0)
                set kp052_pipe.buffer to kp052_result.ring
                if kp052_result.ok is no and (kp052_result.reason is "invalid_ring" or kp052_result.reason is "auth_failed") then
                    set kp052_pipe.last_reason to kp052_result.reason
                    give back {
                        ok: no,
                        pipe: kp052_pipe,
                        written: 0,
                        remaining: kp052_total,
                        reason: kp052_result.reason,
                        eof: no,
                        blocked: no,
                        signal: 0
                    }
                end
                if kp052_result.written > 0 then
                    set kp052_pipe.writes to kp_sat_inc(kp052_pipe.writes)
                    set kp052_pipe.bytes_written to kp_sat_add(kp052_pipe.bytes_written, kp052_result.written)
                    if kp052_total > kp052_limit and kp052_result.written < kp052_total then
                        set kp052_pipe.partial_writes to kp_sat_inc(kp052_pipe.partial_writes)
                    end
                end
            end
        end
        if kp052_result.written is 0 and kp052_total > 0 then
            set kp052_pipe.blocked_writes to kp_sat_inc(kp052_pipe.blocked_writes)
            set kp052_pipe.last_reason to "would_block"
            give back {
                ok: no,
                pipe: kp052_pipe,
                written: 0,
                remaining: kp052_total,
                reason: "would_block",
                eof: no,
                blocked: yes,
                signal: 0
            }
        end
        set kp052_pipe.last_reason to kp052_result.reason
        give back {
            ok: kp052_result.ok,
            pipe: kp052_pipe,
            written: kp052_result.written,
            remaining: kp052_result.remaining,
            reason: kp052_result.reason,
            eof: no,
            blocked: no,
            signal: 0
        }
    end

    to kpipe_write_nonblock(kp053_pipe, kp053_data)
        give back kpipe_write(kp053_pipe, kp053_data)
    end

    to kpipe_read(kp054_pipe, kp054_count, kp054_tid)
        if kp_pipe_valid(kp054_pipe) is no then
            give back {
                ok: no,
                pipe: kp054_pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "invalid_pipe",
                eof: no,
                blocked: no
            }
        end
        set kp054_pipe to kp_pipe_copy(kp054_pipe)
        if kp054_tid is not nothing then
            set kp054_cres to kpipe_take_completion_for(kp054_pipe, kp054_tid, READ_END)
            set kp054_pipe to kp054_cres.pipe
            if kp054_cres.ok is no and kp054_cres.reason is "invalid_completion" then
                give back {
                    ok: no,
                    pipe: kp054_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "invalid_completion",
                    eof: no,
                    blocked: no
                }
            end
            if kp054_cres.ok is yes then
                give back {
                    ok: yes,
                    pipe: kp054_pipe,
                    data: kp054_cres.completion.data,
                    count: kp054_cres.completion.count,
                    remaining: kp054_pipe.buffer.count,
                    reason: "ok",
                    eof: kp054_cres.completion.eof,
                    blocked: no
                }
            end
        end
        if kp_counter_valid(kp054_count) is no then
            set kp054_pipe.last_reason to "bad_count"
            give back {
                ok: no,
                pipe: kp054_pipe,
                data: [],
                count: 0,
                remaining: kp054_pipe.buffer.count,
                reason: "bad_count",
                eof: no,
                blocked: no
            }
        end
        set kp054_want to kp054_count
        if kp054_pipe.read_open is no then
            set kp054_pipe.last_reason to "bad_fd"
            give back {
                ok: no,
                pipe: kp054_pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "bad_fd",
                eof: no,
                blocked: no
            }
        end
        if kp054_want <= 0 then
            give back {
                ok: yes,
                pipe: kp054_pipe,
                data: [],
                count: 0,
                remaining: kp054_pipe.buffer.count,
                reason: "ok",
                eof: no,
                blocked: no
            }
        end
        if kp054_pipe.buffer.count > 0 then
            set kp054_result to kp_ring_read_core(kp054_pipe.buffer, kp054_want)
            if kp054_result.ok is no and (kp054_result.reason is "invalid_ring" or kp054_result.reason is "auth_failed") then
                give back {
                    ok: no,
                    pipe: kp054_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: kp054_result.reason,
                    eof: no,
                    blocked: no
                }
            end
            set kp054_pipe.buffer to kp054_result.ring
            set kp054_pipe.reads to kp_sat_inc(kp054_pipe.reads)
            set kp054_pipe.bytes_read to kp_sat_add(kp054_pipe.bytes_read, kp054_result.count)
            set kp054_pipe.last_reason to "ok"
            set kp054_pipe to kp_pipe_service_writers_core(kp054_pipe)
            give back {
                ok: yes,
                pipe: kp054_pipe,
                data: kp054_result.data,
                count: kp054_result.count,
                remaining: kp054_pipe.buffer.count,
                reason: "ok",
                eof: no,
                blocked: no
            }
        end
        if kp054_pipe.write_open is no then
            set kp054_pipe.eofs to kp_sat_inc(kp054_pipe.eofs)
            set kp054_pipe.last_reason to "eof"
            give back {
                ok: yes,
                pipe: kp054_pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "eof",
                eof: yes,
                blocked: no
            }
        end
        set kp054_pipe.blocked_reads to kp_sat_inc(kp054_pipe.blocked_reads)
        set kp054_pipe.last_reason to "would_block"
        give back {
            ok: no,
            pipe: kp054_pipe,
            data: [],
            count: 0,
            remaining: 0,
            reason: "would_block",
            eof: no,
            blocked: yes
        }
    end

    to kpipe_read_nonblock(kp055_pipe, kp055_count)
        give back kpipe_read(kp055_pipe, kp055_count)
    end

    to kpipe_read_block(kp056_pipe, kp056_count, kp056_tid)
        set kp056_result to kpipe_read(kp056_pipe, kp056_count)
        set kp056_pipe to kp056_result.pipe
        if kp056_result.blocked is yes then
            if kp_valid_tid(kp056_tid) is no then
                if kp056_pipe.blocked_reads > 0 then
                    set kp056_pipe.blocked_reads to kp056_pipe.blocked_reads - 1
                end
                set kp056_pipe.last_reason to "bad_tid"
                give back {
                    ok: no,
                    pipe: kp056_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "bad_tid",
                    eof: no,
                    blocked: no,
                    tid: kp056_tid
                }
            end
            if kp_pending_tid_exists(kp056_pipe, kp056_tid) is yes then
                if kp056_pipe.blocked_reads > 0 then
                    set kp056_pipe.blocked_reads to kp056_pipe.blocked_reads - 1
                end
                set kp056_pipe.last_reason to "duplicate_tid"
                give back {
                    ok: no,
                    pipe: kp056_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "duplicate_tid",
                    eof: no,
                    blocked: no,
                    tid: kp056_tid
                }
            end
            if length(kp056_pipe.read_waiters) >= KPIPE_MAX_WAITERS then
                if kp056_pipe.blocked_reads > 0 then
                    set kp056_pipe.blocked_reads to kp056_pipe.blocked_reads - 1
                end
                set kp056_pipe.last_reason to "resource_limit"
                give back {
                    ok: no,
                    pipe: kp056_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "resource_limit",
                    eof: no,
                    blocked: no,
                    tid: kp056_tid
                }
            end
            set kp056_wtoken to kp_resource_allocate_private("waiters", 1, 0, nothing)
            if kp056_wtoken is nothing then
                if kp056_pipe.blocked_reads > 0 then
                    set kp056_pipe.blocked_reads to kp056_pipe.blocked_reads - 1
                end
                set kp056_pipe.last_reason to "resource_limit"
                give back {
                    ok: no,
                    pipe: kp056_pipe,
                    data: [],
                    count: 0,
                    remaining: 0,
                    reason: "resource_limit",
                    eof: no,
                    blocked: no,
                    tid: kp056_tid
                }
            end
            set kp056_pipe.read_waiters to push(kp056_pipe.read_waiters, {tid: kp056_tid, count: kp056_count, token: kp056_wtoken})
            set kp056_pipe.last_reason to "would_block"
            give back {
                ok: no,
                pipe: kp056_pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "would_block",
                eof: no,
                blocked: yes,
                tid: kp056_tid
            }
        end
        set kp056_result.tid to kp056_tid
        give back kp056_result
    end

    to kpipe_write_block(kp057_pipe, kp057_data, kp057_tid)
        set kp057_result to kpipe_write(kp057_pipe, kp057_data)
        set kp057_pipe to kp057_result.pipe
        if kp057_result.blocked is yes then
            if kp_valid_tid(kp057_tid) is no then
                if kp057_pipe.blocked_writes > 0 then
                    set kp057_pipe.blocked_writes to kp057_pipe.blocked_writes - 1
                end
                set kp057_pipe.last_reason to "bad_tid"
                give back {
                    ok: no,
                    pipe: kp057_pipe,
                    written: 0,
                    remaining: kp_data_len(kp057_data),
                    reason: "bad_tid",
                    eof: no,
                    blocked: no,
                    signal: 0,
                    tid: kp057_tid
                }
            end
            if kp_pending_tid_exists(kp057_pipe, kp057_tid) is yes then
                if kp057_pipe.blocked_writes > 0 then
                    set kp057_pipe.blocked_writes to kp057_pipe.blocked_writes - 1
                end
                set kp057_pipe.last_reason to "duplicate_tid"
                give back {
                    ok: no,
                    pipe: kp057_pipe,
                    written: 0,
                    remaining: kp_data_len(kp057_data),
                    reason: "duplicate_tid",
                    eof: no,
                    blocked: no,
                    signal: 0,
                    tid: kp057_tid
                }
            end
            if length(kp057_pipe.write_waiters) >= KPIPE_MAX_WAITERS or length(kp057_data) > KPIPE_MAX_WAITER_BYTES or kp_pipe_waiter_bytes(kp057_pipe) + length(kp057_data) > KPIPE_MAX_WAITER_BYTES or kp_pipe_queued_bytes(kp057_pipe) + length(kp057_data) > KPIPE_MAX_QUEUED_BYTES then
                if kp057_pipe.blocked_writes > 0 then
                    set kp057_pipe.blocked_writes to kp057_pipe.blocked_writes - 1
                end
                set kp057_pipe.last_reason to "resource_limit"
                give back {
                    ok: no,
                    pipe: kp057_pipe,
                    written: 0,
                    remaining: kp_data_len(kp057_data),
                    reason: "resource_limit",
                    eof: no,
                    blocked: no,
                    signal: 0,
                    tid: kp057_tid
                }
            end
            if kp_bytes_valid(kp057_data) is no then
                if kp057_pipe.blocked_writes > 0 then
                    set kp057_pipe.blocked_writes to kp057_pipe.blocked_writes - 1
                end
                set kp057_pipe.last_reason to "bad_byte"
                give back {
                    ok: no,
                    pipe: kp057_pipe,
                    written: 0,
                    remaining: kp_data_len(kp057_data),
                    reason: "bad_byte",
                    eof: no,
                    blocked: no,
                    signal: 0,
                    tid: kp057_tid
                }
            end
            set kp057_wtoken to kp_resource_allocate_private("waiters", 1, kp_data_len(kp057_data), nothing)
            if kp057_wtoken is nothing then
                if kp057_pipe.blocked_writes > 0 then
                    set kp057_pipe.blocked_writes to kp057_pipe.blocked_writes - 1
                end
                set kp057_pipe.last_reason to "resource_limit"
                give back {
                    ok: no,
                    pipe: kp057_pipe,
                    written: 0,
                    remaining: kp_data_len(kp057_data),
                    reason: "resource_limit",
                    eof: no,
                    blocked: no,
                    signal: 0,
                    tid: kp057_tid
                }
            end
            set kp057_snapshot to kp_copy_list(kp057_data)
            set kp057_pipe.write_waiters to push(kp057_pipe.write_waiters, {
                tid: kp057_tid,
                data: kp057_snapshot,
                written: 0,
                offset: 0,
                validated: yes,
                token: kp057_wtoken
            })
            set kp057_pipe.last_reason to "would_block"
            give back {
                ok: no,
                pipe: kp057_pipe,
                written: 0,
                remaining: length(kp057_snapshot),
                reason: "would_block",
                eof: no,
                blocked: yes,
                signal: 0,
                tid: kp057_tid
            }
        end
        set kp057_result.tid to kp057_tid
        give back kp057_result
    end

    to kpipe_take_completion_for(kp058_pipe, kp058_tid, kp058_kind)
        if kp_pipe_valid(kp058_pipe) is no then
            give back {
                ok: no,
                pipe: kp058_pipe,
                completion: nothing,
                reason: "invalid_pipe"
            }
        end
        set kp058_pipe to kp_pipe_copy(kp058_pipe)
        set kp058_saw_invalid to no
        set kp058_scanning to yes
        while kp058_scanning is yes
            set kp058_found to -1
            set kp058_i to 0
            for each kp058_completion in kp058_pipe.completions
                if kp058_found < 0 then
                    if is_record(kp058_completion) is yes then
                        if kp058_completion.tid is kp058_tid then
                            if kp058_kind is nothing then
                                set kp058_found to kp058_i
                            else if kp058_completion.kind is kp058_kind then
                                set kp058_found to kp058_i
                            end
                        end
                    end
                end
                set kp058_i to kp058_i + 1
            end
            if kp058_found < 0 then
                set kp058_scanning to no
                if kp058_pipe.closed is yes and kp_pipe_has_pending(kp058_pipe) is no then
                    set kp058_key_rel to kp_pipe_key_release_private(kp058_pipe)
                end
                if kp058_saw_invalid is yes then
                    give back {
                        ok: no,
                        pipe: kp058_pipe,
                        completion: nothing,
                        reason: "invalid_completion"
                    }
                end
                give back {
                    ok: no,
                    pipe: kp058_pipe,
                    completion: nothing,
                    reason: "no_result"
                }
            end
            set kp058_completion to kp058_pipe.completions[kp058_found]
            set kp058_pipe.completions to kp_list_remove_at(kp058_pipe.completions, kp058_found)
            set kp058_ctoken to nothing
            set kp058_tokens to kp058_pipe.completion_tokens
            if is_list(kp058_tokens) is yes and kp058_found < length(kp058_tokens) then
                set kp058_ctoken to kp058_tokens[kp058_found]
                set kp058_pipe.completion_tokens to kp_list_remove_at(kp058_tokens, kp058_found)
            end
            set kp058_perel to kp_resource_release_private("completions", kp058_ctoken, kp_completion_data_len(kp058_completion))
            if kp_completion_valid(kp058_completion) is no then
                set kp058_pipe.completions_dropped to kp_sat_inc(kp058_pipe.completions_dropped)
                set kp058_saw_invalid to yes
            else
                set kp058_snapshot to kp_completion_copy(kp058_completion)
                set kp058_pipe to kp_pipe_service_pending_core(kp058_pipe)
                if kp058_pipe.closed is yes and kp_pipe_has_pending(kp058_pipe) is no then
                    set kp058_key_rel to kp_pipe_key_release_private(kp058_pipe)
                end
                give back {
                    ok: yes,
                    pipe: kp058_pipe,
                    completion: kp058_snapshot,
                    reason: "ok"
                }
            end
        end
        give back {
            ok: no,
            pipe: kp058_pipe,
            completion: nothing,
            reason: "no_result"
        }
    end

    to kpipe_take_completion(kp058_pipe, kp058_tid)
        give back kpipe_take_completion_for(kp058_pipe, kp058_tid, nothing)
    end

    to kpipe_close_read(kp059_pipe)
        give back kpipe_close_read_reason(kp059_pipe, nothing)
    end

    to kpipe_close_read_reason(kp059_pipe, kp059_reason)
        if kp_pipe_valid(kp059_pipe) is no then
            give back {ok: no, pipe: kp059_pipe, endpoint: READ_END, reason: "invalid_pipe"}
        end
        set kp059_pipe to kp_pipe_copy(kp059_pipe)
        if kp059_reason is not nothing then
            if kp_reason_valid(kp059_reason) is no then
                give back {ok: no, pipe: kp059_pipe, endpoint: READ_END, reason: "invalid_reason"}
            end
        end
        if kp059_pipe.read_open is no then
            give back {ok: no, pipe: kp059_pipe, endpoint: READ_END, reason: "already_closed"}
        end
        set kp059_pipe.read_open to no
        if kp059_reason is not nothing then
            set kp059_pipe.close_reason to kp059_reason
        end
        if kp059_pipe.write_open is no then
            set kp059_pipe.state to "closed"
            if kp059_pipe.closed is no then
                set kp059_ptoken to kp_pipe_resource_token(kp059_pipe)
                set kp059_rtoken to kp_ring_resource_token(kp059_pipe.buffer)
                set kp059_pipe_prel to kp_resource_release_private("pipes", kp059_ptoken, 0)
                set kp059_pipe_rrel to kp_resource_release_private("rings", kp059_rtoken, 0)
            end
            set kp059_pipe.closed to yes
        else
            set kp059_pipe.state to "read_closed"
        end
        set kp059_pipe to kp_pipe_service_closed_core(kp059_pipe)
        if kp059_pipe.closed is yes and kp_pipe_has_pending(kp059_pipe) is no then
            set kp059_key_rel to kp_pipe_key_release_private(kp059_pipe)
        end
        give back {ok: yes, pipe: kp059_pipe, endpoint: READ_END, reason: "ok", state: kp059_pipe.state, close_reason: kp059_pipe.close_reason}
    end

    to kpipe_close_write(kp060_pipe)
        give back kpipe_close_write_reason(kp060_pipe, nothing)
    end

    to kpipe_close_write_reason(kp060_pipe, kp060_reason)
        if kp_pipe_valid(kp060_pipe) is no then
            give back {ok: no, pipe: kp060_pipe, endpoint: WRITE_END, reason: "invalid_pipe"}
        end
        set kp060_pipe to kp_pipe_copy(kp060_pipe)
        if kp060_reason is not nothing then
            if kp_reason_valid(kp060_reason) is no then
                give back {ok: no, pipe: kp060_pipe, endpoint: WRITE_END, reason: "invalid_reason"}
            end
        end
        if kp060_pipe.write_open is no then
            give back {ok: no, pipe: kp060_pipe, endpoint: WRITE_END, reason: "already_closed"}
        end
        set kp060_pipe.write_open to no
        if kp060_reason is not nothing then
            set kp060_pipe.close_reason to kp060_reason
        end
        if kp060_pipe.read_open is no then
            set kp060_pipe.state to "closed"
            if kp060_pipe.closed is no then
                set kp060_ptoken to kp_pipe_resource_token(kp060_pipe)
                set kp060_rtoken to kp_ring_resource_token(kp060_pipe.buffer)
                set kp060_pipe_prel to kp_resource_release_private("pipes", kp060_ptoken, 0)
                set kp060_pipe_rrel to kp_resource_release_private("rings", kp060_rtoken, 0)
            end
            set kp060_pipe.closed to yes
        else
            set kp060_pipe.state to "write_closed"
        end
        set kp060_pipe to kp_pipe_service_closed_core(kp060_pipe)
        if kp060_pipe.closed is yes and kp_pipe_has_pending(kp060_pipe) is no then
            set kp060_key_rel to kp_pipe_key_release_private(kp060_pipe)
        end
        give back {ok: yes, pipe: kp060_pipe, endpoint: WRITE_END, reason: "ok", state: kp060_pipe.state, close_reason: kp060_pipe.close_reason}
    end

    to kp_table_used_fd(kp080u_table, kp080u_fd)
        if is_record(kp080u_table) is no then
            give back no
        end
        if is_list(kp080u_table.pipes) is yes then
            for each kp080u_pipe in kp080u_table.pipes
                if is_record(kp080u_pipe) is yes then
                    if kp080u_pipe.read_fd is kp080u_fd or kp080u_pipe.write_fd is kp080u_fd then
                        give back yes
                    end
                end
            end
        end
        if is_list(kp080u_table.retired) is yes then
            for each kp080u_ret in kp080u_table.retired
                if is_record(kp080u_ret) is yes then
                    if kp080u_ret.read_fd is kp080u_fd or kp080u_ret.write_fd is kp080u_fd then
                        give back yes
                    end
                end
            end
        end
        if is_list(kp080u_table.free_read_fds) is yes then
            if kp_list_has_value(kp080u_table.free_read_fds, kp080u_fd) is yes then
                give back yes
            end
        end
        if is_list(kp080u_table.free_write_fds) is yes then
            if kp_list_has_value(kp080u_table.free_write_fds, kp080u_fd) is yes then
                give back yes
            end
        end
        give back no
    end

    to kp_list_has_value(kp080v_items, kp080v_value)
        if is_list(kp080v_items) is no then
            give back no
        end
        for each kp080v_item in kp080v_items
            if kp080v_item is kp080v_value then
                give back yes
            end
        end
        give back no
    end

    to kp_find_fresh_fd(kp080w_table, kp080w_start, kp080w_limit, kp080w_reserved)
        if kp_is_integer(kp080w_start) is no then
            give back -1
        end
        if kp080w_start < 0 then
            give back -1
        end
        if kp_is_integer(kp080w_limit) is no then
            give back -1
        end
        if kp080w_limit > KPIPE_FD_MAX then
            set kp080w_limit to KPIPE_FD_MAX
        end
        if kp080w_start > kp080w_limit then
            give back -1
        end
        set kp080w_cursor to kp080w_start
        while kp080w_cursor <= kp080w_limit
            if kp080w_cursor is not kp080w_reserved and kp_table_used_fd(kp080w_table, kp080w_cursor) is no then
                give back kp080w_cursor
            end
            set kp080w_cursor to kp080w_cursor + 1
        end
        give back -1
    end

    to kp_release_table_fds(kp080x_table, kp080x_pipe)
        if is_record(kp080x_table) is no then
            give back kp080x_table
        end
        if is_record(kp080x_pipe) is no then
            give back kp080x_table
        end
        set kp080x_table to kp_table_copy(kp080x_table)
        if is_list(kp080x_table.free_read_fds) is no then
            set kp080x_table.free_read_fds to []
        end
        if is_list(kp080x_table.free_write_fds) is no then
            set kp080x_table.free_write_fds to []
        end
        set kp080x_rf to kp080x_table.free_read_fds
        if kp_is_integer(kp080x_pipe.read_fd) is yes then
            if kp080x_pipe.read_fd >= 0 and kp080x_pipe.read_fd <= KPIPE_FD_MAX then
                if kp_list_has_value(kp080x_rf, kp080x_pipe.read_fd) is no then
                    set kp080x_rf to push(kp080x_rf, kp080x_pipe.read_fd)
                end
            end
        end
        set kp080x_wf to kp080x_table.free_write_fds
        if kp_is_integer(kp080x_pipe.write_fd) is yes then
            if kp080x_pipe.write_fd >= 0 and kp080x_pipe.write_fd <= KPIPE_FD_MAX then
                if kp_list_has_value(kp080x_wf, kp080x_pipe.write_fd) is no then
                    set kp080x_wf to push(kp080x_wf, kp080x_pipe.write_fd)
                end
            end
        end
        set kp080x_table.free_read_fds to kp080x_rf
        set kp080x_table.free_write_fds to kp080x_wf
        give back kp080x_table
    end

    to kp_pipe_has_pending(kp080y_pipe)
        if is_record(kp080y_pipe) is no then
            give back no
        end
        if is_list(kp080y_pipe.completions) is yes and length(kp080y_pipe.completions) > 0 then
            give back yes
        end
        if is_list(kp080y_pipe.read_waiters) is yes and length(kp080y_pipe.read_waiters) > 0 then
            give back yes
        end
        if is_list(kp080y_pipe.write_waiters) is yes and length(kp080y_pipe.write_waiters) > 0 then
            give back yes
        end
        give back no
    end

    to kp_table_find_target(kp080z_table, kp080z_fd)
        if is_record(kp080z_table) is no then
            give back {found: no, active: no, index: -1, retired: -1, pipe: nothing, endpoint: ""}
        end
        if is_list(kp080z_table.pipes) is no then
            give back {found: no, active: no, index: -1, retired: -1, pipe: nothing, endpoint: ""}
        end
        if is_list(kp080z_table.retired) is no then
            give back {found: no, active: no, index: -1, retired: -1, pipe: nothing, endpoint: ""}
        end
        set kp080z_i to 0
        for each kp080z_pipe in kp080z_table.pipes
            if is_record(kp080z_pipe) is yes then
                if kp080z_pipe.read_fd is kp080z_fd and kp080z_pipe.read_open is yes then
                    give back {found: yes, active: yes, index: kp080z_i, retired: -1, pipe: kp080z_pipe, endpoint: READ_END}
                end
                if kp080z_pipe.write_fd is kp080z_fd and kp080z_pipe.write_open is yes then
                    give back {found: yes, active: yes, index: kp080z_i, retired: -1, pipe: kp080z_pipe, endpoint: WRITE_END}
                end
            end
            set kp080z_i to kp080z_i + 1
        end
        set kp080z_i to 0
        for each kp080z_ret in kp080z_table.retired
            if is_record(kp080z_ret) is yes then
                if kp080z_ret.read_fd is kp080z_fd then
                    give back {found: yes, active: no, index: -1, retired: kp080z_i, pipe: kp080z_ret.pipe, endpoint: READ_END}
                end
                if kp080z_ret.write_fd is kp080z_fd then
                    give back {found: yes, active: no, index: -1, retired: kp080z_i, pipe: kp080z_ret.pipe, endpoint: WRITE_END}
                end
            end
            set kp080z_i to kp080z_i + 1
        end
        give back {found: no, active: no, index: -1, retired: -1, pipe: nothing, endpoint: ""}
    end

    to kpipe_table_new(kp070_capacity)
        give back {
            kind: "kpipe_table",
            capacity: kp_clamp_table_capacity(kp070_capacity),
            pipes: [],
            free_read_fds: [],
            free_write_fds: [],
            retired: [],
            next_fd: 0,
            created: 0,
            closed: 0,
            sigpipes: 0
        }
    end

    to kpipe_table_count(kp071_table)
        if kp_table_valid(kp071_table) is no then
            give back 0
        end
        give back length(kp071_table.pipes)
    end

    to kpipe_table_lookup(kp072_table, kp072_fd)
        if kp_table_valid(kp072_table) is no then
            give back {
                ok: no,
                table: kp072_table,
                index: -1,
                pipe: nothing,
                endpoint: "",
                fd: kp072_fd,
                reason: "invalid_table"
            }
        end
        if kp_is_integer(kp072_fd) is no then
            give back {
                ok: no,
                table: kp072_table,
                index: -1,
                pipe: nothing,
                endpoint: "",
                fd: kp072_fd,
                reason: "bad_fd"
            }
        end
        set kp072_i to 0
        for each kp072_pipe in kp072_table.pipes
            if kp072_pipe.read_fd is kp072_fd and kp072_pipe.read_open is yes then
                give back {
                    ok: yes,
                    table: kp072_table,
                    index: kp072_i,
                    pipe: kp072_pipe,
                    endpoint: READ_END,
                    fd: kp072_fd,
                    reason: "ok"
                }
            end
            if kp072_pipe.write_fd is kp072_fd and kp072_pipe.write_open is yes then
                give back {
                    ok: yes,
                    table: kp072_table,
                    index: kp072_i,
                    pipe: kp072_pipe,
                    endpoint: WRITE_END,
                    fd: kp072_fd,
                    reason: "ok"
                }
            end
            set kp072_i to kp072_i + 1
        end
        give back {
            ok: no,
            table: kp072_table,
            index: -1,
            pipe: nothing,
            endpoint: "",
            fd: kp072_fd,
            reason: "bad_fd"
        }
    end

    to kpipe_table_open(kp073_table, kp073_capacity)
        if kp_table_valid(kp073_table) is no then
            give back {
                ok: no,
                table: kp073_table,
                pipe: nothing,
                index: -1,
                read_fd: KPIPE_FD_INVALID,
                write_fd: KPIPE_FD_INVALID,
                reason: "invalid_table"
            }
        end
        set kp073_table to kp_table_copy(kp073_table)
        if length(kp073_table.pipes) >= kp073_table.capacity then
            give back {
                ok: no,
                table: kp073_table,
                pipe: nothing,
                index: -1,
                read_fd: KPIPE_FD_INVALID,
                write_fd: KPIPE_FD_INVALID,
                reason: "table_full"
            }
        end
        set kp073_read_fd to KPIPE_FD_INVALID
        set kp073_write_fd to KPIPE_FD_INVALID
        set kp073_rlist to kp073_table.free_read_fds
        set kp073_wlist to kp073_table.free_write_fds
        if length(kp073_rlist) > 0 then
            set kp073_read_fd to kp073_rlist[0]
            set kp073_rlist to kp_list_remove_at(kp073_rlist, 0)
        end
        if length(kp073_wlist) > 0 then
            set kp073_write_fd to kp073_wlist[0]
            set kp073_wlist to kp_list_remove_at(kp073_wlist, 0)
        end
        set kp073_next to kp073_table.next_fd
        if kp073_read_fd < 0 and kp073_write_fd < 0 then
            if kp073_next >= KPIPE_FD_MAX then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_fresh_r to kp_find_fresh_fd(kp073_table, kp073_next, KPIPE_FD_MAX - 1, -1)
            if kp073_fresh_r < 0 then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_fresh_w to kp_find_fresh_fd(kp073_table, kp073_fresh_r + 1, KPIPE_FD_MAX, kp073_fresh_r)
            if kp073_fresh_w < 0 then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_read_fd to kp073_fresh_r
            set kp073_write_fd to kp073_fresh_w
            set kp073_next to kp073_fresh_w + 1
            if kp073_next > KPIPE_FD_MAX then
                set kp073_next to KPIPE_FD_MAX
            end
        else if kp073_read_fd < 0 then
            if kp073_next > KPIPE_FD_MAX then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_fresh_r to kp_find_fresh_fd(kp073_table, kp073_next, KPIPE_FD_MAX, kp073_write_fd)
            if kp073_fresh_r < 0 then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_read_fd to kp073_fresh_r
            set kp073_next to kp073_fresh_r + 1
            if kp073_next > KPIPE_FD_MAX then
                set kp073_next to KPIPE_FD_MAX
            end
        else if kp073_write_fd < 0 then
            if kp073_next > KPIPE_FD_MAX then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_fresh_w to kp_find_fresh_fd(kp073_table, kp073_next, KPIPE_FD_MAX, kp073_read_fd)
            if kp073_fresh_w < 0 then
                give back {
                    ok: no,
                    table: kp073_table,
                    pipe: nothing,
                    index: -1,
                    read_fd: KPIPE_FD_INVALID,
                    write_fd: KPIPE_FD_INVALID,
                    reason: "fd_exhausted"
                }
            end
            set kp073_write_fd to kp073_fresh_w
            set kp073_next to kp073_fresh_w + 1
            if kp073_next > KPIPE_FD_MAX then
                set kp073_next to KPIPE_FD_MAX
            end
        end
        if kp073_read_fd is kp073_write_fd or kp073_read_fd < 0 or kp073_write_fd < 0 then
            give back {
                ok: no,
                table: kp073_table,
                pipe: nothing,
                index: -1,
                read_fd: KPIPE_FD_INVALID,
                write_fd: KPIPE_FD_INVALID,
                reason: "fd_exhausted"
            }
        end
        set kp073_pipe to kpipe_new_with_fds(kp073_capacity, kp073_read_fd, kp073_write_fd)
        if is_record(kp073_pipe) is no then
            give back {
                ok: no,
                table: kp073_table,
                pipe: nothing,
                index: -1,
                read_fd: KPIPE_FD_INVALID,
                write_fd: KPIPE_FD_INVALID,
                reason: "key_unavailable"
            }
        end
        set kp073_table.free_read_fds to kp073_rlist
        set kp073_table.free_write_fds to kp073_wlist
        set kp073_table.next_fd to kp073_next
        set kp073_table.pipes to push(kp073_table.pipes, kp073_pipe)
        set kp073_table.created to kp_sat_inc(kp073_table.created)
        give back {
            ok: yes,
            table: kp073_table,
            pipe: kp073_pipe,
            index: length(kp073_table.pipes) - 1,
            read_fd: kp073_read_fd,
            write_fd: kp073_write_fd,
            reason: "ok"
        }
    end

    to kpipe_table_write(kp074_table, kp074_fd, kp074_data)
        set kp074_table to kp_table_copy(kp074_table)
        set kp074_found to kpipe_table_lookup(kp074_table, kp074_fd)
        if kp074_found.ok is no then
            give back {
                ok: no,
                table: kp074_found.table,
                pipe: kp074_found.pipe,
                written: 0,
                remaining: kp_data_len(kp074_data),
                reason: kp074_found.reason,
                signal: 0
            }
        end
        if kp074_found.endpoint is not WRITE_END then
            give back {
                ok: no,
                table: kp074_table,
                pipe: kp074_found.pipe,
                written: 0,
                remaining: kp_data_len(kp074_data),
                reason: "wrong_end",
                signal: 0
            }
        end
        set kp074_result to kpipe_write(kp074_found.pipe, kp074_data)
        set kp074_table.pipes to kp_list_set(kp074_table.pipes, kp074_found.index, kp074_result.pipe)
        if kp074_result.signal is SIGPIPE then
            set kp074_table.sigpipes to kp_sat_inc(kp074_table.sigpipes)
        end
        give back {
            ok: kp074_result.ok,
            table: kp074_table,
            pipe: kp074_result.pipe,
            written: kp074_result.written,
            remaining: kp074_result.remaining,
            reason: kp074_result.reason,
            signal: kp074_result.signal
        }
    end

    to kpipe_table_write_block(kp075_table, kp075_fd, kp075_data, kp075_tid)
        set kp075_table to kp_table_copy(kp075_table)
        set kp075_found to kpipe_table_lookup(kp075_table, kp075_fd)
        if kp075_found.ok is no then
            give back {
                ok: no,
                table: kp075_found.table,
                pipe: kp075_found.pipe,
                written: 0,
                remaining: kp_data_len(kp075_data),
                reason: kp075_found.reason,
                blocked: no,
                signal: 0
            }
        end
        if kp075_found.endpoint is not WRITE_END then
            give back {
                ok: no,
                table: kp075_table,
                pipe: kp075_found.pipe,
                written: 0,
                remaining: kp_data_len(kp075_data),
                reason: "wrong_end",
                blocked: no,
                signal: 0
            }
        end
        set kp075_result to kpipe_write_block(kp075_found.pipe, kp075_data, kp075_tid)
        set kp075_table.pipes to kp_list_set(kp075_table.pipes, kp075_found.index, kp075_result.pipe)
        if kp075_result.signal is SIGPIPE then
            set kp075_table.sigpipes to kp_sat_inc(kp075_table.sigpipes)
        end
        give back {
            ok: kp075_result.ok,
            table: kp075_table,
            pipe: kp075_result.pipe,
            written: kp075_result.written,
            remaining: kp075_result.remaining,
            reason: kp075_result.reason,
            blocked: kp075_result.blocked,
            signal: kp075_result.signal
        }
    end

    to kpipe_table_read(kp076_table, kp076_fd, kp076_count)
        set kp076_table to kp_table_copy(kp076_table)
        set kp076_found to kpipe_table_lookup(kp076_table, kp076_fd)
        if kp076_found.ok is no then
            give back {
                ok: no,
                table: kp076_found.table,
                pipe: kp076_found.pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: kp076_found.reason,
                eof: no
            }
        end
        if kp076_found.endpoint is not READ_END then
            give back {
                ok: no,
                table: kp076_table,
                pipe: kp076_found.pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "wrong_end",
                eof: no
            }
        end
        set kp076_result to kpipe_read(kp076_found.pipe, kp076_count)
        set kp076_table.pipes to kp_list_set(kp076_table.pipes, kp076_found.index, kp076_result.pipe)
        give back {
            ok: kp076_result.ok,
            table: kp076_table,
            pipe: kp076_result.pipe,
            data: kp076_result.data,
            count: kp076_result.count,
            remaining: kp076_result.remaining,
            reason: kp076_result.reason,
            eof: kp076_result.eof
        }
    end

    to kpipe_table_read_block(kp077_table, kp077_fd, kp077_count, kp077_tid)
        set kp077_table to kp_table_copy(kp077_table)
        set kp077_found to kpipe_table_lookup(kp077_table, kp077_fd)
        if kp077_found.ok is no then
            give back {
                ok: no,
                table: kp077_found.table,
                pipe: kp077_found.pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: kp077_found.reason,
                eof: no,
                blocked: no
            }
        end
        if kp077_found.endpoint is not READ_END then
            give back {
                ok: no,
                table: kp077_table,
                pipe: kp077_found.pipe,
                data: [],
                count: 0,
                remaining: 0,
                reason: "wrong_end",
                eof: no,
                blocked: no
            }
        end
        set kp077_result to kpipe_read_block(kp077_found.pipe, kp077_count, kp077_tid)
        set kp077_table.pipes to kp_list_set(kp077_table.pipes, kp077_found.index, kp077_result.pipe)
        give back {
            ok: kp077_result.ok,
            table: kp077_table,
            pipe: kp077_result.pipe,
            data: kp077_result.data,
            count: kp077_result.count,
            remaining: kp077_result.remaining,
            reason: kp077_result.reason,
            eof: kp077_result.eof,
            blocked: kp077_result.blocked
        }
    end

    to kpipe_table_close(kp078_table, kp078_fd)
        if kp_table_valid(kp078_table) is no then
            give back {
                ok: no,
                table: kp078_table,
                pipe: nothing,
                endpoint: "",
                reason: "invalid_table",
                closed_now: no
            }
        end
        set kp078_table to kp_table_copy(kp078_table)
        set kp078_found to kpipe_table_lookup(kp078_table, kp078_fd)
        if kp078_found.ok is no then
            give back {
                ok: no,
                table: kp078_found.table,
                pipe: kp078_found.pipe,
                endpoint: kp078_found.endpoint,
                reason: kp078_found.reason,
                closed_now: no
            }
        end
        set kp078_before_both_closed to no
        if kp078_found.pipe.read_open is no and kp078_found.pipe.write_open is no then
            set kp078_before_both_closed to yes
        end
        set kp078_will_close to no
        if kp078_found.endpoint is READ_END then
            if kp078_found.pipe.read_open is yes and kp078_found.pipe.write_open is no then
                set kp078_will_close to yes
            end
        else
            if kp078_found.pipe.write_open is yes and kp078_found.pipe.read_open is no then
                set kp078_will_close to yes
            end
        end
        if kp078_will_close is yes and kp_pipe_has_pending(kp078_found.pipe) is yes and length(kp078_table.retired) >= KPIPE_MAX_RETIRED then
            give back {
                ok: no,
                table: kp078_table,
                pipe: kp078_found.pipe,
                endpoint: kp078_found.endpoint,
                reason: "resource_limit",
                closed_now: no
            }
        end
        set kp078_closed to nothing
        if kp078_found.endpoint is READ_END then
            set kp078_closed to kpipe_close_read(kp078_found.pipe)
        else
            set kp078_closed to kpipe_close_write(kp078_found.pipe)
        end
        set kp078_table.pipes to kp_list_set(kp078_table.pipes, kp078_found.index, kp078_closed.pipe)
        set kp078_closed_now to no
        set kp078_after_both_closed to no
        if kp078_closed.pipe.read_open is no and kp078_closed.pipe.write_open is no then
            set kp078_after_both_closed to yes
        end
        if kp078_after_both_closed is yes and kp078_before_both_closed is no then
            set kp078_closed_now to yes
            set kp078_table.closed to kp_sat_inc(kp078_table.closed)
        end
        if kp078_after_both_closed is yes then
            set kp078_table.pipes to kp_list_remove_at(kp078_table.pipes, kp078_found.index)
            if kp_pipe_has_pending(kp078_closed.pipe) is yes then
                set kp078_table.retired to push(kp078_table.retired, {
                    read_fd: kp078_closed.pipe.read_fd,
                    write_fd: kp078_closed.pipe.write_fd,
                    pipe: kp078_closed.pipe
                })
            else
                set kp078_table to kp_release_table_fds(kp078_table, kp078_closed.pipe)
            end
        end
        give back {
            ok: kp078_closed.ok,
            table: kp078_table,
            pipe: kp078_closed.pipe,
            endpoint: kp078_closed.endpoint,
            reason: kp078_closed.reason,
            closed_now: kp078_closed_now
        }
    end

    to kpipe_table_take_completion(kp079_table, kp079_fd, kp079_tid)
        if kp_table_valid(kp079_table) is no then
            give back {
                ok: no,
                table: kp079_table,
                pipe: nothing,
                completion: nothing,
                reason: "invalid_table"
            }
        end
        set kp079_table to kp_table_copy(kp079_table)
        set kp079_target to kp_table_find_target(kp079_table, kp079_fd)
        if kp079_target.found is no then
            give back {
                ok: no,
                table: kp079_table,
                pipe: nothing,
                completion: nothing,
                reason: "bad_fd"
            }
        end
        set kp079_taken to kpipe_take_completion_for(kp079_target.pipe, kp079_tid, kp079_target.endpoint)
        if kp079_target.active is yes then
            set kp079_table.pipes to kp_list_set(kp079_table.pipes, kp079_target.index, kp079_taken.pipe)
        else
            if kp_pipe_has_pending(kp079_taken.pipe) is no then
                set kp079_table.retired to kp_list_remove_at(kp079_table.retired, kp079_target.retired)
                set kp079_table to kp_release_table_fds(kp079_table, kp079_taken.pipe)
            else
                set kp079_ret_entry to {
                    read_fd: kp079_target.pipe.read_fd,
                    write_fd: kp079_target.pipe.write_fd,
                    pipe: kp079_taken.pipe
                }
                set kp079_table.retired to kp_list_set(kp079_table.retired, kp079_target.retired, kp079_ret_entry)
            end
        end
        give back {
            ok: kp079_taken.ok,
            table: kp079_table,
            pipe: kp079_taken.pipe,
            completion: kp079_taken.completion,
            reason: kp079_taken.reason
        }
    end

    private to kp_table_open_fd_count_private(kp080o_table)
        set kp080o_count to 0
        if is_list(kp080o_table.pipes) is yes then
            for each kp080o_pipe in kp080o_table.pipes
                if is_record(kp080o_pipe) is yes then
                    if kp080o_pipe.read_open is yes then
                        set kp080o_count to kp080o_count + 1
                    end
                    if kp080o_pipe.write_open is yes then
                        set kp080o_count to kp080o_count + 1
                    end
                end
            end
        end
        if is_list(kp080o_table.retired) is yes then
            for each kp080o_ret in kp080o_table.retired
                if is_record(kp080o_ret) is yes and is_record(kp080o_ret.pipe) is yes then
                    if kp080o_ret.pipe.read_open is yes then
                        set kp080o_count to kp080o_count + 1
                    end
                    if kp080o_ret.pipe.write_open is yes then
                        set kp080o_count to kp080o_count + 1
                    end
                end
            end
        end
        give back kp080o_count
    end

    to kpipe_table_stats(kp080_table)
        if kp_table_valid(kp080_table) is no then
            give back {
                capacity: 0,
                pipes: 0,
                open_fds: 0,
                created: 0,
                closed: 0,
                sigpipes: 0,
                next_fd: 0
            }
        end
        give back {
            capacity: kp080_table.capacity,
            pipes: length(kp080_table.pipes),
            open_fds: kp_table_open_fd_count_private(kp080_table),
            created: kp080_table.created,
            closed: kp080_table.closed,
            sigpipes: kp080_table.sigpipes,
            next_fd: kp080_table.next_fd
        }
    end

    set KPIPE_RING_ENTROPY_PATH to KPIPE_RING_KEY_PREFIX
    set KPIPE_RING_ENTROPY_BOUND to kp_ring_entropy_bind_private()
    set KPIPE_RING_KEY_CHANNEL to new channel(1)
    set KPIPE_RING_KEY_BOOT_STATE to kp_ring_key_boot_private()
    set KPIPE_RING_KEY_BOOTED to kp_ring_key_store_initial_private(KPIPE_RING_KEY_BOOT_STATE)
    set KPIPE_RING_KEY_BOOT_STATE to nothing
    set KPIPE_RESOURCE_CHANNEL to new channel(1)
    set KPIPE_RESOURCE_BOOT_STATE to kp_resource_default_private()
    set KPIPE_RESOURCE_BOOTED to kp_resource_store_initial_private(KPIPE_RESOURCE_BOOT_STATE)
    set KPIPE_RESOURCE_BOOT_STATE to nothing

    export KPIPE_DEFAULT_CAPACITY, KPIPE_BUF, KPIPE_MAX_PIPES, KPIPE_DEFAULT_TABLE_CAPACITY, KPIPE_MAX_CAPACITY, KPIPE_RING_CHUNK, KPIPE_MAX_WAITERS, KPIPE_MAX_COMPLETIONS, KPIPE_MAX_WAITER_BYTES, KPIPE_MAX_COMPLETION_BYTES, KPIPE_MAX_QUEUED_BYTES, KPIPE_MAX_RETIRED, KPIPE_MAX_FREE_FDS, KPIPE_FD_MAX, KPIPE_FD_INVALID, KPIPE_MAX_SAFE_INT, KPIPE_MAX_ZERO_LIST, KPIPE_MAX_WRITE_BYTES, KPIPE_MAX_REASON_LEN, KPIPE_MAX_HMAC_BYTES, KPIPE_RING_MAX_KEY_SAMPLES, KPIPE_RING_MAX_KEY_BYTES, KPIPE_RING_ENTROPY_MAX_BYTES, KPIPE_RING_MAX_KEY_ENTRIES, KPIPE_GLOBAL_MAX_RINGS, KPIPE_GLOBAL_MAX_PIPES, KPIPE_GLOBAL_MAX_WAITERS, KPIPE_GLOBAL_MAX_COMPLETIONS, KPIPE_GLOBAL_MAX_QUEUED_BYTES, READ_END, WRITE_END, SIGPIPE, kp_list_set, kp_list_remove_at, kp_list_slice_from, kp_is_integer, kp_is_flag, kp_valid_tid, kp_clamp_byte, kp_clamp_positive, kp_sat_add, kp_sat_inc, kp_counter_valid, kp_clamp_capacity, kp_clamp_table_capacity, kp_data_len, kp_ensure_count, kp_zero_list, kp_bytes_valid, kp_bytes_valid_prefix, kp_bytes_valid_range, kp_bytes_valid_range_clamped, kp_read_waiter_valid, kp_write_waiter_valid, kp_completion_data_len, kp_completion_valid, kp_completion_copy, kp_ring_valid, kp_pipe_valid, kp_table_valid, kp_copy_list, kp_completion_exists, kp_pending_tid_exists, kpipe_ring_new, kpipe_ring_make, kpipe_ring_new_default, kpipe_ring_destroy, kpipe_ring_capacity, kpipe_ring_count, kpipe_ring_free, kpipe_ring_is_empty, kpipe_ring_is_full, kp_ring_write_at, kpipe_ring_write, kp_ring_slot_raw, kp_ring_slot_value, kpipe_ring_read, kpipe_ring_peek, kpipe_ring_to_list, kpipe_ring_clear, kpipe_ring_write_byte, kpipe_ring_read_byte, kpipe_new, kpipe_make, kpipe_new_with_fds, kpipe_capacity, kpipe_buffered, kpipe_free, kpipe_is_empty, kpipe_is_full, kpipe_read_open, kpipe_write_open, kpipe_is_closed, kpipe_read_waiters, kpipe_write_waiters, kpipe_completion_count, kp_empty_stats, kpipe_stats, kp_completions_full, kp_pipe_completion_bytes, kp_pipe_waiter_bytes, kp_pipe_queued_bytes, kp_completion_fits, kp_completion_fits_replacing, kpipe_add_completion, kp_waiter_data_len, kp_waiter_offset, kp_waiter_written, kp_waiter_remaining, kpipe_service_readers, kpipe_service_writers, kpipe_service_closed, kpipe_service_pending, kpipe_write, kpipe_write_nonblock, kpipe_read, kpipe_read_nonblock, kpipe_read_block, kpipe_write_block, kpipe_take_completion_for, kpipe_take_completion, kpipe_close_read, kpipe_close_read_reason, kpipe_close_write, kpipe_close_write_reason, kp_reason_valid, kp_table_used_fd, kp_list_has_value, kp_find_fresh_fd, kp_release_table_fds, kp_pipe_has_pending, kp_table_find_target, kpipe_table_new, kpipe_table_count, kpipe_table_lookup, kpipe_table_open, kpipe_table_write, kpipe_table_write_block, kpipe_table_read, kpipe_table_read_block, kpipe_table_close, kpipe_table_take_completion, kpipe_table_stats, kp_ct_equal_text, kp_ct_equal_bytes, kp_ring_hex64_ok, kp_global_resource_usage, kp_pipe_copy, kp_table_copy, kp_completion_keys_exact, kp_ring_key_status, kp_ring_key_wipe, kp_ring_key_reset, kp_ring_key_reinit, kp_ring_auth_metadata_valid, kp_ring_crypto_selftest, kp_ring_key_stats, kp_ring_entropy_read_path, kp_ring_core_valid, kp_ring_copy, kp_counter_inc_bounded, kp_resource_allocate, kp_resource_release, kp_u_le_bytes, kp_enc_int, kp_enc_text, kp_enc_blob, kp_ring_hex64_nonzero, kp_bytes_append, kp_enc_flag, kp_ring_flag_text, kp_ring_scalar_text, kp_ring_scalar_valid, kp_ring_storage_bytes_valid, kp_ring_digests_shape_valid, kp_ring_copy_list, kp_ring_cache_key, kp_ring_chunks_canonical, kp_completion_has_unknown_fields, kp_ring_shape_valid, kp_ring_resource_token, kp_pipe_resource_token, kp_ring_free_trusted, kp_ring_write_at_core, kp_ring_read_core, kp_ring_peek_core, kp_ring_clear_core, kp_pipe_add_completion_core, kp_pipe_service_readers_core, kp_pipe_service_writers_core, kp_pipe_service_closed_core, kp_pipe_service_pending_core
end
