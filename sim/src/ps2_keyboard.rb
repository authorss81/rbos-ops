module SimPs2Keyboard
    constant PS2_DATA_PORT to 96
    constant PS2_STATUS_PORT to 100
    constant PS2_COMMAND_PORT to 100
    constant PS2_IRQ_KEYBOARD to 1
    constant PS2_IRQ_MOUSE to 12
    constant PS2_VECTOR_KEYBOARD to 33
    constant PS2_STATUS_OBF to 1
    constant PS2_STATUS_IBF to 2
    constant PS2_STATUS_SYS to 4
    constant PS2_STATUS_CMD to 8
    constant PS2_STATUS_KBD_LOCK to 16
    constant PS2_STATUS_OVERRUN to 64
    constant PS2_OUT_CAP to 1
    constant PS2_KBD_INBOX_CAP to 256
    constant PS2_KBD_SEND_CAP to 4096
    constant PS2_EVENT_CAP to 4096
    constant PS2_QUEUE_CAP to 4096
    constant PS2_QUEUE_ENTRY_CAP to 16
    constant PS2_SCAN_CAP to 4096
    constant PS2_TYPED_CAP to 65536
    constant PS2_PAUSE_CAP to 8
    constant PS2_COUNTER_CAP to 9007199254740991
    constant PS2_MASK_CAP to 9007199254740991
    constant PS2_NAME_CAP to 32
    constant PS2_NAME_TABLE_CAP to 128
    constant PS2_COPY_DEPTH_CAP to 8
    constant PS2_COPY_NODE_CAP to 8192
    constant PS2_COPY_BYTE_CAP to 65536
    constant PS2_PAUSE_LIST_CAP to 16
    constant PS2_REASON_CAP to 64
    constant PS2_CMD_READ_CONFIG to 32
    constant PS2_CMD_WRITE_CONFIG to 96
    constant PS2_CMD_SELF_TEST to 170
    constant PS2_CMD_IFACE_TEST to 171
    constant PS2_CMD_DISABLE_KBD to 173
    constant PS2_CMD_ENABLE_KBD to 174
    constant PS2_CMD_WRITE_KBD_OUT to 210
    constant PS2_CMD_WRITE_AUX_OUT to 211
    constant PS2_CMD_WRITE_KBD_IN to 212
    constant PS2_CMD_RESET to 255
    constant PS2_ACK to 250
    constant PS2_BAT to 170
    constant PS2_SELFTEST_OK to 85
    constant PS2_IFACE_OK to 0
    constant PS2_SCANCODE_SET to 2
    constant PS2_PREFIX_EXTENDED to 224
    constant PS2_PREFIX_EXTENDED_SET1 to 224
    constant PS2_PREFIX_BREAK_SET2 to 240
    constant PS2_PREFIX_PAUSE to 225
    constant KBD_LED_SCROLL to 1
    constant KBD_LED_NUM to 2
    constant KBD_LED_CAPS to 4
    constant PS2_BIT_INDEX_CAP to 52
    to pk_list_set(h1_items, h1_index, h1_value)
        set h1_out to []
        set h1_i to 0
        for each h1_item in h1_items
            if h1_i is h1_index then
                append("h1_out", h1_value)
            else
                append("h1_out", h1_item)
            end
            set h1_i to h1_i + 1
        end
        give back h1_out
    end
    to pk_zero_list(h2_count, h2_fill)
        set h2_out to []
        repeat h2_count times
            append("h2_out", h2_fill)
        end
        give back h2_out
    end
    to pk_pop(h3_items)
        if length(h3_items) is 0 then
            give back {ok: no, value: "", items: h3_items, reason: "empty"}
        end
        set h3_value to h3_items[0]
        set h3_rest to []
        set h3_i to 1
        while h3_i < length(h3_items)
            append("h3_rest", h3_items[h3_i])
            set h3_i to h3_i + 1
        end
        give back {ok: yes, value: h3_value, items: h3_rest, reason: "ok"}
    end
    to pk_finite_number(fn_value)
        if is_number(fn_value) is no then
            give back no
        end
        if fn_value is not fn_value then
            give back no
        end
        if fn_value > PS2_COUNTER_CAP then
            give back no
        end
        if fn_value < -PS2_COUNTER_CAP then
            give back no
        end
        give back yes
    end
    to pk_clamped_index(ci_value, ci_total)
        set ci_index to ci_value
        if pk_finite_number(ci_index) is no then
            set ci_index to 0
        else
            if floor(ci_index) is not ci_index then
                set ci_index to 0
            end
        end
        if ci_index < 0 then
            set ci_index to 0
        end
        if ci_index > ci_total then
            set ci_index to ci_total
        end
        give back ci_index
    end
    to pk_ensure_list(el_value)
        if is_list(el_value) is yes then
            give back el_value
        end
        give back []
    end
    to pk_ensure_text(et_value)
        if is_text(et_value) is yes then
            give back et_value
        end
        give back ""
    end
    to pk_ensure_count(ec_value)
        if pk_finite_number(ec_value) is no then
            give back 0
        end
        if floor(ec_value) is not ec_value then
            give back 0
        end
        if ec_value < 0 then
            give back 0
        end
        if ec_value > PS2_COUNTER_CAP then
            give back PS2_COUNTER_CAP
        end
        give back ec_value
    end
    to pk_sat_inc(si_base)
        if is_number(si_base) is yes and si_base is si_base then
            if floor(si_base) is si_base and si_base >= 0 then
                if si_base >= PS2_COUNTER_CAP then
                    give back PS2_COUNTER_CAP
                end
                give back si_base + 1
            end
        end
        give back 1
    end
    to pk_sat_add(sa_base, sa_delta)
        set sa_left to pk_ensure_count(sa_base)
        set sa_step to pk_ensure_count(sa_delta)
        if sa_step > PS2_COUNTER_CAP - sa_left then
            give back PS2_COUNTER_CAP
        end
        give back sa_left + sa_step
    end
    to pk_text_byte_len(tbl_value)
        set tbl_text to pk_ensure_text(tbl_value)
        set tbl_len to length(tbl_text)
        if tbl_len is 0 then
            give back 0
        end
        give back length(bytes_from_text(tbl_text))
    end
    to pk_is_byte(h5b_value)
        if is_number(h5b_value) is no then
            give back no
        end
        if h5b_value is not h5b_value then
            give back no
        end
        if floor(h5b_value) is not h5b_value then
            give back no
        end
        if h5b_value < 0 or h5b_value > 255 then
            give back no
        end
        give back yes
    end
    to pk_cap_text(ct_value, ct_cap)
        if is_text(ct_value) is no then
            give back ""
        end
        set ct_text to ct_value
        if is_number(ct_cap) is no or ct_cap is not ct_cap or floor(ct_cap) is not ct_cap or ct_cap <= 0 then
            give back ""
        end
        if ct_cap > PS2_COUNTER_CAP then
            set ct_cap to PS2_COUNTER_CAP
        end
        set ct_chars to length(ct_text)
        if ct_chars <= ct_cap then
            if ct_chars * 4 <= ct_cap then
                give back ct_text
            end
            if regex_is_match(ct_text, "^[\\x00-\\x7f]*$") is yes then
                give back ct_text
            end
        end
        set ct_bytes to bytes_from_text(ct_text)
        set ct_total to length(ct_bytes)
        if ct_total <= ct_cap then
            give back ct_text
        end
        set ct_cut to ct_cap
        while ct_cut > 0 and ct_cut < ct_total
            set ct_edge to ct_bytes[ct_cut]
            if pk_is_byte(ct_edge) is no then
                break
            end
            if ct_edge >= 128 and ct_edge < 192 then
                set ct_cut to ct_cut - 1
            else
                break
            end
        end
        if ct_cut <= 0 then
            give back ""
        end
        give back bytes_text(take(ct_bytes, ct_cut))
    end
    to pk_utf8_bytes_valid(ub_bytes)
        if is_list(ub_bytes) is no then
            give back no
        end
        set ub_total to length(ub_bytes)
        set ub_i to 0
        while ub_i < ub_total
            if pk_is_byte(ub_bytes[ub_i]) is no then
                give back no
            end
            set ub_b to floor(ub_bytes[ub_i])
            if ub_b < 128 then
                set ub_i to ub_i + 1
            else
                if ub_b >= 194 and ub_b <= 223 then
                    if ub_i + 1 >= ub_total then
                        give back no
                    end
                    if pk_is_byte(ub_bytes[ub_i + 1]) is no then
                        give back no
                    end
                    set ub_c1 to floor(ub_bytes[ub_i + 1])
                    if ub_c1 < 128 or ub_c1 > 191 then
                        give back no
                    end
                    set ub_i to ub_i + 2
                else
                    if ub_b >= 224 and ub_b <= 239 then
                        if ub_i + 2 >= ub_total then
                            give back no
                        end
                        if pk_is_byte(ub_bytes[ub_i + 1]) is no or pk_is_byte(ub_bytes[ub_i + 2]) is no then
                            give back no
                        end
                        set ub_c1 to floor(ub_bytes[ub_i + 1])
                        set ub_c2 to floor(ub_bytes[ub_i + 2])
                        if ub_c1 < 128 or ub_c1 > 191 or ub_c2 < 128 or ub_c2 > 191 then
                            give back no
                        end
                        if ub_b is 224 and ub_c1 < 160 then
                            give back no
                        end
                        if ub_b is 237 and ub_c1 > 159 then
                            give back no
                        end
                        set ub_i to ub_i + 3
                    else
                        if ub_b >= 240 and ub_b <= 244 then
                            if ub_i + 3 >= ub_total then
                                give back no
                            end
                            if pk_is_byte(ub_bytes[ub_i + 1]) is no or pk_is_byte(ub_bytes[ub_i + 2]) is no or pk_is_byte(ub_bytes[ub_i + 3]) is no then
                                give back no
                            end
                            set ub_c1 to floor(ub_bytes[ub_i + 1])
                            set ub_c2 to floor(ub_bytes[ub_i + 2])
                            set ub_c3 to floor(ub_bytes[ub_i + 3])
                            if ub_c1 < 128 or ub_c1 > 191 or ub_c2 < 128 or ub_c2 > 191 or ub_c3 < 128 or ub_c3 > 191 then
                                give back no
                            end
                            if ub_b is 240 and ub_c1 < 144 then
                                give back no
                            end
                            if ub_b is 244 and ub_c1 > 143 then
                                give back no
                            end
                            set ub_i to ub_i + 4
                        else
                            give back no
                        end
                    end
                end
            end
        end
        give back yes
    end
    to pk_utf8_valid(uv_text)
        if is_text(uv_text) is no then
            give back no
        end
        give back pk_utf8_bytes_valid(bytes_from_text(uv_text))
    end
    to pk_append_capped(ac_base, ac_add, ac_cap)
        if is_text(ac_base) is no then
            set ac_base to ""
        end
        if is_text(ac_add) is no then
            set ac_add to ""
        end
        if is_number(ac_cap) is no or ac_cap is not ac_cap or floor(ac_cap) is not ac_cap or ac_cap <= 0 then
            give back ""
        end
        if ac_add is "" then
            give back pk_cap_text(ac_base, ac_cap)
        end
        if ac_base is "" then
            give back pk_cap_text(ac_add, ac_cap)
        end
        if (length(ac_base) + length(ac_add)) * 4 <= ac_cap then
            give back ac_base + ac_add
        end
        set ac_base_bytes to pk_text_byte_len(ac_base)
        if ac_base_bytes >= ac_cap then
            give back pk_cap_text(ac_base, ac_cap)
        end
        set ac_add_bytes to pk_text_byte_len(ac_add)
        set ac_room to ac_cap - ac_base_bytes
        if ac_add_bytes <= ac_room then
            give back ac_base + ac_add
        end
        give back ac_base + pk_cap_text(ac_add, ac_room)
    end
    to pk_append_capped_changed(ac_base, ac_add, ac_cap)
        set ac_new to pk_append_capped(ac_base, ac_add, ac_cap)
        if ac_new is ac_base then
            give back no
        end
        if length(bytes_from_text(ac_new)) < length(bytes_from_text(pk_ensure_text(ac_base))) + length(bytes_from_text(pk_ensure_text(ac_add))) then
            give back yes
        end
        give back no
    end
    to pk_capped_append_state(ac_base, ac_add, ac_cap)
        if is_text(ac_base) is no then
            set ac_base to ""
        end
        if is_text(ac_add) is no then
            set ac_add to ""
        end
        if is_number(ac_cap) is no or ac_cap is not ac_cap or floor(ac_cap) is not ac_cap or ac_cap <= 0 then
            set ac_bad_out to pk_append_capped(ac_base, ac_add, ac_cap)
            set ac_bad_raw to pk_sat_add(pk_text_byte_len(ac_base), pk_text_byte_len(ac_add))
            if pk_text_byte_len(ac_bad_out) < ac_bad_raw then
                give back {text: ac_bad_out, truncated: yes}
            end
            give back {text: ac_bad_out, truncated: no}
        end
        set ac_base_len to length(ac_base)
        set ac_add_len to length(ac_add)
        if ac_base_len is 0 and ac_add_len is 0 then
            give back {text: "", truncated: no}
        end
        if (ac_base_len + ac_add_len) * 4 <= ac_cap then
            give back {text: ac_base + ac_add, truncated: no}
        end
        set ac_base_bytes_raw to pk_text_byte_len(ac_base)
        if ac_base_bytes_raw >= ac_cap then
            set ac_capped_base to pk_cap_text(ac_base, ac_cap)
            if ac_base_bytes_raw > ac_cap or ac_add_len > 0 then
                give back {text: ac_capped_base, truncated: yes}
            end
            give back {text: ac_capped_base, truncated: no}
        end
        if ac_add_len is 0 then
            give back {text: ac_base, truncated: no}
        end
        set ac_add_bytes to pk_text_byte_len(ac_add)
        set ac_room to ac_cap - ac_base_bytes_raw
        if ac_add_bytes <= ac_room then
            give back {text: ac_base + ac_add, truncated: no}
        end
        give back {text: ac_base + pk_cap_text(ac_add, ac_room), truncated: yes}
    end
    to pk_byte_list(bl_value)
        if is_list(bl_value) is no then
            give back {ok: no, items: []}
        end
        if length(bl_value) > PS2_PAUSE_CAP then
            give back {ok: no, items: []}
        end
        set bl_items to []
        set bl_i to 0
        while bl_i < length(bl_value)
            if pk_is_byte(bl_value[bl_i]) is no then
                give back {ok: no, items: []}
            end
            append("bl_items", bl_value[bl_i])
            set bl_i to bl_i + 1
        end
        give back {ok: yes, items: bl_items}
    end
    to pk_valid_bit_index(vi_index)
        if pk_finite_number(vi_index) is no then
            give back no
        end
        if floor(vi_index) is not vi_index then
            give back no
        end
        if vi_index < 0 then
            give back no
        end
        if vi_index > PS2_BIT_INDEX_CAP then
            give back no
        end
        give back yes
    end
    to pk_valid_mask(vm_mask)
        if pk_finite_number(vm_mask) is no then
            give back no
        end
        if floor(vm_mask) is not vm_mask then
            give back no
        end
        if vm_mask < 0 then
            give back no
        end
        if vm_mask > PS2_MASK_CAP then
            give back no
        end
        give back yes
    end
    to pk_is_bool(ib_value)
        if ib_value is yes then
            give back yes
        end
        if ib_value is no then
            give back yes
        end
        give back no
    end
    to pk_is_count(ic_value)
        if is_number(ic_value) is no then
            give back no
        end
        if ic_value is not ic_value then
            give back no
        end
        if floor(ic_value) is not ic_value then
            give back no
        end
        if ic_value < 0 or ic_value > PS2_COUNTER_CAP then
            give back no
        end
        give back yes
    end
    to pk_normalize_flag(nf_value)
        if nf_value is yes then
            give back yes
        end
        if nf_value is 1 then
            give back yes
        end
        if nf_value is "yes" then
            give back yes
        end
        if nf_value is "true" then
            give back yes
        end
        give back no
    end
    to pk_strict_latch(sl_value)
        if sl_value is no or sl_value is nothing then
            give back no
        end
        give back yes
    end
    to pk_normalize_flags(nfs_flags)
        set nfs_out to []
        if is_list(nfs_flags) is no then
            give back nfs_out
        end
        set nfs_i to 0
        while nfs_i < length(nfs_flags) and nfs_i < PS2_SCAN_CAP
            append("nfs_out", pk_normalize_flag(nfs_flags[nfs_i]))
            set nfs_i to nfs_i + 1
        end
        give back nfs_out
    end
    to pk_head_list(hl_items, hl_cap)
        set hl_out to []
        set hl_i to 0
        while hl_i < length(hl_items) and hl_i < hl_cap
            append("hl_out", hl_items[hl_i])
            set hl_i to hl_i + 1
        end
        give back hl_out
    end
    to pk_tail_list(tl_items, tl_start)
        set tl_out to []
        set tl_i to pk_clamped_index(tl_start, length(tl_items))
        while tl_i < length(tl_items)
            append("tl_out", tl_items[tl_i])
            set tl_i to tl_i + 1
        end
        give back tl_out
    end
    to pk_requeue_list(rq_pending, rq_index, rq_replay)
        set rq_out to []
        set rq_i to 0
        while rq_i < length(rq_replay)
            append("rq_out", rq_replay[rq_i])
            set rq_i to rq_i + 1
        end
        set rq_j to pk_clamped_index(rq_index, length(rq_pending))
        while rq_j < length(rq_pending)
            append("rq_out", rq_pending[rq_j])
            set rq_j to rq_j + 1
        end
        give back rq_out
    end
    to pk_byte_wrap(bw_value)
        if pk_finite_number(bw_value) is no then
            give back bw_value
        end
        if floor(bw_value) is not bw_value then
            give back bw_value
        end
        set bw_mod to floor(bw_value) % 256
        if bw_mod < 0 then
            set bw_mod to bw_mod + 256
        end
        give back bw_mod
    end
    to pk_set_bit(h4_mask, h4_index, h4_on)
        if pk_valid_mask(h4_mask) is no then
            give back h4_mask
        end
        if pk_valid_bit_index(h4_index) is no then
            give back h4_mask
        end
        set h4_place to 1
        repeat h4_index times
            set h4_place to h4_place * 2
        end
        set h4_bit to floor(h4_mask / h4_place) % 2
        set h4_state to -1
        if h4_on is yes or h4_on is 1 or h4_on is "yes" or h4_on is "true" then
            set h4_state to 1
        end
        if h4_on is no or h4_on is 0 or h4_on is "no" or h4_on is "false" then
            set h4_state to 0
        end
        if h4_state < 0 then
            give back h4_mask
        end
        if h4_state is 1 then
            if h4_bit is 0 then
                set h4_next to h4_mask + h4_place
                if h4_next <= PS2_MASK_CAP then
                    give back h4_next
                end
            end
        else
            if h4_bit is 1 then
                give back h4_mask - h4_place
            end
        end
        give back h4_mask
    end
    to pk_bit_value(h5_mask, h5_index)
        if pk_valid_mask(h5_mask) is no then
            give back 0
        end
        if pk_valid_bit_index(h5_index) is no then
            give back 0
        end
        set h5_place to 1
        repeat h5_index times
            set h5_place to h5_place * 2
        end
        give back floor(h5_mask / h5_place) % 2
    end
    to pk_is_letter_name(h6_name)
        if length(h6_name) is not 1 then
            give back no
        end
        set h6_bytes to bytes_from_text(h6_name)
        if length(h6_bytes) < 1 then
            give back no
        end
        if h6_bytes[0] >= 97 and h6_bytes[0] <= 122 then
            give back yes
        end
        give back no
    end
    to pk_base_char(h7_name)
        if length(h7_name) is 1 then
            give back h7_name
        end
        if h7_name is "space" then
            give back " "
        end
        if h7_name is "enter" then
            give back "\n"
        end
        if h7_name is "tab" then
            give back "\t"
        end
        if h7_name is "keypad_enter" then
            give back "\n"
        end
        if h7_name is "keypad_0" then
            give back "0"
        end
        if h7_name is "keypad_1" then
            give back "1"
        end
        if h7_name is "keypad_2" then
            give back "2"
        end
        if h7_name is "keypad_3" then
            give back "3"
        end
        if h7_name is "keypad_4" then
            give back "4"
        end
        if h7_name is "keypad_5" then
            give back "5"
        end
        if h7_name is "keypad_6" then
            give back "6"
        end
        if h7_name is "keypad_7" then
            give back "7"
        end
        if h7_name is "keypad_8" then
            give back "8"
        end
        if h7_name is "keypad_9" then
            give back "9"
        end
        if h7_name is "keypad_decimal" then
            give back "."
        end
        if h7_name is "keypad_add" then
            give back "+"
        end
        if h7_name is "keypad_sub" then
            give back "-"
        end
        if h7_name is "keypad_mul" then
            give back "*"
        end
        if h7_name is "keypad_div" then
            give back "/"
        end
        give back ""
    end
    to pk_shift_char(h8_name)
        if pk_is_letter_name(h8_name) is yes then
            give back uppercase(h8_name)
        end
        if h8_name is "1" then
            give back "!"
        end
        if h8_name is "2" then
            give back "@"
        end
        if h8_name is "3" then
            give back "#"
        end
        if h8_name is "4" then
            give back "$"
        end
        if h8_name is "5" then
            give back "%"
        end
        if h8_name is "6" then
            give back "^"
        end
        if h8_name is "7" then
            give back "&"
        end
        if h8_name is "8" then
            give back "*"
        end
        if h8_name is "9" then
            give back "("
        end
        if h8_name is "0" then
            give back ")"
        end
        if h8_name is "`" then
            give back "~"
        end
        if h8_name is "-" then
            give back "_"
        end
        if h8_name is "=" then
            give back "+"
        end
        if h8_name is "[" then
            give back "{"
        end
        if h8_name is "]" then
            give back "}"
        end
        if h8_name is "\\" then
            give back "|"
        end
        if h8_name is ";" then
            give back ":"
        end
        if h8_name is "'" then
            give back "\""
        end
        if h8_name is "," then
            give back "<"
        end
        if h8_name is "." then
            give back ">"
        end
        if h8_name is "/" then
            give back "?"
        end
        if h8_name is "space" then
            give back " "
        end
        if h8_name is "enter" then
            give back "\n"
        end
        if h8_name is "tab" then
            give back "\t"
        end
        if h8_name is "keypad_enter" then
            give back "\n"
        end
        give back ""
    end
    to pk_altgr_char(ag_name)
        if ag_name is "q" then
            give back "@"
        end
        if ag_name is "w" then
            give back "å"
        end
        if ag_name is "e" then
            give back "€"
        end
        if ag_name is "r" then
            give back "®"
        end
        if ag_name is "t" then
            give back "þ"
        end
        if ag_name is "y" then
            give back "ý"
        end
        if ag_name is "u" then
            give back "ú"
        end
        if ag_name is "i" then
            give back "í"
        end
        if ag_name is "o" then
            give back "ó"
        end
        if ag_name is "p" then
            give back "ö"
        end
        if ag_name is "a" then
            give back "á"
        end
        if ag_name is "s" then
            give back "ß"
        end
        if ag_name is "d" then
            give back "ð"
        end
        if ag_name is "f" then
            give back "ƒ"
        end
        if ag_name is "g" then
            give back "©"
        end
        if ag_name is "h" then
            give back "ħ"
        end
        if ag_name is "j" then
            give back "£"
        end
        if ag_name is "k" then
            give back "€"
        end
        if ag_name is "l" then
            give back "ø"
        end
        if ag_name is "z" then
            give back "ž"
        end
        if ag_name is "x" then
            give back "×"
        end
        if ag_name is "c" then
            give back "ç"
        end
        if ag_name is "v" then
            give back "√"
        end
        if ag_name is "b" then
            give back "β"
        end
        if ag_name is "n" then
            give back "ñ"
        end
        if ag_name is "m" then
            give back "µ"
        end
        if ag_name is "1" then
            give back "¡"
        end
        if ag_name is "2" then
            give back "@"
        end
        if ag_name is "3" then
            give back "£"
        end
        if ag_name is "4" then
            give back "$"
        end
        if ag_name is "5" then
            give back "€"
        end
        if ag_name is "6" then
            give back "^"
        end
        if ag_name is "7" then
            give back "{"
        end
        if ag_name is "8" then
            give back "["
        end
        if ag_name is "9" then
            give back "]"
        end
        if ag_name is "0" then
            give back "}"
        end
        if ag_name is "-" then
            give back "¥"
        end
        if ag_name is "=" then
            give back "±"
        end
        if ag_name is "[" then
            give back "“"
        end
        if ag_name is "]" then
            give back "”"
        end
        if ag_name is ";" then
            give back "¶"
        end
        if ag_name is "'" then
            give back "´"
        end
        if ag_name is "\\" then
            give back "¬"
        end
        if ag_name is "," then
            give back "«"
        end
        if ag_name is "." then
            give back "»"
        end
        if ag_name is "/" then
            give back "¿"
        end
        if ag_name is "space" then
            give back " "
        end
        give back ""
    end
    constant PS2_SET2_NAMES to ["", "f9", "", "f5", "f3", "f1", "f2", "f12", "", "f10", "f8", "f6", "f4", "tab", "`", "", "", "left_alt", "left_shift", "", "left_ctrl", "q", "1", "", "", "", "z", "s", "a", "w", "2", "", "", "c", "x", "d", "e", "4", "3", "", "", "space", "v", "f", "t", "r", "5", "", "", "n", "b", "h", "g", "y", "6", "", "", "", "m", "j", "u", "7", "8", "", "", ",", "k", "i", "o", "0", "9", "", "", ".", "/", "l", ";", "p", "-", "", "", "", "'", "", "[", "=", "", "", "caps_lock", "right_shift", "enter", "]", "", "\\", "", "", "", "", "", "", "", "", "backspace", "", "", "keypad_1", "", "keypad_4", "keypad_7", "", "", "", "keypad_0", "keypad_decimal", "keypad_2", "keypad_5", "keypad_6", "keypad_8", "escape", "num_lock", "", "keypad_add", "keypad_3", "keypad_sub", "keypad_mul", "keypad_9", "scroll_lock", ""]
    constant PS2_SET1_KEYPAD_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_7", "keypad_8", "keypad_9", "", "keypad_4", "keypad_5", "keypad_6", "", "keypad_1", "keypad_2", "keypad_3", "keypad_0", "keypad_decimal", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    constant PS2_SET2_EXT_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "right_alt", "", "", "right_ctrl", "", "", "", "", "", "", "", "", "", "", "left_gui", "", "", "", "", "", "", "", "right_gui", "", "", "", "", "", "", "", "menu", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_div", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_enter", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "end", "", "left", "home", "", "", "", "insert", "delete", "down", "clear", "right", "up", "", "", "", "", "page_down", "", "", "page_up", "", ""]
    constant PS2_SET1_NAMES to ["", "escape", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "backspace", "tab", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[", "]", "enter", "left_ctrl", "a", "s", "d", "f", "g", "h", "j", "k", "l", ";", "'", "`", "left_shift", "\\", "z", "x", "c", "v", "b", "n", "m", ",", ".", "/", "right_shift", "keypad_mul", "left_alt", "space", "caps_lock", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9", "f10", "num_lock", "scroll_lock", "home", "up", "page_up", "keypad_sub", "left", "clear", "right", "keypad_add", "end", "down", "page_down", "insert", "delete", "", "", "", "f11", "f12", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    constant PS2_SET1_EXT_NAMES to ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_enter", "right_ctrl", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "keypad_div", "", "", "right_alt", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "home", "up", "page_up", "", "left", "", "right", "", "end", "down", "page_down", "insert", "delete", "", "", "", "", "", "", "", "left_gui", "right_gui", "menu", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    to pk_copy_name_table(cnt_value)
        set cnt_out to []
        if is_list(cnt_value) is no then
            give back cnt_out
        end
        set cnt_i to 0
        while cnt_i < length(cnt_value)
            append("cnt_out", cnt_value[cnt_i])
            set cnt_i to cnt_i + 1
        end
        give back cnt_out
    end
    to pk_event_byte_len(eb_value)
        if eb_value is nothing then
            give back 0
        end
        if is_record(eb_value) is no then
            give back 1
        end
        set eb_text to ""
        if is_text(eb_value.text) is yes then
            set eb_text to eb_value.text
        end
        set eb_bytes to pk_text_byte_len(eb_text)
        if eb_bytes < 1 then
            set eb_bytes to 1
        end
        give back eb_bytes
    end
    to pk_event_list_byte_len(el_value)
        if is_list(el_value) is no then
            give back 0
        end
        set el_total to 0
        set el_i to 0
        while el_i < length(el_value)
            set el_total to pk_sat_add(el_total, pk_event_byte_len(el_value[el_i]))
            set el_i to el_i + 1
        end
        give back el_total
    end
    to pk_text_list_byte_len(tl_value)
        if is_list(tl_value) is no then
            give back 0
        end
        set tl_total to 0
        set tl_i to 0
        while tl_i < length(tl_value)
            set tl_total to pk_sat_add(tl_total, pk_text_byte_len(tl_value[tl_i]))
            set tl_i to tl_i + 1
        end
        give back tl_total
    end
    to pk_set2_names()
        give back pk_copy_name_table(PS2_SET2_NAMES)
    end
    to pk_set1_keypad_names()
        give back pk_copy_name_table(PS2_SET1_KEYPAD_NAMES)
    end
    to pk_set2_ext_names()
        give back pk_copy_name_table(PS2_SET2_EXT_NAMES)
    end
    to pk_set1_names()
        give back pk_copy_name_table(PS2_SET1_NAMES)
    end
    to pk_set1_ext_names()
        give back pk_copy_name_table(PS2_SET1_EXT_NAMES)
    end
    to controller_new()
        give back {kind: "i8042", config: 0, out: [], out_index: 0, response_flags: [], pending: "", command_count: 0, data_writes: 0, commands: 0, reads: 0, writes: 0, irqs: 0, dropped: 0, acks: 0, irq_level: 0, overrun: no, bat_pending: no, irq_enabled: no, keyboard_enabled: yes, aux_enabled: no, self_test_ok: no, self_test_pending: no, bat_response_pending: no, last_command: 0, last_was_command: no, self_test_fail: no, self_test_value: nothing}
    end
    to new_controller()
        give back controller_new()
    end
    to ps2_new()
        give back controller_new()
    end
    to pk_is_controller(pc_value)
        if pc_value is nothing then
            give back no
        end
        if is_list(pc_value) is yes then
            give back no
        end
        if is_text(pc_value) is yes then
            give back no
        end
        if is_number(pc_value) is yes then
            give back no
        end
        if pc_value is yes then
            give back no
        end
        if pc_value is no then
            give back no
        end
        if pc_value.kind is not "i8042" then
            give back no
        end
        if is_list(pc_value.out) is no then
            give back no
        end
        if is_list(pc_value.response_flags) is no then
            give back no
        end
        if is_text(pc_value.pending) is no then
            give back no
        end
        if pk_is_count(pc_value.config) is no then
            give back no
        end
        if pk_is_count(pc_value.out_index) is no then
            give back no
        end
        if pk_is_count(pc_value.command_count) is no then
            give back no
        end
        if pk_is_count(pc_value.data_writes) is no then
            give back no
        end
        if pk_is_count(pc_value.commands) is no then
            give back no
        end
        if pk_is_count(pc_value.reads) is no then
            give back no
        end
        if pk_is_count(pc_value.writes) is no then
            give back no
        end
        if pk_is_count(pc_value.irqs) is no then
            give back no
        end
        if pk_is_count(pc_value.dropped) is no then
            give back no
        end
        if pk_is_count(pc_value.acks) is no then
            give back no
        end
        if pk_is_count(pc_value.irq_level) is no then
            give back no
        end
        if pk_is_count(pc_value.last_command) is no then
            give back no
        end
        if pk_is_bool(pc_value.overrun) is no then
            give back no
        end
        if pk_is_bool(pc_value.bat_pending) is no then
            give back no
        end
        if pk_is_bool(pc_value.irq_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.keyboard_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.aux_enabled) is no then
            give back no
        end
        if pk_is_bool(pc_value.self_test_ok) is no then
            give back no
        end
        if pk_is_bool(pc_value.self_test_pending) is no then
            give back no
        end
        if pk_is_bool(pc_value.bat_response_pending) is no then
            give back no
        end
        if pk_is_bool(pc_value.last_was_command) is no then
            give back no
        end
        if pk_is_bool(pc_value.self_test_fail) is no then
            give back no
        end
        if pc_value.self_test_value is not nothing and pk_is_byte(pc_value.self_test_value) is no then
            give back no
        end
        give back yes
    end
    to pk_controller_shape(cs_value)
        if is_record(cs_value) is no then
            give back no
        end
        if cs_value.kind is not "i8042" then
            give back no
        end
        give back yes
    end
    to pk_controller_raw_copy(rc_controller)
        if pk_controller_shape(rc_controller) is no then
            give back controller_new()
        end
        give back {kind: "i8042", config: rc_controller.config, out: rc_controller.out, out_index: rc_controller.out_index, response_flags: rc_controller.response_flags, pending: rc_controller.pending, command_count: rc_controller.command_count, data_writes: rc_controller.data_writes, commands: rc_controller.commands, reads: rc_controller.reads, writes: rc_controller.writes, irqs: rc_controller.irqs, dropped: rc_controller.dropped, acks: rc_controller.acks, irq_level: rc_controller.irq_level, overrun: rc_controller.overrun, bat_pending: rc_controller.bat_pending, irq_enabled: rc_controller.irq_enabled, keyboard_enabled: rc_controller.keyboard_enabled, aux_enabled: rc_controller.aux_enabled, self_test_ok: rc_controller.self_test_ok, self_test_pending: rc_controller.self_test_pending, bat_response_pending: rc_controller.bat_response_pending, last_command: rc_controller.last_command, last_was_command: rc_controller.last_was_command, self_test_fail: rc_controller.self_test_fail, self_test_value: rc_controller.self_test_value}
    end
    to pk_controller_sane(cs_value)
        if pk_controller_shape(cs_value) is no then
            give back controller_new()
        end
        set cs_value to pk_controller_raw_copy(cs_value)
        if pk_is_bool(cs_value.self_test_fail) is no then
            set cs_value.self_test_fail to no
        end
        if pk_is_byte(cs_value.self_test_value) is no then
            set cs_value.self_test_value to nothing
        end
        set cs_value.config to pk_byte_wrap(pk_ensure_count(cs_value.config))
        set cs_value.pending to pk_ensure_text(cs_value.pending)
        set cs_value.command_count to pk_ensure_count(cs_value.command_count)
        set cs_value.data_writes to pk_ensure_count(cs_value.data_writes)
        set cs_value.commands to pk_ensure_count(cs_value.commands)
        set cs_value.reads to pk_ensure_count(cs_value.reads)
        set cs_value.writes to pk_ensure_count(cs_value.writes)
        set cs_value.irqs to pk_ensure_count(cs_value.irqs)
        set cs_value.dropped to pk_ensure_count(cs_value.dropped)
        set cs_value.acks to pk_ensure_count(cs_value.acks)
        set cs_value.irq_level to pk_ensure_count(cs_value.irq_level)
        set cs_value.last_command to pk_ensure_count(cs_value.last_command)
        set cs_value.out to pk_ensure_list(cs_value.out)
        set cs_value.response_flags to pk_ensure_list(cs_value.response_flags)
        set cs_flags_aligned to no
        set cs_was_desynced to no
        if length(cs_value.out) is length(cs_value.response_flags) then
            set cs_flags_aligned to yes
        else
            set cs_was_desynced to yes
        end
        if length(cs_value.out) > PS2_SCAN_CAP then
            set cs_out_scan_excess to length(cs_value.out) - PS2_SCAN_CAP
            set cs_value.out to pk_head_list(cs_value.out, PS2_SCAN_CAP)
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_scan_excess)
            set cs_value.overrun to yes
        end
        if length(cs_value.response_flags) > PS2_SCAN_CAP then
            set cs_value.response_flags to pk_head_list(cs_value.response_flags, PS2_SCAN_CAP)
        end
        set cs_value.response_flags to pk_normalize_flags(cs_value.response_flags)
        set cs_out_fixed to []
        set cs_flags_fixed to []
        set cs_out_bad to 0
        set cs_out_i to 0
        while cs_out_i < length(cs_value.out)
            set cs_item to cs_value.out[cs_out_i]
            set cs_item_ok to no
            if is_number(cs_item) is yes then
                if floor(cs_item) is cs_item then
                    set cs_item_ok to yes
                end
            end
            if cs_item_ok is yes and pk_is_byte(cs_item) is yes then
                append("cs_out_fixed", floor(cs_item))
                if cs_flags_aligned is yes then
                    append("cs_flags_fixed", cs_value.response_flags[cs_out_i])
                end
            else
                set cs_out_bad to cs_out_bad + 1
                if cs_flags_aligned is no then
                    append("cs_out_fixed", 0)
                end
            end
            set cs_out_i to cs_out_i + 1
        end
        if cs_out_bad > 0 then
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_bad)
            set cs_value.overrun to yes
        end
        set cs_value.out to cs_out_fixed
        if cs_flags_aligned is yes then
            set cs_value.response_flags to cs_flags_fixed
        end
        set cs_value.out_index to pk_clamped_index(cs_value.out_index, length(cs_value.out))
        if length(cs_value.out) is length(cs_value.response_flags) and cs_value.out_index > 0 then
            set cs_value.out to pk_tail_list(cs_value.out, cs_value.out_index)
            set cs_value.response_flags to pk_tail_list(cs_value.response_flags, cs_value.out_index)
            set cs_value.out_index to 0
        end
        if length(cs_value.out) > PS2_OUT_CAP then
            set cs_out_excess to length(cs_value.out) - PS2_OUT_CAP
            set cs_value.out to pk_head_list(cs_value.out, PS2_OUT_CAP)
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_out_excess)
            set cs_value.overrun to yes
            set cs_value.out_index to pk_clamped_index(cs_value.out_index, length(cs_value.out))
        end
        if length(cs_value.response_flags) > PS2_OUT_CAP then
            set cs_value.response_flags to pk_head_list(cs_value.response_flags, PS2_OUT_CAP)
        end
        if cs_was_desynced is yes and length(cs_value.out) is length(cs_value.response_flags) then
            set cs_force_drop to length(cs_value.out) - cs_value.out_index
            set cs_value.dropped to pk_sat_add(cs_value.dropped, cs_force_drop)
            if cs_force_drop > 0 then
                set cs_value.overrun to yes
            end
            set cs_value.out to []
            set cs_value.response_flags to []
            set cs_value.out_index to 0
        end
        if pk_is_bool(cs_value.overrun) is no then
            set cs_value.overrun to no
        end
        if pk_is_bool(cs_value.bat_pending) is no then
            set cs_value.bat_pending to no
        end
        if pk_is_bool(cs_value.irq_enabled) is no then
            set cs_value.irq_enabled to no
        end
        if pk_is_bool(cs_value.keyboard_enabled) is no then
            set cs_value.keyboard_enabled to no
        end
        if pk_is_bool(cs_value.aux_enabled) is no then
            set cs_value.aux_enabled to no
        end
        if pk_is_bool(cs_value.self_test_ok) is no then
            set cs_value.self_test_ok to no
        end
        if pk_is_bool(cs_value.self_test_pending) is no then
            set cs_value.self_test_pending to no
        end
        if pk_is_bool(cs_value.bat_response_pending) is no then
            set cs_value.bat_response_pending to no
        end
        if pk_is_bool(cs_value.last_was_command) is no then
            set cs_value.last_was_command to no
        end
        if cs_value.pending is not "" and cs_value.pending is not "write_config" and cs_value.pending is not "write_kbd_out" and cs_value.pending is not "write_aux_out" and cs_value.pending is not "set_leds" then
            set cs_value.pending to ""
            set cs_value.dropped to pk_sat_inc(cs_value.dropped)
        end
        give back cs_value
    end
    to pk_ensure_controller(ec_value)
        give back pk_controller_sane(ec_value)
    end
    to pk_copy_list_deep_at(dl_value, dl_depth)
        if is_list(dl_value) is no then
            give back dl_value
        end
        if dl_depth >= PS2_COPY_DEPTH_CAP then
            give back []
        end
        set dl_flat_out to []
        set dl_flat_nodes to 1
        set dl_flat_bytes to 0
        set dl_flat_len to length(dl_value)
        if dl_flat_len > PS2_SCAN_CAP then
            set dl_flat_len to PS2_SCAN_CAP
        end
        set dl_flat_i to 0
        set dl_has_nested to no
        while dl_flat_i < dl_flat_len and dl_has_nested is no
            if dl_flat_nodes >= PS2_COPY_NODE_CAP or dl_flat_bytes >= PS2_COPY_BYTE_CAP then
                set dl_flat_i to dl_flat_len
            else
                set dl_flat_item to dl_value[dl_flat_i]
                if is_list(dl_flat_item) is yes then
                    set dl_has_nested to yes
                else
                    set dl_flat_leaf to dl_flat_item
                    if is_text(dl_flat_leaf) is yes and dl_flat_leaf is not "" then
                        set dl_flat_leaf_b to length(bytes_from_text(dl_flat_leaf))
                        set dl_flat_room to PS2_COPY_BYTE_CAP - dl_flat_bytes
                        if dl_flat_leaf_b > dl_flat_room then
                            set dl_flat_leaf_b to dl_flat_room
                            set dl_flat_leaf to pk_cap_text(dl_flat_leaf, dl_flat_leaf_b)
                        end
                        set dl_flat_bytes to dl_flat_bytes + dl_flat_leaf_b
                    end
                    append("dl_flat_out", dl_flat_leaf)
                    set dl_flat_nodes to dl_flat_nodes + 1
                    set dl_flat_i to dl_flat_i + 1
                end
            end
        end
        if dl_has_nested is no then
            give back dl_flat_out
        end
        set dl_stack to [{src: dl_value, out: [], idx: 0, depth: dl_depth}]
        set dl_nodes to 1
        set dl_bytes to 0
        while length(dl_stack) > 0
            set dl_top to length(dl_stack) - 1
            set dl_frame to dl_stack[dl_top]
            set dl_frame_len to length(dl_frame.src)
            if dl_frame_len > PS2_SCAN_CAP then
                set dl_frame_len to PS2_SCAN_CAP
            end
            if dl_frame.idx >= dl_frame_len or dl_nodes >= PS2_COPY_NODE_CAP or dl_bytes >= PS2_COPY_BYTE_CAP then
                if dl_top is 0 then
                    give back dl_frame.out
                end
                set dl_parent to dl_stack[dl_top - 1]
                set dl_parent_out to dl_parent.out
                append("dl_parent_out", dl_frame.out)
                set dl_parent.out to dl_parent_out
                set dl_stack to pk_list_set(dl_stack, dl_top - 1, dl_parent)
                set dl_stack to pk_head_list(dl_stack, dl_top)
            else
                set dl_item to dl_frame.src[dl_frame.idx]
                set dl_frame.idx to dl_frame.idx + 1
                if is_list(dl_item) is yes and dl_frame.depth + 1 < PS2_COPY_DEPTH_CAP then
                    set dl_stack to pk_list_set(dl_stack, dl_top, dl_frame)
                    append("dl_stack", {src: dl_item, out: [], idx: 0, depth: dl_frame.depth + 1})
                    set dl_nodes to dl_nodes + 1
                else
                    if is_list(dl_item) is yes then
                        set dl_frame_out to dl_frame.out
                        append("dl_frame_out", [])
                        set dl_frame.out to dl_frame_out
                        set dl_stack to pk_list_set(dl_stack, dl_top, dl_frame)
                        set dl_nodes to dl_nodes + 1
                    else
                        set dl_leaf to dl_item
                        if is_text(dl_leaf) is yes then
                            set dl_leaf_bytes to length(bytes_from_text(dl_leaf))
                            set dl_room to PS2_COPY_BYTE_CAP - dl_bytes
                            if dl_leaf_bytes > dl_room then
                                set dl_leaf_bytes to dl_room
                                set dl_leaf to pk_cap_text(dl_leaf, dl_leaf_bytes)
                            end
                            set dl_bytes to dl_bytes + dl_leaf_bytes
                        end
                        set dl_frame_out2 to dl_frame.out
                        append("dl_frame_out2", dl_leaf)
                        set dl_frame.out to dl_frame_out2
                        set dl_stack to pk_list_set(dl_stack, dl_top, dl_frame)
                        set dl_nodes to dl_nodes + 1
                    end
                end
            end
        end
        give back []
    end
    to pk_copy_list_deep(dl_value)
        give back pk_copy_list_deep_at(dl_value, 0)
    end
    to pk_copy_table_capped(dt_value)
        if is_list(dt_value) is no then
            give back []
        end
        set dt_head to pk_head_list(dt_value, PS2_NAME_TABLE_CAP)
        set dt_simple to yes
        set dt_i to 0
        while dt_i < length(dt_head)
            set dt_item to dt_head[dt_i]
            if is_list(dt_item) is yes then
                set dt_simple to no
                set dt_i to length(dt_head)
            else
                if is_text(dt_item) is yes then
                    if length(dt_item) > 128 then
                        set dt_simple to no
                        set dt_i to length(dt_head)
                    else
                        set dt_i to dt_i + 1
                    end
                else
                    set dt_i to dt_i + 1
                end
            end
        end
        if dt_simple is yes then
            give back dt_head
        end
        give back pk_copy_list_deep_at(dt_head, 0)
    end
    to pk_queue_copy_capped(qc_items, qc_index)
        if is_list(qc_items) is no then
            give back {items: [], index: 0}
        end
        set qc_list to qc_items
        set qc_idx to pk_clamped_index(qc_index, length(qc_list))
        if length(qc_list) > PS2_QUEUE_CAP then
            set qc_excess to length(qc_list) - PS2_QUEUE_CAP
            set qc_list to pk_tail_list(qc_list, qc_excess)
            if qc_idx > qc_excess then
                set qc_idx to qc_idx - qc_excess
            else
                set qc_idx to 0
            end
        end
        give back {items: pk_copy_list_deep_at(qc_list, 0), index: qc_idx}
    end
    to pk_copy_event(ce_value)
        if ce_value is nothing then
            give back nothing
        end
        if is_list(ce_value) is yes or is_text(ce_value) is yes or is_number(ce_value) is yes or ce_value is yes or ce_value is no then
            give back ce_value
        end
        give back {code: ce_value.code, raw: ce_value.raw, name: ce_value.name, scan_set: ce_value.scan_set, pressed: ce_value.pressed, extended: ce_value.extended, shift: ce_value.shift, ctrl: ce_value.ctrl, alt: ce_value.alt, caps: ce_value.caps, text: ce_value.text}
    end
    to pk_copy_event_list(el_value)
        if is_list(el_value) is no then
            give back el_value
        end
        set el_out to []
        set el_i to 0
        set el_len to length(el_value)
        if el_len > PS2_EVENT_CAP then
            set el_len to PS2_EVENT_CAP
        end
        while el_i < el_len
            append("el_out", pk_copy_event(el_value[el_i]))
            set el_i to el_i + 1
        end
        give back el_out
    end
    to pk_controller_copy(pc_ctrl)
        if pk_controller_shape(pc_ctrl) is no then
            give back controller_new()
        end
        set pc_out_src to pk_head_list(pk_ensure_list(pc_ctrl.out), PS2_SCAN_CAP)
        set pc_flags_src to pk_head_list(pk_ensure_list(pc_ctrl.response_flags), PS2_SCAN_CAP)
        give back {kind: "i8042", config: pc_ctrl.config, out: pk_copy_list_deep_at(pc_out_src, 0), out_index: pc_ctrl.out_index, response_flags: pk_copy_list_deep_at(pc_flags_src, 0), pending: pc_ctrl.pending, command_count: pc_ctrl.command_count, data_writes: pc_ctrl.data_writes, commands: pc_ctrl.commands, reads: pc_ctrl.reads, writes: pc_ctrl.writes, irqs: pc_ctrl.irqs, dropped: pc_ctrl.dropped, acks: pc_ctrl.acks, irq_level: pc_ctrl.irq_level, overrun: pc_ctrl.overrun, bat_pending: pc_ctrl.bat_pending, irq_enabled: pc_ctrl.irq_enabled, keyboard_enabled: pc_ctrl.keyboard_enabled, aux_enabled: pc_ctrl.aux_enabled, self_test_ok: pc_ctrl.self_test_ok, self_test_pending: pc_ctrl.self_test_pending, bat_response_pending: pc_ctrl.bat_response_pending, last_command: pc_ctrl.last_command, last_was_command: pc_ctrl.last_was_command, self_test_fail: pc_ctrl.self_test_fail, self_test_value: pc_ctrl.self_test_value}
    end
    to pk_controller_view(pc_ctrl)
        give back pk_controller_sane(pk_controller_copy(pc_ctrl))
    end
    to controller_has_output(c1_ctrl)
        if pk_controller_shape(c1_ctrl) is no then
            give back no
        end
        set c1_total to 0
        if is_list(c1_ctrl.out) is yes then
            set c1_total to length(c1_ctrl.out)
        end
        if c1_total > PS2_OUT_CAP then
            set c1_total to PS2_OUT_CAP
        end
        set c1_index to pk_clamped_index(c1_ctrl.out_index, c1_total)
        if c1_index < c1_total then
            give back yes
        end
        if pk_normalize_flag(c1_ctrl.bat_pending) is yes then
            give back yes
        end
        give back no
    end
    to controller_pending_output(c2_ctrl)
        if pk_controller_shape(c2_ctrl) is no then
            give back 0
        end
        set c2_total to 0
        if is_list(c2_ctrl.out) is yes then
            set c2_total to length(c2_ctrl.out)
        end
        if c2_total > PS2_OUT_CAP then
            set c2_total to PS2_OUT_CAP
        end
        set c2_index to pk_clamped_index(c2_ctrl.out_index, c2_total)
        set c2_pending to c2_total - c2_index
        if pk_normalize_flag(c2_ctrl.bat_pending) is yes then
            set c2_pending to c2_pending + 1
        end
        give back c2_pending
    end
    to controller_status(c3_ctrl)
        if pk_controller_shape(c3_ctrl) is no then
            give back 0
        end
        set c3_status to 0
        if pk_normalize_flag(c3_ctrl.self_test_ok) is yes then
            set c3_status to c3_status + PS2_STATUS_SYS
        end
        if controller_has_output(c3_ctrl) is yes then
            set c3_status to c3_status + PS2_STATUS_OBF
        end
        if pk_normalize_flag(c3_ctrl.overrun) is yes then
            set c3_status to c3_status + PS2_STATUS_OVERRUN
        end
        if pk_ensure_text(c3_ctrl.pending) is not "" then
            set c3_status to c3_status + PS2_STATUS_IBF
        end
        if pk_normalize_flag(c3_ctrl.keyboard_enabled) is no then
            set c3_status to c3_status + PS2_STATUS_KBD_LOCK
        end
        if pk_normalize_flag(c3_ctrl.last_was_command) is yes then
            set c3_status to c3_status + PS2_STATUS_CMD
        end
        give back c3_status
    end
    to controller_read_status(c4_ctrl)
        set c4_ctrl to pk_ensure_controller(c4_ctrl)
        set c4_status to controller_status(c4_ctrl)
        set c4_ctrl.reads to pk_sat_inc(c4_ctrl.reads)
        give back {ok: yes, controller: c4_ctrl, value: c4_status, reason: "ok"}
    end
    to controller_irq_line(c8_ctrl)
        if pk_controller_shape(c8_ctrl) is no then
            give back 0
        end
        if pk_normalize_flag(c8_ctrl.irq_enabled) is no then
            give back 0
        end
        if pk_normalize_flag(c8_ctrl.keyboard_enabled) is no then
            give back 0
        end
        if controller_has_output(c8_ctrl) is yes then
            give back 1
        end
        give back 0
    end
    to controller_note_irq_ready(c5a_ctrl)
        if pk_is_controller(c5a_ctrl) is no then
            set c5a_ctrl to pk_controller_sane(c5a_ctrl)
        end
        set c5a_line to controller_irq_line(c5a_ctrl)
        if c5a_line is 1 and c5a_ctrl.irq_level is 0 then
            set c5a_ctrl.irqs to pk_sat_inc(c5a_ctrl.irqs)
        end
        set c5a_ctrl.irq_level to c5a_line
        give back c5a_ctrl
    end
    to controller_note_irq(c5a_ctrl)
        set c5a_ctrl to pk_ensure_controller(c5a_ctrl)
        give back controller_note_irq_ready(c5a_ctrl)
    end
    to controller_try_push_marked_ready(c5_ctrl, c5_value, c5_response)
        if pk_is_byte(c5_value) is no then
            set c5_ctrl.dropped to pk_sat_inc(c5_ctrl.dropped)
            give back {ok: no, controller: c5_ctrl, value: 0, reason: "bad_byte"}
        end
        set c5_ctrl.out to pk_ensure_list(c5_ctrl.out)
        set c5_ctrl.response_flags to pk_ensure_list(c5_ctrl.response_flags)
        set c5_index to pk_clamped_index(c5_ctrl.out_index, length(c5_ctrl.out))
        set c5_ctrl.out_index to c5_index
        if length(c5_ctrl.out) - c5_index >= PS2_OUT_CAP then
            set c5_ctrl.overrun to yes
            set c5_ctrl.dropped to pk_sat_inc(c5_ctrl.dropped)
            set c5_ctrl to controller_note_irq_ready(c5_ctrl)
            give back {ok: no, controller: c5_ctrl, value: 0, reason: "overrun"}
        end
        set c5_new_out to pk_ensure_list(c5_ctrl.out)
        append("c5_new_out", floor(c5_value))
        set c5_ctrl.out to c5_new_out
        set c5_new_flags to pk_ensure_list(c5_ctrl.response_flags)
        append("c5_new_flags", pk_normalize_flag(c5_response))
        set c5_ctrl.response_flags to c5_new_flags
        set c5_ctrl to controller_note_irq_ready(c5_ctrl)
        give back {ok: yes, controller: c5_ctrl, value: floor(c5_value), reason: "ok"}
    end
    to controller_try_push_marked(c5_ctrl, c5_value, c5_response)
        set c5_ctrl to pk_ensure_controller(c5_ctrl)
        give back controller_try_push_marked_ready(c5_ctrl, c5_value, c5_response)
    end
    to controller_try_push_output_ready(c5_ctrl, c5_value)
        if c5_ctrl.keyboard_enabled is no then
            if pk_is_byte(c5_value) is yes then
                set c5_ctrl.dropped to pk_sat_inc(c5_ctrl.dropped)
                give back {ok: no, controller: c5_ctrl, value: 0, reason: "keyboard_disabled"}
            end
        end
        give back controller_try_push_marked_ready(c5_ctrl, c5_value, no)
    end
    to controller_try_push_output(c5_ctrl, c5_value)
        set c5_ctrl to pk_ensure_controller(c5_ctrl)
        give back controller_try_push_output_ready(c5_ctrl, c5_value)
    end
    to controller_try_push_response(c5r_ctrl, c5r_value)
        set c5r_ctrl to pk_ensure_controller(c5r_ctrl)
        give back controller_try_push_marked_ready(c5r_ctrl, c5r_value, yes)
    end
    to controller_push_output(c5p_ctrl, c5p_value)
        set c5p_result to controller_try_push_output(c5p_ctrl, c5p_value)
        give back c5p_result.controller
    end
    to controller_read_data_sane(c6_ctrl, c6_pre_desync)
        set c6_ctrl.out to pk_ensure_list(c6_ctrl.out)
        if is_list(c6_ctrl.response_flags) is no then
            set c6_ctrl.response_flags to []
        end
        set c6_ctrl.response_flags to pk_normalize_flags(c6_ctrl.response_flags)
        set c6_index to pk_clamped_index(c6_ctrl.out_index, length(c6_ctrl.out))
        set c6_ctrl.out_index to c6_index
        if c6_pre_desync is yes then
            set c6_pre_desync_dropped to length(c6_ctrl.out) - c6_index
            set c6_ctrl.dropped to pk_sat_add(c6_ctrl.dropped, c6_pre_desync_dropped)
            if c6_pre_desync_dropped > 0 then
                set c6_ctrl.overrun to yes
            end
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            set c6_ctrl.reads to pk_sat_inc(c6_ctrl.reads)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "bad_controller_state", response: no}
        end
        if length(c6_ctrl.response_flags) is not length(c6_ctrl.out) then
            set c6_desync_dropped to length(c6_ctrl.out) - c6_index
            set c6_ctrl.dropped to pk_sat_add(c6_ctrl.dropped, c6_desync_dropped)
            if c6_desync_dropped > 0 then
                set c6_ctrl.overrun to yes
            end
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            set c6_ctrl.reads to pk_sat_inc(c6_ctrl.reads)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "bad_controller_state", response: no}
        end
        if c6_index >= length(c6_ctrl.out) then
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
            if c6_ctrl.bat_pending is yes then
                set c6_ctrl.bat_pending to no
                set c6_ctrl.self_test_ok to yes
                set c6_ctrl.reads to pk_sat_inc(c6_ctrl.reads)
                set c6_ctrl to controller_note_irq_ready(c6_ctrl)
                give back {ok: yes, controller: c6_ctrl, value: PS2_BAT, reason: "bat", response: yes}
            end
            set c6_ctrl to controller_note_irq_ready(c6_ctrl)
            set c6_ctrl.reads to pk_sat_inc(c6_ctrl.reads)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "empty", response: no}
        end
        set c6_response to no
        if c6_index < length(c6_ctrl.response_flags) then
            set c6_response to pk_normalize_flag(c6_ctrl.response_flags[c6_index])
        end
        set c6_value to c6_ctrl.out[c6_index]
        set c6_ctrl.out_index to c6_index + 1
        set c6_ctrl.reads to pk_sat_inc(c6_ctrl.reads)
        if pk_is_byte(c6_value) is no then
            set c6_ctrl.dropped to pk_sat_inc(c6_ctrl.dropped)
            set c6_ctrl.overrun to yes
            if c6_ctrl.out_index >= length(c6_ctrl.out) then
                set c6_ctrl.out to []
                set c6_ctrl.response_flags to []
                set c6_ctrl.out_index to 0
            end
            set c6_ctrl to controller_note_irq_ready(c6_ctrl)
            give back {ok: no, controller: c6_ctrl, value: 0, reason: "bad_byte", response: no}
        end
        set c6_ctrl.overrun to no
        if c6_response is yes and c6_ctrl.self_test_pending is yes then
            set c6_ctrl.self_test_pending to no
            if c6_value is PS2_SELFTEST_OK then
                set c6_ctrl.self_test_ok to yes
            else
                set c6_ctrl.self_test_ok to no
            end
        end
        if c6_response is yes and c6_ctrl.bat_response_pending is yes then
            set c6_ctrl.bat_response_pending to no
            if c6_value is PS2_BAT then
                set c6_ctrl.self_test_ok to yes
            else
                set c6_ctrl.self_test_ok to no
            end
        end
        if c6_ctrl.out_index >= length(c6_ctrl.out) then
            set c6_ctrl.out to []
            set c6_ctrl.response_flags to []
            set c6_ctrl.out_index to 0
        end
        if c6_ctrl.bat_pending is yes then
            set c6_ctrl.bat_pending to no
            set c6_bat to controller_try_push_marked_ready(c6_ctrl, PS2_BAT, yes)
            set c6_ctrl to c6_bat.controller
            if c6_bat.ok is yes then
                set c6_ctrl.bat_response_pending to yes
            end
        end
        set c6_ctrl to controller_note_irq_ready(c6_ctrl)
        give back {ok: yes, controller: c6_ctrl, value: c6_value, reason: "ok", response: c6_response}
    end
    to controller_read_data(c6_ctrl)
        set c6_pre_desync to no
        if pk_controller_shape(c6_ctrl) is yes then
            if is_list(c6_ctrl.out) is yes and is_list(c6_ctrl.response_flags) is yes then
                if length(c6_ctrl.out) is not length(c6_ctrl.response_flags) then
                    set c6_pre_desync to yes
                end
            end
        end
        set c6_ctrl to pk_ensure_controller(c6_ctrl)
        give back controller_read_data_sane(c6_ctrl, c6_pre_desync)
    end
    to controller_read_data_ready(c6_ctrl)
        if pk_is_controller(c6_ctrl) is no then
            set c6_ctrl to pk_controller_sane(c6_ctrl)
        end
        set c6r_pre_desync to no
        if is_list(c6_ctrl.out) is yes and is_list(c6_ctrl.response_flags) is yes then
            if length(c6_ctrl.out) is not length(c6_ctrl.response_flags) then
                set c6r_pre_desync to yes
            end
        end
        give back controller_read_data_sane(c6_ctrl, c6r_pre_desync)
    end
    to pk_controller_command_supported(cc_cmd)
        if cc_cmd is PS2_CMD_READ_CONFIG then
            give back yes
        end
        if cc_cmd is PS2_CMD_WRITE_CONFIG then
            give back yes
        end
        if cc_cmd is PS2_CMD_SELF_TEST then
            give back yes
        end
        if cc_cmd is PS2_CMD_IFACE_TEST then
            give back yes
        end
        if cc_cmd is PS2_CMD_DISABLE_KBD then
            give back yes
        end
        if cc_cmd is PS2_CMD_ENABLE_KBD then
            give back yes
        end
        if cc_cmd is PS2_CMD_WRITE_KBD_OUT then
            give back yes
        end
        if cc_cmd is PS2_CMD_WRITE_AUX_OUT then
            give back yes
        end
        if cc_cmd is PS2_CMD_RESET then
            give back yes
        end
        give back no
    end
    to controller_command(c9_ctrl, c9_command)
        set c9_ctrl to pk_ensure_controller(c9_ctrl)
        if pk_is_byte(c9_command) is no then
            set c9_ctrl.dropped to pk_sat_inc(c9_ctrl.dropped)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_command"}
        end
        if c9_ctrl.pending is not "" then
            set c9_ctrl.dropped to pk_sat_inc(c9_ctrl.dropped)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "command_pending"}
        end
        set c9_cmd to floor(c9_command)
        if c9_cmd is PS2_CMD_WRITE_KBD_IN then
            set c9_ctrl.dropped to pk_sat_inc(c9_ctrl.dropped)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "unsupported_command"}
        end
        if pk_controller_command_supported(c9_cmd) is no then
            set c9_ctrl.dropped to pk_sat_inc(c9_ctrl.dropped)
            give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_command"}
        end
        set c9_ctrl.commands to pk_sat_inc(c9_ctrl.commands)
        set c9_ctrl.last_command to c9_cmd
        set c9_ctrl.last_was_command to yes
        if c9_cmd is PS2_CMD_READ_CONFIG then
            set c9_push to controller_try_push_marked_ready(c9_ctrl, c9_ctrl.config, yes)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                give back {ok: no, controller: c9_ctrl, response: c9_ctrl.config, reason: c9_push.reason}
            end
            give back {ok: yes, controller: c9_ctrl, response: c9_ctrl.config, reason: "read_config"}
        end
        if c9_cmd is PS2_CMD_WRITE_CONFIG then
            set c9_ctrl.pending to "write_config"
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_config"}
        end
        if c9_cmd is PS2_CMD_SELF_TEST then
            set c9_self_value to PS2_SELFTEST_OK
            if pk_normalize_flag(c9_ctrl.self_test_fail) is yes then
                set c9_self_value to 0
            end
            if pk_is_byte(c9_ctrl.self_test_value) is yes then
                set c9_self_value to floor(c9_ctrl.self_test_value)
            end
            set c9_push to controller_try_push_marked_ready(c9_ctrl, c9_self_value, yes)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                give back {ok: no, controller: c9_ctrl, response: c9_self_value, reason: c9_push.reason}
            end
            set c9_ctrl.self_test_ok to no
            set c9_ctrl.self_test_pending to yes
            give back {ok: yes, controller: c9_ctrl, response: c9_self_value, reason: "self_test"}
        end
        if c9_cmd is PS2_CMD_IFACE_TEST then
            set c9_push to controller_try_push_marked_ready(c9_ctrl, PS2_IFACE_OK, yes)
            set c9_ctrl to c9_push.controller
            if c9_push.ok is no then
                give back {ok: no, controller: c9_ctrl, response: PS2_IFACE_OK, reason: c9_push.reason}
            end
            give back {ok: yes, controller: c9_ctrl, response: PS2_IFACE_OK, reason: "iface_test"}
        end
        if c9_cmd is PS2_CMD_DISABLE_KBD then
            set c9_ctrl.keyboard_enabled to no
            set c9_ctrl.config to pk_set_bit(c9_ctrl.config, 4, 1)
            set c9_ctrl to controller_note_irq_ready(c9_ctrl)
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "keyboard_disabled"}
        end
        if c9_cmd is PS2_CMD_ENABLE_KBD then
            set c9_ctrl.keyboard_enabled to yes
            set c9_ctrl.config to pk_set_bit(c9_ctrl.config, 4, 0)
            set c9_ctrl to controller_note_irq_ready(c9_ctrl)
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "keyboard_enabled"}
        end
        if c9_cmd is PS2_CMD_WRITE_KBD_OUT then
            set c9_ctrl.pending to "write_kbd_out"
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_kbd_out"}
        end
        if c9_cmd is PS2_CMD_WRITE_AUX_OUT then
            set c9_ctrl.pending to "write_aux_out"
            give back {ok: yes, controller: c9_ctrl, response: -1, reason: "pending_aux_out"}
        end
        if c9_cmd is PS2_CMD_RESET then
            set c9_reset_ctrl to c9_ctrl
            set c9_reset_ctrl.out to []
            set c9_reset_ctrl.response_flags to []
            set c9_reset_ctrl.out_index to 0
            set c9_reset_ctrl.overrun to no
            set c9_reset_ctrl.config to 0
            set c9_reset_ctrl.pending to ""
            set c9_reset_ctrl.irq_enabled to no
            set c9_reset_ctrl.keyboard_enabled to yes
            set c9_reset_ctrl.self_test_ok to no
            set c9_reset_ctrl.self_test_pending to no
            set c9_reset_ctrl.bat_response_pending to no
            set c9_reset_ctrl.bat_pending to yes
            set c9_push to controller_try_push_marked_ready(c9_reset_ctrl, PS2_ACK, yes)
            if c9_push.ok is no then
                give back {ok: no, controller: c9_ctrl, response: PS2_ACK, reason: c9_push.reason}
            end
            set c9_ctrl to c9_push.controller
            give back {ok: yes, controller: c9_ctrl, response: PS2_ACK, reason: "reset"}
        end
        set c9_ctrl.dropped to pk_sat_inc(c9_ctrl.dropped)
        give back {ok: no, controller: c9_ctrl, response: -1, reason: "bad_command"}
    end
    to controller_write_data(c10_ctrl, c10_value)
        set c10_ctrl to pk_ensure_controller(c10_ctrl)
        if pk_is_byte(c10_value) is no then
            set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
            give back {ok: no, controller: c10_ctrl, value: 0, reason: "bad_byte"}
        end
        set c10_byte to floor(c10_value)
        set c10_ctrl.writes to pk_sat_inc(c10_ctrl.writes)
        set c10_ctrl.data_writes to pk_sat_inc(c10_ctrl.data_writes)
        set c10_ctrl.last_was_command to no
        if c10_ctrl.pending is "write_config" then
            set c10_ctrl.config to c10_byte
            if pk_bit_value(c10_byte, 0) is 1 then
                set c10_ctrl.irq_enabled to yes
            else
                set c10_ctrl.irq_enabled to no
            end
            if pk_bit_value(c10_byte, 4) is 1 then
                set c10_ctrl.keyboard_enabled to no
            else
                set c10_ctrl.keyboard_enabled to yes
            end
            set c10_ctrl.pending to ""
            set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
            set c10_ctrl to controller_note_irq_ready(c10_ctrl)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_config"}
        end
        if c10_ctrl.pending is "write_kbd_out" then
            set c10_push to controller_try_push_output_ready(c10_ctrl, c10_byte)
            set c10_ctrl to c10_push.controller
            set c10_ctrl.pending to ""
            if c10_push.ok is no then
                give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: c10_push.reason}
            end
            set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_kbd_out"}
        end
        if c10_ctrl.pending is "write_aux_out" then
            set c10_ctrl.pending to ""
            if c10_ctrl.aux_enabled is no then
                set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
                give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "aux_disabled"}
            end
            set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "write_aux_out"}
        end
        if c10_ctrl.pending is "set_leds" then
            set c10_ctrl.pending to ""
            set c10_push_ack to controller_try_push_marked_ready(c10_ctrl, PS2_ACK, yes)
            set c10_ctrl to c10_push_ack.controller
            if c10_push_ack.ok is yes then
                set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
                give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "set_leds"}
            end
            set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
            give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "ack_dropped"}
        end
        if c10_ctrl.keyboard_enabled is no then
            set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
            give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "keyboard_disabled"}
        end
        if c10_byte is 237 then
            set c10_push_ack to controller_try_push_marked_ready(c10_ctrl, PS2_ACK, yes)
            set c10_ctrl to c10_push_ack.controller
            if c10_push_ack.ok is yes then
                set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
                set c10_ctrl.pending to "set_leds"
                give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "keyboard_command"}
            end
            set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
            give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "ack_dropped"}
        end
        set c10_push_ack to controller_try_push_marked_ready(c10_ctrl, PS2_ACK, yes)
        set c10_ctrl to c10_push_ack.controller
        if c10_push_ack.ok is yes then
            set c10_ctrl.acks to pk_sat_inc(c10_ctrl.acks)
            give back {ok: yes, controller: c10_ctrl, value: c10_byte, reason: "keyboard_command"}
        end
        set c10_ctrl.dropped to pk_sat_inc(c10_ctrl.dropped)
        give back {ok: no, controller: c10_ctrl, value: c10_byte, reason: "ack_dropped"}
    end
    to controller_receive_ready(c11_ctrl, c11_byte)
        if pk_is_controller(c11_ctrl) is no then
            set c11_ctrl to pk_controller_sane(c11_ctrl)
        end
        if pk_is_byte(c11_byte) is no then
            set c11_ctrl.dropped to pk_sat_inc(c11_ctrl.dropped)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: controller_irq_line(c11_ctrl), reason: "bad_byte"}
        end
        if c11_ctrl.keyboard_enabled is no then
            set c11_ctrl.dropped to pk_sat_inc(c11_ctrl.dropped)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: 0, reason: "keyboard_disabled"}
        end
        if controller_has_output(c11_ctrl) is yes then
            set c11_ctrl.overrun to yes
            set c11_ctrl.dropped to pk_sat_inc(c11_ctrl.dropped)
            give back {ok: no, controller: c11_ctrl, value: 0, irq: controller_irq_line(c11_ctrl), reason: "overrun"}
        end
        set c11_push to controller_try_push_output_ready(c11_ctrl, c11_byte)
        set c11_ctrl to c11_push.controller
        set c11_ctrl.last_was_command to no
        set c11_irq to controller_irq_line(c11_ctrl)
        give back {ok: c11_push.ok, controller: c11_ctrl, value: c11_push.value, irq: c11_irq, reason: c11_push.reason}
    end
    to controller_receive(c11_ctrl, c11_byte)
        set c11_ctrl to pk_ensure_controller(c11_ctrl)
        give back controller_receive_ready(c11_ctrl, c11_byte)
    end
    to controller_stats(c12_ctrl)
        set c12_ctrl to pk_controller_sane(pk_controller_copy(c12_ctrl))
        give back {commands: c12_ctrl.commands, data_writes: c12_ctrl.data_writes, reads: c12_ctrl.reads, writes: c12_ctrl.writes, irqs: c12_ctrl.irqs, dropped: c12_ctrl.dropped, acks: c12_ctrl.acks, pending_output: controller_pending_output(c12_ctrl), irq_enabled: c12_ctrl.irq_enabled, keyboard_enabled: c12_ctrl.keyboard_enabled, self_test_ok: c12_ctrl.self_test_ok, config: c12_ctrl.config}
    end
    to keyboard_new()
        give back {kind: "ps2-keyboard", controller: controller_new(), scancode_set: PS2_SCANCODE_SET, set_error: no, set1_names: pk_set1_names(), set1_ext_names: pk_set1_ext_names(), set1_keypad_names: pk_set1_keypad_names(), set2_names: pk_set2_names(), set2_ext_names: pk_set2_ext_names(), canon_tables: [], extended: no, break_pending: no, pause_remaining: 0, pause_expected: [], pause_buffer: [], pause_seq: [], shift: no, ctrl: no, alt: no, left_shift: no, right_shift: no, left_ctrl: no, right_ctrl: no, left_alt: no, right_alt: no, caps: no, num: no, num_explicit: no, scroll: no, init: no, init_reason: "", failed_closed: no, self_test: no, interface_ok: no, config: 0, leds: 0, led_writes: 0, bytes: 0, makes: 0, breaks: 0, unknown: 0, irqs: 0, handled: 0, reads: 0, dropped: 0, overflow: 0, inbox: [], led_pending: no, events: [], queue: [], queue_index: 0, typed: "", last_event: nothing}
    end
    to pk_closed_keyboard(ck_reason)
        set ck_keyboard to keyboard_new()
        set ck_keyboard.failed_closed to yes
        set ck_keyboard.set_error to yes
        set ck_keyboard.init to no
        set ck_keyboard.init_reason to pk_cap_text(ck_reason, PS2_REASON_CAP)
        set ck_keyboard.led_pending to no
        set ck_keyboard.shift to no
        set ck_keyboard.ctrl to no
        set ck_keyboard.alt to no
        set ck_keyboard.left_shift to no
        set ck_keyboard.right_shift to no
        set ck_keyboard.left_ctrl to no
        set ck_keyboard.right_ctrl to no
        set ck_keyboard.left_alt to no
        set ck_keyboard.right_alt to no
        set ck_keyboard.caps to no
        set ck_keyboard.num to no
        set ck_keyboard.num_explicit to no
        set ck_keyboard.scroll to no
        set ck_keyboard.leds to 0
        set ck_ctrl to ck_keyboard.controller
        set ck_ctrl.irq_enabled to no
        set ck_ctrl.keyboard_enabled to no
        set ck_ctrl.self_test_ok to no
        set ck_ctrl.self_test_pending to no
        set ck_ctrl.bat_pending to no
        set ck_ctrl.bat_response_pending to no
        set ck_ctrl.pending to ""
        set ck_ctrl.config to pk_set_bit(pk_set_bit(ck_ctrl.config, 0, 0), 4, 1)
        set ck_keyboard.config to ck_ctrl.config
        set ck_keyboard.controller to ck_ctrl
        give back ck_keyboard
    end
    to pk_keyboard_shape(ks_value)
        if is_record(ks_value) is no then
            give back no
        end
        if ks_value.kind is not "ps2-keyboard" then
            give back no
        end
        give back yes
    end
    to pk_keyboard_raw_copy(rk_keyboard)
        if pk_keyboard_shape(rk_keyboard) is no then
            give back keyboard_new()
        end
        give back {kind: "ps2-keyboard", controller: rk_keyboard.controller, scancode_set: rk_keyboard.scancode_set, set_error: rk_keyboard.set_error, set1_names: rk_keyboard.set1_names, set1_ext_names: rk_keyboard.set1_ext_names, set1_keypad_names: rk_keyboard.set1_keypad_names, set2_names: rk_keyboard.set2_names, set2_ext_names: rk_keyboard.set2_ext_names, canon_tables: rk_keyboard.canon_tables, extended: rk_keyboard.extended, break_pending: rk_keyboard.break_pending, pause_remaining: rk_keyboard.pause_remaining, pause_expected: rk_keyboard.pause_expected, pause_buffer: rk_keyboard.pause_buffer, pause_seq: rk_keyboard.pause_seq, shift: rk_keyboard.shift, ctrl: rk_keyboard.ctrl, alt: rk_keyboard.alt, left_shift: rk_keyboard.left_shift, right_shift: rk_keyboard.right_shift, left_ctrl: rk_keyboard.left_ctrl, right_ctrl: rk_keyboard.right_ctrl, left_alt: rk_keyboard.left_alt, right_alt: rk_keyboard.right_alt, caps: rk_keyboard.caps, num: rk_keyboard.num, num_explicit: rk_keyboard.num_explicit, scroll: rk_keyboard.scroll, init: rk_keyboard.init, init_reason: rk_keyboard.init_reason, failed_closed: rk_keyboard.failed_closed, self_test: rk_keyboard.self_test, interface_ok: rk_keyboard.interface_ok, config: rk_keyboard.config, leds: rk_keyboard.leds, led_writes: rk_keyboard.led_writes, bytes: rk_keyboard.bytes, makes: rk_keyboard.makes, breaks: rk_keyboard.breaks, unknown: rk_keyboard.unknown, irqs: rk_keyboard.irqs, handled: rk_keyboard.handled, reads: rk_keyboard.reads, dropped: rk_keyboard.dropped, overflow: rk_keyboard.overflow, inbox: rk_keyboard.inbox, led_pending: rk_keyboard.led_pending, events: rk_keyboard.events, queue: rk_keyboard.queue, queue_index: rk_keyboard.queue_index, typed: rk_keyboard.typed, last_event: rk_keyboard.last_event}
    end
    to pk_pause_sane(ps_keyboard)
        if pk_keyboard_shape(ps_keyboard) is no then
            give back keyboard_new()
        end
        set ps_keyboard to pk_keyboard_raw_copy(ps_keyboard)
        if ps_keyboard.pause_remaining is 0 then
            if is_list(ps_keyboard.pause_expected) is yes then
            if length(ps_keyboard.pause_expected) is 0 then
                if is_list(ps_keyboard.pause_buffer) is yes then
                    if length(ps_keyboard.pause_buffer) is 0 then
                        if is_list(ps_keyboard.pause_seq) is yes then
                            if length(ps_keyboard.pause_seq) is 0 then
                                give back ps_keyboard
                            end
                        end
                    end
                end
            end
        end
        end
        set ps_remaining to pk_ensure_count(ps_keyboard.pause_remaining)
        set ps_expected_result to pk_byte_list(ps_keyboard.pause_expected)
        set ps_buffer_result to pk_byte_list(ps_keyboard.pause_buffer)
        set ps_seq_result to pk_byte_list(ps_keyboard.pause_seq)
        set ps_expected to ps_expected_result.items
        set ps_buffer to ps_buffer_result.items
        set ps_seq to ps_seq_result.items
        set ps_valid to yes
        if ps_remaining > PS2_PAUSE_CAP then
            set ps_valid to no
        end
        if ps_expected_result.ok is no or ps_buffer_result.ok is no then
            set ps_valid to no
        end
        if ps_remaining is 0 then
            set ps_expected to []
            set ps_buffer to []
            set ps_seq to []
        else
            if ps_remaining is not length(ps_expected) then
                set ps_valid to no
            end
            if length(ps_buffer) + ps_remaining > PS2_PAUSE_CAP then
                set ps_valid to no
            end
            if ps_seq_result.ok is no then
                set ps_valid to no
            end
            if length(ps_seq) > 0 then
                if length(ps_seq) is not length(ps_buffer) + ps_remaining then
                    set ps_valid to no
                end
                set ps_i to 0
                while ps_i < length(ps_buffer) and ps_i < length(ps_seq)
                    if ps_buffer[ps_i] is not ps_seq[ps_i] then
                        set ps_valid to no
                    end
                    set ps_i to ps_i + 1
                end
                set ps_j to 0
                while ps_j < length(ps_expected) and length(ps_buffer) + ps_j < length(ps_seq)
                    if ps_seq[length(ps_buffer) + ps_j] is not ps_expected[ps_j] then
                        set ps_valid to no
                    end
                    set ps_j to ps_j + 1
                end
            end
        end
        if ps_valid is no then
            set ps_remaining to 0
            set ps_expected to []
            set ps_buffer to []
            set ps_seq to []
        end
        set ps_keyboard.pause_remaining to ps_remaining
        set ps_keyboard.pause_expected to ps_expected
        set ps_keyboard.pause_buffer to ps_buffer
        set ps_keyboard.pause_seq to ps_seq
        give back ps_keyboard
    end
    to pk_queue_pending(h3q_keyboard)
        if pk_keyboard_shape(h3q_keyboard) is no then
            give back 0
        end
        if is_list(h3q_keyboard.queue) is no then
            give back 0
        end
        set h3q_total to length(h3q_keyboard.queue)
        if h3q_total > PS2_QUEUE_CAP then
            set h3q_total to PS2_QUEUE_CAP
        end
        set h3q_index to pk_clamped_index(h3q_keyboard.queue_index, length(h3q_keyboard.queue))
        if h3q_index >= h3q_total then
            give back 0
        end
        give back h3q_total - h3q_index
    end
    to pk_queue_unread_bytes(h3ub_keyboard)
        if pk_keyboard_shape(h3ub_keyboard) is no then
            give back 0
        end
        if is_list(h3ub_keyboard.queue) is no then
            give back 0
        end
        set h3ub_total to length(h3ub_keyboard.queue)
        if h3ub_total > PS2_QUEUE_CAP then
            set h3ub_total to PS2_QUEUE_CAP
        end
        set h3ub_index to pk_clamped_index(h3ub_keyboard.queue_index, h3ub_total)
        set h3ub_bytes to 0
        while h3ub_index < h3ub_total and h3ub_bytes < PS2_TYPED_CAP
            set h3ub_entry to h3ub_keyboard.queue[h3ub_index]
            if is_text(h3ub_entry) is yes then
                set h3ub_add to length(bytes_from_text(h3ub_entry))
                if h3ub_add > PS2_QUEUE_ENTRY_CAP then
                    set h3ub_add to PS2_QUEUE_ENTRY_CAP
                end
                set h3ub_bytes to h3ub_bytes + h3ub_add
            else
                set h3ub_bytes to h3ub_bytes + 1
            end
            set h3ub_index to h3ub_index + 1
        end
        if h3ub_bytes > PS2_TYPED_CAP then
            set h3ub_bytes to PS2_TYPED_CAP
        end
        give back h3ub_bytes
    end
    to pk_queue_compact(h3c_keyboard)
        if pk_keyboard_shape(h3c_keyboard) is no then
            give back keyboard_new()
        end
        set h3c_queue to pk_ensure_list(h3c_keyboard.queue)
        set h3c_keyboard.queue to h3c_queue
        set h3c_total to length(h3c_queue)
        set h3c_index to pk_clamped_index(h3c_keyboard.queue_index, h3c_total)
        if h3c_index <= 0 then
            set h3c_keyboard.queue_index to 0
            give back h3c_keyboard
        end
        set h3c_rest to []
        set h3c_i to h3c_index
        while h3c_i < h3c_total
            append("h3c_rest", h3c_queue[h3c_i])
            set h3c_i to h3c_i + 1
        end
        set h3c_keyboard.queue to h3c_rest
        set h3c_keyboard.queue_index to 0
        give back h3c_keyboard
    end
    to pk_queue_admit(qa_keyboard, qa_text)
        if pk_keyboard_shape(qa_keyboard) is no then
            set qa_keyboard to keyboard_new()
        end
        if is_text(qa_text) is no then
            set qa_keyboard to pk_queue_compact(qa_keyboard)
            give back {ok: no, keyboard: qa_keyboard, evicted: no, truncated: no, dropped_bytes: 0, reason: "bad_text"}
        end
        if pk_utf8_valid(qa_text) is no then
            set qa_keyboard to pk_queue_compact(qa_keyboard)
            set qa_keyboard.dropped to pk_sat_inc(qa_keyboard.dropped)
            give back {ok: no, keyboard: qa_keyboard, evicted: no, truncated: no, dropped_bytes: 1, reason: "bad_utf8"}
        end
        set qa_raw_bytes to pk_text_byte_len(qa_text)
        set qa_text to pk_cap_text(qa_text, PS2_QUEUE_ENTRY_CAP)
        set qa_cap_bytes to pk_text_byte_len(qa_text)
        set qa_truncated to no
        set qa_trunc_dropped to 0
        if qa_cap_bytes < qa_raw_bytes then
            set qa_truncated to yes
            set qa_trunc_dropped to qa_raw_bytes - qa_cap_bytes
        end
        set qa_keyboard to pk_queue_compact(qa_keyboard)
        set qa_keyboard.dropped to pk_sat_add(qa_keyboard.dropped, qa_trunc_dropped)
        set qa_dropped_bytes to qa_trunc_dropped
        if qa_text is "" then
            give back {ok: no, keyboard: qa_keyboard, evicted: no, truncated: qa_truncated, dropped_bytes: qa_dropped_bytes, reason: "empty"}
        end
        set qa_evicted to no
        set qa_items to pk_ensure_list(qa_keyboard.queue)
        if length(qa_items) >= PS2_QUEUE_CAP then
            set qa_evicted to yes
            set qa_evicted_bytes to pk_text_byte_len(qa_items[0])
            set qa_dropped_bytes to pk_sat_add(qa_dropped_bytes, qa_evicted_bytes)
            set qa_keyboard.dropped to pk_sat_add(qa_keyboard.dropped, qa_evicted_bytes)
            set qa_tail to []
            set qa_i to 1
            while qa_i < length(qa_items)
                append("qa_tail", qa_items[qa_i])
                set qa_i to qa_i + 1
            end
            set qa_items to qa_tail
            if qa_keyboard.queue_index > 0 then
                set qa_keyboard.queue_index to qa_keyboard.queue_index - 1
            end
        end
        set qa_new_queue to qa_items
        append("qa_new_queue", qa_text)
        set qa_keyboard.queue to qa_new_queue
        give back {ok: yes, keyboard: qa_keyboard, evicted: qa_evicted, truncated: qa_truncated, dropped_bytes: qa_dropped_bytes, reason: "ok"}
    end
    to pk_closed_reason(kc_keyboard)
        if pk_keyboard_shape(kc_keyboard) is no then
            give back "bad_keyboard_state"
        end
        if pk_keyboard_shape(kc_keyboard) is yes then
            if pk_ensure_text(kc_keyboard.init_reason) is "bad_controller_state" then
                give back "bad_controller_state"
            end
            if pk_ensure_text(kc_keyboard.init_reason) is "bad_keyboard_state" then
                give back "bad_keyboard_state"
            end
        end
        give back "fail_closed"
    end
    to pk_closed_machine(cm_reason)
        set cm_kbd to pk_closed_keyboard(cm_reason)
        give back {kind: "ps2-keyboard-machine", keyboard: cm_kbd, irq: PS2_IRQ_KEYBOARD, vector: PS2_VECTOR_KEYBOARD, data_port: PS2_DATA_PORT, status_port: PS2_STATUS_PORT, command_port: PS2_COMMAND_PORT, mouse_irq: PS2_IRQ_MOUSE, irqs: 0, handled: 0}
    end
    to pk_closed_machine_for(cm_value, cm_reason)
        set cm_out to pk_closed_machine(cm_reason)
        if is_record(cm_value) is yes then
            if cm_value.kind is "ps2-keyboard-machine" then
                set cm_out.irqs to pk_ensure_count(cm_value.irqs)
                set cm_out.handled to pk_ensure_count(cm_value.handled)
            end
        end
        give back cm_out
    end
    to pk_name_table_checked(nt_value)
        if is_list(nt_value) is no then
            give back {ok: no, table: []}
        end
        set nt_len to length(nt_value)
        if nt_len <= PS2_NAME_TABLE_CAP then
            set nt_valid to yes
            set nt_i to 0
            while nt_i < nt_len
                set nt_cell to nt_value[nt_i]
                if is_text(nt_cell) is no then
                    set nt_valid to no
                    set nt_i to nt_len
                else
                    set nt_chars to length(nt_cell)
                    if nt_chars > 8 and nt_chars * 4 > PS2_NAME_CAP then
                        if pk_text_byte_len(nt_cell) > PS2_NAME_CAP then
                            set nt_valid to no
                            set nt_i to nt_len
                        else
                            set nt_i to nt_i + 1
                        end
                    else
                        set nt_i to nt_i + 1
                    end
                end
            end
            if nt_valid is yes then
                give back {ok: yes, table: nt_value}
            end
        end
        set nt_scan to nt_len
        if nt_scan > PS2_NAME_TABLE_CAP then
            set nt_scan to PS2_NAME_TABLE_CAP
        end
        set nt_out to []
        set nt_i to 0
        while nt_i < nt_scan
            set nt_cell to ""
            set nt_raw to nt_value[nt_i]
            if is_text(nt_raw) is yes then
                set nt_chars to length(nt_raw)
                if nt_chars <= 8 then
                    set nt_cell to nt_raw
                else
                    if pk_text_byte_len(nt_raw) <= PS2_NAME_CAP then
                        set nt_cell to nt_raw
                    else
                        set nt_cell to pk_cap_text(nt_raw, PS2_NAME_CAP)
                    end
                end
            end
            append("nt_out", nt_cell)
            set nt_i to nt_i + 1
        end
        give back {ok: no, table: nt_out}
    end
    to pk_name_table(nt_value)
        set nt_result to pk_name_table_checked(nt_value)
        give back nt_result.table
    end
    to pk_name_table_valid(nt_value)
        if is_list(nt_value) is no then
            give back no
        end
        set nt_len to length(nt_value)
        if nt_len > PS2_NAME_TABLE_CAP then
            give back no
        end
        set nt_i to 0
        while nt_i < nt_len
            set nt_cell to nt_value[nt_i]
            if is_text(nt_cell) is no then
                give back no
            end
            if pk_text_byte_len(nt_cell) > PS2_NAME_CAP then
                give back no
            end
            set nt_i to nt_i + 1
        end
        give back yes
    end
    to new_keyboard()
        give back keyboard_new()
    end
    to pk_keyboard_normalize_core(ks_keyboard)
        if pk_keyboard_shape(ks_keyboard) is no then
            give back keyboard_new()
        end
        if is_record(ks_keyboard) is no then
            give back keyboard_new()
        end
        set ks_keyboard to pk_keyboard_raw_copy(ks_keyboard)
        if pk_controller_shape(ks_keyboard.controller) is no then
            set ks_keyboard.controller to controller_new()
        else
            set ks_keyboard.controller to pk_ensure_controller(ks_keyboard.controller)
        end
        set ks_scancode to ks_keyboard.scancode_set
        if ks_scancode is 1 or ks_scancode is 2 then
            if pk_is_bool(ks_keyboard.set_error) is no then
                set ks_keyboard.set_error to pk_strict_latch(ks_keyboard.set_error)
            end
        else
            set ks_keyboard.scancode_set to PS2_SCANCODE_SET
            if ks_scancode is nothing then
                set ks_keyboard.set_error to no
            else
                set ks_keyboard.set_error to yes
            end
        end
        if pk_is_bool(ks_keyboard.extended) is no then
            set ks_keyboard.extended to no
        end
        if pk_is_bool(ks_keyboard.break_pending) is no then
            set ks_keyboard.break_pending to no
        end
        if pk_is_bool(ks_keyboard.shift) is no then
            set ks_keyboard.shift to no
        end
        if pk_is_bool(ks_keyboard.ctrl) is no then
            set ks_keyboard.ctrl to no
        end
        if pk_is_bool(ks_keyboard.alt) is no then
            set ks_keyboard.alt to no
        end
        if pk_is_bool(ks_keyboard.left_shift) is no then
            set ks_keyboard.left_shift to no
        end
        if pk_is_bool(ks_keyboard.right_shift) is no then
            set ks_keyboard.right_shift to no
        end
        if pk_is_bool(ks_keyboard.left_ctrl) is no then
            set ks_keyboard.left_ctrl to no
        end
        if pk_is_bool(ks_keyboard.right_ctrl) is no then
            set ks_keyboard.right_ctrl to no
        end
        if pk_is_bool(ks_keyboard.left_alt) is no then
            set ks_keyboard.left_alt to no
        end
        if pk_is_bool(ks_keyboard.right_alt) is no then
            set ks_keyboard.right_alt to no
        end
        if ks_keyboard.left_shift is yes or ks_keyboard.right_shift is yes then
            set ks_keyboard.shift to yes
        else
            set ks_keyboard.shift to no
        end
        if ks_keyboard.left_ctrl is yes or ks_keyboard.right_ctrl is yes then
            set ks_keyboard.ctrl to yes
        else
            set ks_keyboard.ctrl to no
        end
        if ks_keyboard.left_alt is yes or ks_keyboard.right_alt is yes then
            set ks_keyboard.alt to yes
        else
            set ks_keyboard.alt to no
        end
        if pk_is_bool(ks_keyboard.caps) is no then
            set ks_keyboard.caps to no
        end
        if pk_is_bool(ks_keyboard.num) is no then
            set ks_keyboard.num to no
        end
        if pk_is_bool(ks_keyboard.num_explicit) is no then
            set ks_keyboard.num_explicit to no
        end
        if pk_is_bool(ks_keyboard.scroll) is no then
            set ks_keyboard.scroll to no
        end
        if pk_is_bool(ks_keyboard.init) is no then
            set ks_keyboard.init to no
        end
        if pk_is_bool(ks_keyboard.failed_closed) is no then
            set ks_keyboard.failed_closed to pk_strict_latch(ks_keyboard.failed_closed)
        end
        if pk_is_bool(ks_keyboard.self_test) is no then
            set ks_keyboard.self_test to no
        end
        if pk_is_bool(ks_keyboard.interface_ok) is no then
            set ks_keyboard.interface_ok to no
        end
        if pk_is_bool(ks_keyboard.led_pending) is no then
            set ks_keyboard.led_pending to no
        end
        set ks_keyboard.config to pk_ensure_count(ks_keyboard.config)
        set ks_keyboard.leds to pk_ensure_count(ks_keyboard.leds)
        set ks_keyboard.init_reason to pk_cap_text(ks_keyboard.init_reason, PS2_REASON_CAP)
        set ks_keyboard.queue to pk_ensure_list(ks_keyboard.queue)
        set ks_keyboard.queue_index to pk_ensure_count(ks_keyboard.queue_index)
        set ks_keyboard.events to pk_ensure_list(ks_keyboard.events)
        set ks_keyboard.inbox to pk_ensure_list(ks_keyboard.inbox)
        set ks_keyboard.typed to pk_cap_text(ks_keyboard.typed, PS2_TYPED_CAP)
        set ks_keyboard.led_writes to pk_ensure_count(ks_keyboard.led_writes)
        set ks_keyboard.bytes to pk_ensure_count(ks_keyboard.bytes)
        set ks_keyboard.makes to pk_ensure_count(ks_keyboard.makes)
        set ks_keyboard.breaks to pk_ensure_count(ks_keyboard.breaks)
        set ks_keyboard.unknown to pk_ensure_count(ks_keyboard.unknown)
        set ks_keyboard.irqs to pk_ensure_count(ks_keyboard.irqs)
        set ks_keyboard.handled to pk_ensure_count(ks_keyboard.handled)
        set ks_keyboard.reads to pk_ensure_count(ks_keyboard.reads)
        set ks_keyboard.dropped to pk_ensure_count(ks_keyboard.dropped)
        set ks_keyboard.overflow to pk_ensure_count(ks_keyboard.overflow)
        if length(ks_keyboard.events) > PS2_EVENT_CAP then
            set ks_event_excess to length(ks_keyboard.events) - PS2_EVENT_CAP
            set ks_keyboard.events to pk_head_list(ks_keyboard.events, PS2_EVENT_CAP)
            set ks_keyboard.overflow to pk_sat_add(ks_keyboard.overflow, ks_event_excess)
        end
        if length(ks_keyboard.queue) > PS2_QUEUE_CAP then
            set ks_queue_excess to length(ks_keyboard.queue) - PS2_QUEUE_CAP
            set ks_keyboard.queue to pk_tail_list(ks_keyboard.queue, ks_queue_excess)
            set ks_keyboard.dropped to pk_sat_add(ks_keyboard.dropped, ks_queue_excess)
            if ks_keyboard.queue_index > ks_queue_excess then
                set ks_keyboard.queue_index to ks_keyboard.queue_index - ks_queue_excess
            else
                set ks_keyboard.queue_index to 0
            end
        end
        set ks_keyboard.queue_index to pk_clamped_index(ks_keyboard.queue_index, length(ks_keyboard.queue))
        if length(ks_keyboard.inbox) > PS2_KBD_INBOX_CAP then
            set ks_inbox_excess to length(ks_keyboard.inbox) - PS2_KBD_INBOX_CAP
            set ks_keyboard.inbox to pk_head_list(ks_keyboard.inbox, PS2_KBD_INBOX_CAP)
            set ks_keyboard.dropped to pk_sat_add(ks_keyboard.dropped, ks_inbox_excess)
        end
        set ks_keyboard to pk_pause_sane(ks_keyboard)
        give back ks_keyboard
    end
    to pk_keyboard_sane_core(ks_keyboard)
        give back pk_keyboard_normalize_core(ks_keyboard)
    end
    to pk_reset_modifier_state(rms_keyboard)
        set rms_keyboard.shift to no
        set rms_keyboard.ctrl to no
        set rms_keyboard.alt to no
        set rms_keyboard.left_shift to no
        set rms_keyboard.right_shift to no
        set rms_keyboard.left_ctrl to no
        set rms_keyboard.right_ctrl to no
        set rms_keyboard.left_alt to no
        set rms_keyboard.right_alt to no
        set rms_keyboard.caps to no
        set rms_keyboard.num to no
        set rms_keyboard.num_explicit to no
        set rms_keyboard.scroll to no
        set rms_keyboard.leds to 0
        give back rms_keyboard
    end
    to keyboard_fail_closed(kfc_keyboard, kfc_reason)
        set kfc_keyboard to pk_keyboard_sane_core(kfc_keyboard)
        set kfc_ctrl to kfc_keyboard.controller
        set kfc_dropped_now to length(kfc_keyboard.inbox) + controller_pending_output(kfc_ctrl)
        set kfc_dropped_now to pk_sat_add(kfc_dropped_now, pk_text_list_byte_len(kfc_keyboard.queue))
        set kfc_dropped_now to pk_sat_add(kfc_dropped_now, pk_text_byte_len(kfc_keyboard.typed))
        set kfc_dropped_now to pk_sat_add(kfc_dropped_now, pk_event_list_byte_len(kfc_keyboard.events))
        set kfc_dropped_now to pk_sat_add(kfc_dropped_now, pk_event_byte_len(kfc_keyboard.last_event))
        set kfc_keyboard.dropped to pk_sat_add(kfc_keyboard.dropped, kfc_dropped_now)
        set kfc_ctrl.irq_enabled to no
        set kfc_ctrl.keyboard_enabled to no
        set kfc_ctrl.self_test_ok to no
        set kfc_ctrl.self_test_pending to no
        set kfc_ctrl.bat_response_pending to no
        set kfc_ctrl.out to []
        set kfc_ctrl.response_flags to []
        set kfc_ctrl.out_index to 0
        set kfc_ctrl.pending to ""
        set kfc_ctrl.bat_pending to no
        set kfc_ctrl.overrun to no
        set kfc_ctrl.last_was_command to no
        set kfc_ctrl.config to pk_set_bit(kfc_ctrl.config, 0, 0)
        set kfc_ctrl.config to pk_set_bit(kfc_ctrl.config, 4, 1)
        set kfc_ctrl to controller_note_irq(kfc_ctrl)
        set kfc_keyboard.controller to kfc_ctrl
        set kfc_keyboard.config to kfc_ctrl.config
        set kfc_keyboard.init to no
        set kfc_keyboard.init_reason to pk_cap_text(kfc_reason, PS2_REASON_CAP)
        set kfc_keyboard.failed_closed to yes
        set kfc_keyboard.self_test to no
        set kfc_keyboard.interface_ok to no
        set kfc_keyboard.inbox to []
        set kfc_keyboard.queue to []
        set kfc_keyboard.queue_index to 0
        set kfc_keyboard.events to []
        set kfc_keyboard.typed to ""
        set kfc_keyboard.last_event to nothing
        set kfc_keyboard.led_pending to no
        set kfc_keyboard.extended to no
        set kfc_keyboard.break_pending to no
        set kfc_keyboard.pause_remaining to 0
        set kfc_keyboard.pause_expected to []
        set kfc_keyboard.pause_buffer to []
        set kfc_keyboard.pause_seq to []
        set kfc_keyboard to pk_reset_modifier_state(kfc_keyboard)
        give back kfc_keyboard
    end
    to pk_keyboard_canon_tables(ct_keyboard)
        if pk_keyboard_shape(ct_keyboard) is no then
            give back {ok: no, keyboard: keyboard_new()}
        end
        if is_list(ct_keyboard.canon_tables) is yes then
            if length(ct_keyboard.canon_tables) is 5 then
                if ct_keyboard.set1_names is ct_keyboard.canon_tables[0] then
                    if ct_keyboard.set1_ext_names is ct_keyboard.canon_tables[1] then
                        if ct_keyboard.set1_keypad_names is ct_keyboard.canon_tables[2] then
                            if ct_keyboard.set2_names is ct_keyboard.canon_tables[3] then
                                if ct_keyboard.set2_ext_names is ct_keyboard.canon_tables[4] then
                                    give back {ok: yes, keyboard: ct_keyboard}
                                end
                            end
                        end
                    end
                end
            end
        end
        set ct_tables_ok to yes
        if ct_keyboard.set1_names is nothing then
            set ct_keyboard.set1_names to pk_set1_names()
        else
            set ct_nt to pk_name_table_checked(ct_keyboard.set1_names)
            if ct_nt.ok is no then
                set ct_tables_ok to no
            end
            set ct_keyboard.set1_names to ct_nt.table
        end
        if ct_keyboard.set1_ext_names is nothing then
            set ct_keyboard.set1_ext_names to pk_set1_ext_names()
        else
            set ct_nt to pk_name_table_checked(ct_keyboard.set1_ext_names)
            if ct_nt.ok is no then
                set ct_tables_ok to no
            end
            set ct_keyboard.set1_ext_names to ct_nt.table
        end
        if ct_keyboard.set1_keypad_names is nothing then
            set ct_keyboard.set1_keypad_names to pk_set1_keypad_names()
        else
            set ct_nt to pk_name_table_checked(ct_keyboard.set1_keypad_names)
            if ct_nt.ok is no then
                set ct_tables_ok to no
            end
            set ct_keyboard.set1_keypad_names to ct_nt.table
        end
        if ct_keyboard.set2_names is nothing then
            set ct_keyboard.set2_names to pk_set2_names()
        else
            set ct_nt to pk_name_table_checked(ct_keyboard.set2_names)
            if ct_nt.ok is no then
                set ct_tables_ok to no
            end
            set ct_keyboard.set2_names to ct_nt.table
        end
        if ct_keyboard.set2_ext_names is nothing then
            set ct_keyboard.set2_ext_names to pk_set2_ext_names()
        else
            set ct_nt to pk_name_table_checked(ct_keyboard.set2_ext_names)
            if ct_nt.ok is no then
                set ct_tables_ok to no
            end
            set ct_keyboard.set2_ext_names to ct_nt.table
        end
        if ct_tables_ok is yes then
            set ct_keyboard.canon_tables to [ct_keyboard.set1_names, ct_keyboard.set1_ext_names, ct_keyboard.set1_keypad_names, ct_keyboard.set2_names, ct_keyboard.set2_ext_names]
        end
        give back {ok: ct_tables_ok, keyboard: ct_keyboard}
    end
    to pk_keyboard_normalize(ks_keyboard)
        if pk_keyboard_shape(ks_keyboard) is no then
            give back keyboard_new()
        end
        set ks_keyboard to pk_keyboard_normalize_core(ks_keyboard)
        set ks_tables to pk_keyboard_canon_tables(ks_keyboard)
        set ks_keyboard to ks_tables.keyboard
        if ks_tables.ok is no then
            set ks_keyboard.set_error to yes
            set ks_keyboard.led_pending to no
            if ks_keyboard.failed_closed is yes then
                set ks_kept to pk_ensure_text(ks_keyboard.init_reason)
                if ks_kept is not "" and ks_kept is not "ok" then
                    give back keyboard_fail_closed(ks_keyboard, ks_kept)
                end
            end
            give back keyboard_fail_closed(ks_keyboard, "bad_name_table")
        end
        give back ks_keyboard
    end
    to pk_keyboard_sane(ks_keyboard)
        give back pk_keyboard_normalize(ks_keyboard)
    end
    to pk_keyboard_valid(ks_value)
        if pk_keyboard_shape(ks_value) is no then
            give back no
        end
        if ks_value.scancode_set is not 1 and ks_value.scancode_set is not 2 then
            give back no
        end
        if pk_is_bool(ks_value.set_error) is no then
            give back no
        end
        if pk_is_bool(ks_value.failed_closed) is no then
            give back no
        end
        if pk_is_bool(ks_value.extended) is no then
            give back no
        end
        if pk_is_bool(ks_value.break_pending) is no then
            give back no
        end
        if pk_is_bool(ks_value.init) is no then
            give back no
        end
        if pk_is_bool(ks_value.led_pending) is no then
            give back no
        end
        if pk_is_count(ks_value.queue_index) is no then
            give back no
        end
        if pk_is_count(ks_value.pause_remaining) is no then
            give back no
        end
        if pk_is_count(ks_value.bytes) is no then
            give back no
        end
        if pk_is_count(ks_value.makes) is no then
            give back no
        end
        if pk_is_count(ks_value.breaks) is no then
            give back no
        end
        if pk_is_count(ks_value.unknown) is no then
            give back no
        end
        if pk_is_count(ks_value.irqs) is no then
            give back no
        end
        if pk_is_count(ks_value.handled) is no then
            give back no
        end
        if pk_is_count(ks_value.reads) is no then
            give back no
        end
        if pk_is_count(ks_value.dropped) is no then
            give back no
        end
        if pk_is_count(ks_value.overflow) is no then
            give back no
        end
        if is_list(ks_value.queue) is no then
            give back no
        end
        if is_list(ks_value.events) is no then
            give back no
        end
        if is_list(ks_value.inbox) is no then
            give back no
        end
        if is_text(ks_value.typed) is no then
            give back no
        end
        if pk_is_controller(ks_value.controller) is no then
            give back no
        end
        give back yes
    end
    to pk_keyboard_copy(ks_keyboard)
        if pk_keyboard_shape(ks_keyboard) is no then
            give back keyboard_new()
        end
        set kc_queue_src to pk_queue_copy_capped(ks_keyboard.queue, ks_keyboard.queue_index)
        set kc_inbox_src to pk_head_list(pk_ensure_list(ks_keyboard.inbox), PS2_KBD_INBOX_CAP)
        set kc_events_all to pk_ensure_list(ks_keyboard.events)
        set kc_events_src to pk_head_list(kc_events_all, PS2_EVENT_CAP)
        set kc_event_excess to length(kc_events_all) - length(kc_events_src)
        set kc_inbox_all to pk_ensure_list(ks_keyboard.inbox)
        set kc_inbox_excess to length(kc_inbox_all) - length(kc_inbox_src)
        set kc_queue_excess to 0
        set kc_queue_all to pk_ensure_list(ks_keyboard.queue)
        if length(kc_queue_all) > PS2_QUEUE_CAP then
            set kc_queue_excess to length(kc_queue_all) - PS2_QUEUE_CAP
        end
        set kc_copy_dropped to pk_sat_add(pk_sat_add(pk_ensure_count(ks_keyboard.dropped), kc_inbox_excess), kc_queue_excess)
        set kc_copy_overflow to pk_sat_add(pk_ensure_count(ks_keyboard.overflow), kc_event_excess)
        set kc_pe_src to pk_head_list(pk_ensure_list(ks_keyboard.pause_expected), PS2_PAUSE_LIST_CAP)
        set kc_pb_src to pk_head_list(pk_ensure_list(ks_keyboard.pause_buffer), PS2_PAUSE_LIST_CAP)
        set kc_ps_src to pk_head_list(pk_ensure_list(ks_keyboard.pause_seq), PS2_PAUSE_LIST_CAP)
        set kc_set1_names to pk_copy_table_capped(ks_keyboard.set1_names)
        set kc_set1_ext_names to pk_copy_table_capped(ks_keyboard.set1_ext_names)
        set kc_set1_keypad_names to pk_copy_table_capped(ks_keyboard.set1_keypad_names)
        set kc_set2_names to pk_copy_table_capped(ks_keyboard.set2_names)
        set kc_set2_ext_names to pk_copy_table_capped(ks_keyboard.set2_ext_names)
        set kc_canon_tables to [kc_set1_names, kc_set1_ext_names, kc_set1_keypad_names, kc_set2_names, kc_set2_ext_names]
        give back {kind: "ps2-keyboard", controller: pk_controller_copy(ks_keyboard.controller), scancode_set: ks_keyboard.scancode_set, set_error: ks_keyboard.set_error, set1_names: kc_set1_names, set1_ext_names: kc_set1_ext_names, set1_keypad_names: kc_set1_keypad_names, set2_names: kc_set2_names, set2_ext_names: kc_set2_ext_names, canon_tables: kc_canon_tables, extended: ks_keyboard.extended, break_pending: ks_keyboard.break_pending, pause_remaining: ks_keyboard.pause_remaining, pause_expected: pk_copy_list_deep_at(kc_pe_src, 0), pause_buffer: pk_copy_list_deep_at(kc_pb_src, 0), pause_seq: pk_copy_list_deep_at(kc_ps_src, 0), shift: ks_keyboard.shift, ctrl: ks_keyboard.ctrl, alt: ks_keyboard.alt, left_shift: ks_keyboard.left_shift, right_shift: ks_keyboard.right_shift, left_ctrl: ks_keyboard.left_ctrl, right_ctrl: ks_keyboard.right_ctrl, left_alt: ks_keyboard.left_alt, right_alt: ks_keyboard.right_alt, caps: ks_keyboard.caps, num: ks_keyboard.num, num_explicit: ks_keyboard.num_explicit, scroll: ks_keyboard.scroll, init: ks_keyboard.init, init_reason: ks_keyboard.init_reason, failed_closed: ks_keyboard.failed_closed, self_test: ks_keyboard.self_test, interface_ok: ks_keyboard.interface_ok, config: ks_keyboard.config, leds: ks_keyboard.leds, led_writes: ks_keyboard.led_writes, bytes: ks_keyboard.bytes, makes: ks_keyboard.makes, breaks: ks_keyboard.breaks, unknown: ks_keyboard.unknown, irqs: ks_keyboard.irqs, handled: ks_keyboard.handled, reads: ks_keyboard.reads, dropped: kc_copy_dropped, overflow: kc_copy_overflow, inbox: pk_copy_list_deep_at(kc_inbox_src, 0), led_pending: ks_keyboard.led_pending, events: pk_copy_event_list(kc_events_src), queue: kc_queue_src.items, queue_index: kc_queue_src.index, typed: ks_keyboard.typed, last_event: pk_copy_event(ks_keyboard.last_event)}
    end
    to pk_keyboard_view(ks_keyboard)
        give back pk_keyboard_normalize(pk_keyboard_copy(ks_keyboard))
    end
    to keyboard_normalize(ks_keyboard)
        give back pk_keyboard_normalize(ks_keyboard)
    end
    to keyboard_new_set(k13_set)
        set k13_keyboard to keyboard_new()
        set k13_keyboard.scancode_set to k13_set
        if k13_set is 1 or k13_set is 2 then
            set k13_keyboard.set_error to no
        else
            set k13_keyboard.set_error to yes
        end
        give back k13_keyboard
    end
    to keyboard_new_set_checked(k13b_set)
        set k13b_keyboard to keyboard_new_set(k13b_set)
        if k13b_keyboard.set_error is yes then
            give back {ok: no, keyboard: k13b_keyboard, reason: "bad_scancode_set"}
        end
        give back {ok: yes, keyboard: k13b_keyboard, reason: "ok"}
    end
    to pk_set2_keypad_code(ca_code)
        if ca_code is 105 or ca_code is 107 or ca_code is 108 then
            give back yes
        end
        if ca_code is 112 or ca_code is 113 or ca_code is 114 then
            give back yes
        end
        if ca_code is 115 or ca_code is 116 or ca_code is 117 then
            give back yes
        end
        if ca_code is 122 or ca_code is 125 then
            give back yes
        end
        give back no
    end
    to pk_name_at_ready(na_table, na_code)
        if is_list(na_table) is no then
            give back ""
        end
        if pk_is_count(na_code) is no then
            give back ""
        end
        if na_code < 0 or na_code >= length(na_table) then
            give back ""
        end
        set na_cell to na_table[na_code]
        if is_text(na_cell) is no then
            give back ""
        end
        if length(na_cell) * 4 <= PS2_NAME_CAP then
            give back na_cell
        end
        give back pk_cap_text(na_cell, PS2_NAME_CAP)
    end
    to pk_name_at(na_table, na_code)
        if is_list(na_table) is no then
            give back ""
        end
        if pk_is_count(na_code) is no then
            give back ""
        end
        give back pk_name_at_ready(na_table, na_code)
    end
    to pk_keyboard_name_ready(k14_keyboard, k14_code, k14_extended)
        if k14_extended is yes then
            if k14_keyboard.scancode_set is 1 then
                give back pk_name_at_ready(k14_keyboard.set1_ext_names, k14_code)
            end
            give back pk_name_at_ready(k14_keyboard.set2_ext_names, k14_code)
        end
        if k14_keyboard.scancode_set is 1 then
            if k14_keyboard.num is no and k14_keyboard.num_explicit is yes then
                give back pk_name_at_ready(k14_keyboard.set1_names, k14_code)
            end
            set k14_keypad to pk_name_at_ready(k14_keyboard.set1_keypad_names, k14_code)
            if k14_keypad is not "" then
                give back k14_keypad
            end
            give back pk_name_at_ready(k14_keyboard.set1_names, k14_code)
        end
        if k14_keyboard.num is no and k14_keyboard.num_explicit is yes then
            if pk_set2_keypad_code(k14_code) is yes then
                give back pk_name_at_ready(k14_keyboard.set2_ext_names, k14_code)
            end
        end
        give back pk_name_at_ready(k14_keyboard.set2_names, k14_code)
    end
    to keyboard_name(k14_keyboard, k14_code, k14_extended)
        if pk_keyboard_shape(k14_keyboard) is no then
            set k14_keyboard to keyboard_new()
        end
        if pk_is_count(k14_code) is no then
            give back ""
        end
        if k14_code > 127 then
            give back ""
        end
        give back pk_keyboard_name_ready(k14_keyboard, k14_code, k14_extended)
    end
    to keyboard_led_byte(k15_keyboard)
        if pk_keyboard_shape(k15_keyboard) is no then
            give back 0
        end
        set k15_leds to 0
        if pk_normalize_flag(k15_keyboard.scroll) is yes then
            set k15_leds to k15_leds + KBD_LED_SCROLL
        end
        if pk_normalize_flag(k15_keyboard.num) is yes then
            set k15_leds to k15_leds + KBD_LED_NUM
        end
        if pk_normalize_flag(k15_keyboard.caps) is yes then
            set k15_leds to k15_leds + KBD_LED_CAPS
        end
        give back k15_leds
    end
    to pk_led_handshake_abort(la_ctrl)
        set la_ctrl to pk_ensure_controller(la_ctrl)
        set la_index to pk_clamped_index(la_ctrl.out_index, length(la_ctrl.out))
        set la_dropped to length(la_ctrl.out) - la_index
        set la_ctrl.dropped to pk_sat_add(la_ctrl.dropped, la_dropped)
        if la_dropped > 0 then
            set la_ctrl.overrun to yes
        end
        set la_ctrl.out to []
        set la_ctrl.response_flags to []
        set la_ctrl.out_index to 0
        set la_ctrl.pending to ""
        set la_ctrl.bat_pending to no
        set la_ctrl.bat_response_pending to no
        set la_ctrl to controller_note_irq_ready(la_ctrl)
        give back la_ctrl
    end
    to keyboard_sync_leds(k16_keyboard)
        if pk_keyboard_shape(k16_keyboard) is no then
            give back pk_closed_keyboard("bad_keyboard_state")
        end
        set k16_keyboard to pk_keyboard_sane_core(k16_keyboard)
        if k16_keyboard.failed_closed is yes or k16_keyboard.set_error is yes then
            set k16_keyboard.led_pending to no
            give back k16_keyboard
        end
        set k16_leds to keyboard_led_byte(k16_keyboard)
        if k16_leds is k16_keyboard.leds then
            set k16_keyboard.led_pending to no
            give back k16_keyboard
        end
        set k16_ctrl to k16_keyboard.controller
        if k16_ctrl.pending is not "" then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        if k16_ctrl.keyboard_enabled is no then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        if controller_has_output(k16_ctrl) is yes then
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_cmd to controller_write_data(k16_ctrl, 237)
        set k16_ctrl to k16_cmd.controller
        if k16_cmd.ok is no or k16_ctrl.pending is not "set_leds" then
            set k16_keyboard.controller to pk_led_handshake_abort(k16_ctrl)
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_ack1 to controller_read_data(k16_ctrl)
        set k16_ctrl to k16_ack1.controller
        if k16_ack1.ok is no or k16_ack1.response is not yes or k16_ack1.value is not PS2_ACK then
            set k16_keyboard.controller to pk_led_handshake_abort(k16_ctrl)
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_led to controller_write_data(k16_ctrl, k16_leds)
        set k16_ctrl to k16_led.controller
        if k16_led.ok is no or k16_ctrl.pending is not "" then
            set k16_keyboard.controller to pk_led_handshake_abort(k16_ctrl)
            set k16_keyboard.led_pending to yes
            give back k16_keyboard
        end
        set k16_ack2 to controller_read_data(k16_ctrl)
        set k16_ctrl to k16_ack2.controller
        set k16_keyboard.controller to k16_ctrl
        if k16_ack2.ok is yes and k16_ack2.response is yes and k16_ack2.value is PS2_ACK then
            set k16_keyboard.leds to k16_leds
            set k16_keyboard.led_writes to pk_sat_inc(k16_keyboard.led_writes)
            set k16_keyboard.led_pending to no
        else
            set k16_keyboard.controller to pk_led_handshake_abort(k16_ctrl)
            set k16_keyboard.led_pending to yes
        end
        give back k16_keyboard
    end
    to pk_decode_core_body(k17_keyboard, k17_raw)
        if pk_is_byte(k17_raw) is no then
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_byte"}
        end
        if k17_keyboard.scancode_set is 1 then
            if k17_raw is PS2_PREFIX_EXTENDED_SET1 then
                set k17_keyboard.extended to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "extended"}
            end
            set k17_pressed to yes
            set k17_code to k17_raw
            if k17_raw >= 128 then
                set k17_pressed to no
                set k17_code to k17_raw - 128
            end
        else
            if k17_raw is PS2_PREFIX_EXTENDED then
                set k17_keyboard.extended to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "extended"}
            end
            if k17_raw is PS2_PREFIX_BREAK_SET2 then
                set k17_keyboard.break_pending to yes
                give back {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "break"}
            end
            set k17_pressed to yes
            if k17_keyboard.break_pending is yes then
                set k17_pressed to no
            end
            set k17_code to k17_raw
        end
        set k17_ext to k17_keyboard.extended
        set k17_keyboard.extended to no
        set k17_keyboard.break_pending to no
        set k17_name to ""
        if k17_ext is yes then
            if k17_keyboard.scancode_set is 1 then
                set k17_name to pk_name_at_ready(k17_keyboard.set1_ext_names, k17_code)
            else
                set k17_name to pk_name_at_ready(k17_keyboard.set2_ext_names, k17_code)
            end
        else
            if k17_keyboard.scancode_set is 1 then
                if k17_keyboard.num is no and k17_keyboard.num_explicit is yes then
                    set k17_name to pk_name_at_ready(k17_keyboard.set1_names, k17_code)
                else
                    set k17_keypad to pk_name_at_ready(k17_keyboard.set1_keypad_names, k17_code)
                    if k17_keypad is not "" then
                        set k17_name to k17_keypad
                    else
                        set k17_name to pk_name_at_ready(k17_keyboard.set1_names, k17_code)
                    end
                end
            else
                set k17_keypad_ext to no
                if k17_keyboard.num is no and k17_keyboard.num_explicit is yes then
                    if pk_set2_keypad_code(k17_code) is yes then
                        set k17_keypad_ext to yes
                    end
                end
                if k17_keypad_ext is yes then
                    set k17_name to pk_name_at_ready(k17_keyboard.set2_ext_names, k17_code)
                else
                    set k17_name to pk_name_at_ready(k17_keyboard.set2_names, k17_code)
                end
            end
        end
        if k17_name is "" then
            set k17_name to "unknown"
            set k17_keyboard.unknown to pk_sat_inc(k17_keyboard.unknown)
        end
        if k17_pressed is yes then
            set k17_keyboard.makes to pk_sat_inc(k17_keyboard.makes)
        else
            set k17_keyboard.breaks to pk_sat_inc(k17_keyboard.breaks)
        end
        set k17_keyboard.bytes to pk_sat_inc(k17_keyboard.bytes)
        if k17_name is "left_shift" then
            set k17_keyboard.left_shift to k17_pressed
        end
        if k17_name is "right_shift" then
            set k17_keyboard.right_shift to k17_pressed
        end
        if k17_name is "left_ctrl" then
            set k17_keyboard.left_ctrl to k17_pressed
        end
        if k17_name is "right_ctrl" then
            set k17_keyboard.right_ctrl to k17_pressed
        end
        if k17_name is "left_alt" then
            set k17_keyboard.left_alt to k17_pressed
        end
        if k17_name is "right_alt" then
            set k17_keyboard.right_alt to k17_pressed
        end
        if k17_keyboard.left_shift is yes or k17_keyboard.right_shift is yes then
            set k17_keyboard.shift to yes
        else
            set k17_keyboard.shift to no
        end
        if k17_keyboard.left_ctrl is yes or k17_keyboard.right_ctrl is yes then
            set k17_keyboard.ctrl to yes
        else
            set k17_keyboard.ctrl to no
        end
        if k17_keyboard.left_alt is yes or k17_keyboard.right_alt is yes then
            set k17_keyboard.alt to yes
        else
            set k17_keyboard.alt to no
        end
        if k17_name is "caps_lock" and k17_pressed is yes then
            set k17_keyboard.caps to not k17_keyboard.caps
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        if k17_name is "num_lock" and k17_pressed is yes then
            set k17_keyboard.num to not k17_keyboard.num
            set k17_keyboard.num_explicit to yes
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        if k17_name is "scroll_lock" and k17_pressed is yes then
            set k17_keyboard.scroll to not k17_keyboard.scroll
            set k17_keyboard to keyboard_sync_leds(k17_keyboard)
        end
        set k17_text to ""
        set k17_altgr to no
        if k17_keyboard.right_alt is yes and k17_keyboard.left_alt is no then
            set k17_altgr to yes
        end
        if k17_pressed is yes then
            set k17_base to pk_base_char(k17_name)
            if k17_base is not "" and k17_keyboard.ctrl is no then
                if k17_altgr is yes then
                    set k17_altgr_text to pk_altgr_char(k17_name)
                    if k17_altgr_text is not "" then
                        set k17_text to k17_altgr_text
                    end
                else
                    if k17_keyboard.left_alt is no and k17_keyboard.right_alt is no then
                        set k17_shifted to k17_keyboard.shift
                        if k17_keyboard.caps is yes and pk_is_letter_name(k17_name) is yes then
                            set k17_shifted to not k17_shifted
                        end
                        if k17_shifted is yes then
                            set k17_shifted_text to pk_shift_char(k17_name)
                            if k17_shifted_text is "" then
                                set k17_text to uppercase(k17_base)
                            else
                                set k17_text to k17_shifted_text
                            end
                        else
                            set k17_text to k17_base
                        end
                    end
                end
            end
        end
        set k17_event to {code: k17_code, raw: k17_raw, name: k17_name, scan_set: k17_keyboard.scancode_set, pressed: k17_pressed, extended: k17_ext, shift: k17_keyboard.shift, ctrl: k17_keyboard.ctrl, alt: k17_keyboard.alt, caps: k17_keyboard.caps, text: k17_text}
        if length(k17_keyboard.events) < PS2_EVENT_CAP then
            set k17_event_list to k17_keyboard.events
            append("k17_event_list", k17_event)
            set k17_keyboard.events to k17_event_list
        else
            set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
        end
        set k17_keyboard.last_event to k17_event
        if k17_text is not "" then
            set k17_qtext to k17_text
            if length(k17_qtext) * 4 > PS2_QUEUE_ENTRY_CAP then
                if pk_text_byte_len(k17_qtext) > PS2_QUEUE_ENTRY_CAP then
                    set k17_qtext to pk_cap_text(k17_qtext, PS2_QUEUE_ENTRY_CAP)
                end
            end
            if length(k17_keyboard.queue) >= PS2_QUEUE_CAP and k17_keyboard.queue_index > 0 then
                set k17_keyboard to pk_queue_compact(k17_keyboard)
            end
            if length(k17_keyboard.queue) < PS2_QUEUE_CAP then
                set k17_queue_list to k17_keyboard.queue
                append("k17_queue_list", k17_qtext)
                set k17_keyboard.queue to k17_queue_list
            else
                if k17_qtext is "\n" then
                    set k17_queue_list to pk_ensure_list(k17_keyboard.queue)
                    set k17_queue_last to length(k17_queue_list) - 1
                    if k17_queue_last >= 0 then
                        set k17_keyboard.queue to pk_list_set(k17_queue_list, k17_queue_last, k17_qtext)
                        set k17_keyboard.queue_index to 0
                    end
                end
                set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
            end
            set k17_typed_state to pk_capped_append_state(k17_keyboard.typed, k17_text, PS2_TYPED_CAP)
            set k17_keyboard.typed to k17_typed_state.text
            if k17_typed_state.truncated is yes then
                set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
            end
        end
        give back {ok: yes, keyboard: k17_keyboard, event: k17_event, text: k17_text, reason: "ok"}
    end
    to pk_decode_core(k17_keyboard, k17_raw)
        set k17_keyboard to pk_keyboard_normalize(k17_keyboard)
        if k17_keyboard.failed_closed is yes then
            set k17_reason to pk_closed_reason(k17_keyboard)
            set k17_kept to pk_ensure_text(k17_keyboard.init_reason)
            if k17_kept is "" or k17_kept is "ok" then
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_reason)
            else
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_kept)
            end
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: k17_reason}
        end
        if k17_keyboard.set_error is yes then
            set k17_keyboard to keyboard_fail_closed(k17_keyboard, "bad_scancode_set")
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_scancode_set"}
        end
        give back pk_decode_core_body(k17_keyboard, k17_raw)
    end
    to pk_decode_clear_pause(k17_keyboard)
        set k17_keyboard.pause_remaining to 0
        set k17_keyboard.pause_expected to []
        set k17_keyboard.pause_buffer to []
        set k17_keyboard.pause_seq to []
        give back k17_keyboard
    end
    to pk_decode_replay_ready_body(k17_keyboard, k17_bytes)
        set k17_events to []
        set k17_replay_text to ""
        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "ok"}
        set k17_error_reason to ""
        set k17_pending to pk_ensure_list(k17_bytes)
        set k17_replay_index to 0
        set k17_steps to 0
        set k17_step_cap to PS2_PAUSE_CAP * PS2_PAUSE_CAP + 64
        set k17_precheck to 0
        set k17_bad_input to no
        while k17_precheck < length(k17_pending) and k17_precheck < k17_step_cap
            if pk_is_byte(k17_pending[k17_precheck]) is no then
                set k17_bad_input to yes
                set k17_precheck to length(k17_pending)
            else
                set k17_precheck to k17_precheck + 1
            end
        end
        if k17_bad_input is yes then
            set k17_keyboard.dropped to pk_sat_add(pk_ensure_count(k17_keyboard.dropped), 1)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "bad_byte"}
        end
        while k17_replay_index < length(k17_pending)
            set k17_raw to k17_pending[k17_replay_index]
            set k17_replay_index to k17_replay_index + 1
            set k17_steps to k17_steps + 1
            if k17_steps > k17_step_cap then
                set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
                set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                set k17_last to {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "replay_cap"}
                if k17_error_reason is "" then
                    set k17_error_reason to "replay_cap"
                end
                set k17_replay_index to length(k17_pending)
            else
                if k17_keyboard.pause_remaining > 0 then
                    set k17_keyboard.pause_buffer to pk_ensure_list(k17_keyboard.pause_buffer)
                    set k17_matched to no
                    if k17_keyboard.pause_remaining is 0 then
                        set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                        set k17_keyboard.extended to no
                        set k17_keyboard.break_pending to no
                        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "skipped"}
                        set k17_matched to yes
                    end
                    if k17_keyboard.pause_remaining > 0 and length(k17_keyboard.pause_expected) > 0 then
                        if k17_raw is k17_keyboard.pause_expected[0] then
                            set k17_pop to pk_pop(k17_keyboard.pause_expected)
                            set k17_keyboard.pause_expected to k17_pop.items
                            set k17_pause_list to k17_keyboard.pause_buffer
                            append("k17_pause_list", k17_raw)
                            set k17_keyboard.pause_buffer to k17_pause_list
                            set k17_keyboard.pause_remaining to k17_keyboard.pause_remaining - 1
                            set k17_matched to yes
                            if k17_keyboard.pause_remaining is 0 then
                                set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                                set k17_keyboard.extended to no
                                set k17_keyboard.break_pending to no
                            end
                            set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "skipped"}
                        end
                    end
                    if k17_matched is no then
                        set k17_replay to k17_keyboard.pause_buffer
                        append("k17_replay", k17_raw)
                        set k17_keyboard to pk_decode_clear_pause(k17_keyboard)
                        set k17_pending to pk_requeue_list(k17_pending, k17_replay_index, k17_replay)
                        set k17_replay_index to 0
                        set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "replay"}
                    end
                else
                    if k17_raw is PS2_PREFIX_PAUSE then
                        set k17_keyboard.pause_buffer to []
                        if k17_keyboard.scancode_set is 1 then
                            set k17_keyboard.pause_expected to [29, 69, 225, 157, 197]
                            set k17_keyboard.pause_seq to [29, 69, 225, 157, 197]
                            set k17_keyboard.pause_remaining to 5
                        else
                            set k17_keyboard.pause_expected to [20, 119, 225, 240, 20, 240, 119]
                            set k17_keyboard.pause_seq to [20, 119, 225, 240, 20, 240, 119]
                            set k17_keyboard.pause_remaining to 7
                        end
                        if k17_error_reason is "" then
                            set k17_last to {ok: yes, keyboard: k17_keyboard, event: nothing, text: "", reason: "pause"}
                        end
                    else
                        set k17_last to pk_decode_core_body(k17_keyboard, k17_raw)
                        set k17_keyboard to k17_last.keyboard
                        if k17_last.ok is yes then
                            set k17_replay_text to pk_append_capped(k17_replay_text, pk_ensure_text(k17_last.text), PS2_TYPED_CAP)
                            if k17_last.event is not nothing then
                                append("k17_events", k17_last.event)
                            end
                        else
                            if k17_error_reason is "" then
                                set k17_error_reason to pk_ensure_text(k17_last.reason)
                            end
                        end
                    end
                end
            end
        end
        set k17_event to nothing
        if length(k17_events) > 0 then
            set k17_event to k17_events[length(k17_events) - 1]
        end
        if k17_error_reason is not "" then
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: k17_error_reason}
        end
        set k17_last.ok to yes
        set k17_last.event to k17_event
        set k17_last.keyboard to k17_keyboard
        set k17_last.events to k17_events
        set k17_last.text to k17_replay_text
        give back k17_last
    end
    to pk_decode_replay_ready(k17_keyboard, k17_bytes)
        set k17_keyboard to pk_keyboard_normalize(k17_keyboard)
        if k17_keyboard.failed_closed is yes then
            set k17_reason to pk_closed_reason(k17_keyboard)
            set k17_kept to pk_ensure_text(k17_keyboard.init_reason)
            if k17_kept is "" or k17_kept is "ok" then
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_reason)
            else
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_kept)
            end
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: k17_reason}
        end
        if k17_keyboard.set_error is yes then
            set k17_keyboard to keyboard_fail_closed(k17_keyboard, "bad_scancode_set")
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "bad_scancode_set"}
        end
        give back pk_decode_replay_ready_body(k17_keyboard, k17_bytes)
    end
    to pk_decode_replay(k17_keyboard, k17_bytes)
        set k17_keyboard to pk_keyboard_normalize(k17_keyboard)
        if k17_keyboard.failed_closed is yes then
            set k17_reason to pk_closed_reason(k17_keyboard)
            set k17_kept to pk_ensure_text(k17_keyboard.init_reason)
            if k17_kept is "" or k17_kept is "ok" then
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_reason)
            else
                set k17_keyboard to keyboard_fail_closed(k17_keyboard, k17_kept)
            end
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: k17_reason}
        end
        if k17_keyboard.set_error is yes then
            set k17_keyboard to keyboard_fail_closed(k17_keyboard, "bad_scancode_set")
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "bad_scancode_set"}
        end
        give back pk_decode_replay_ready_body(k17_keyboard, k17_bytes)
    end
    to pk_keyboard_decode_fast_ok(k17_keyboard)
        if is_record(k17_keyboard) is no then
            give back no
        end
        if k17_keyboard.kind is not "ps2-keyboard" then
            give back no
        end
        if k17_keyboard.scancode_set is not 1 and k17_keyboard.scancode_set is not 2 then
            give back no
        end
        if k17_keyboard.set_error is not no or k17_keyboard.failed_closed is not no then
            give back no
        end
        if k17_keyboard.init is not yes then
            give back no
        end
        if is_list(k17_keyboard.queue) is no or is_list(k17_keyboard.events) is no or is_list(k17_keyboard.inbox) is no then
            give back no
        end
        if is_text(k17_keyboard.typed) is no then
            give back no
        end
        if length(k17_keyboard.queue) > PS2_QUEUE_CAP or length(k17_keyboard.events) > PS2_EVENT_CAP then
            give back no
        end
        if length(k17_keyboard.inbox) > PS2_KBD_INBOX_CAP or length(k17_keyboard.typed) > PS2_TYPED_CAP then
            give back no
        end
        if is_number(k17_keyboard.queue_index) is no then
            give back no
        end
        if k17_keyboard.queue_index is not k17_keyboard.queue_index then
            give back no
        end
        if floor(k17_keyboard.queue_index) is not k17_keyboard.queue_index then
            give back no
        end
        if k17_keyboard.queue_index < 0 or k17_keyboard.queue_index > length(k17_keyboard.queue) then
            give back no
        end
        if k17_keyboard.pause_remaining is not 0 then
            give back no
        end
        if is_list(k17_keyboard.pause_expected) is no or is_list(k17_keyboard.pause_buffer) is no or is_list(k17_keyboard.pause_seq) is no then
            give back no
        end
        if length(k17_keyboard.pause_expected) > 0 or length(k17_keyboard.pause_buffer) > 0 or length(k17_keyboard.pause_seq) > 0 then
            give back no
        end
        if pk_is_count(k17_keyboard.dropped) is no or pk_is_count(k17_keyboard.unknown) is no then
            give back no
        end
        if pk_is_count(k17_keyboard.makes) is no or pk_is_count(k17_keyboard.breaks) is no then
            give back no
        end
        if pk_is_count(k17_keyboard.bytes) is no or pk_is_count(k17_keyboard.overflow) is no then
            give back no
        end
        if is_record(k17_keyboard.controller) is no then
            give back no
        end
        if k17_keyboard.controller.kind is not "i8042" then
            give back no
        end
        give back yes
    end
    to pk_keyboard_decode_fast(k17_keyboard, k17_byte)
        if pk_is_byte(k17_byte) is no then
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, events: [], text: "", reason: "bad_byte"}
        end
        set k17_raw to floor(k17_byte)
        if k17_raw is PS2_PREFIX_PAUSE then
            set k17_result to pk_decode_replay_ready_body(k17_keyboard, [k17_raw])
            give back {ok: k17_result.ok, keyboard: k17_result.keyboard, event: k17_result.event, events: k17_result.events, text: k17_result.text, reason: k17_result.reason}
        end
        if k17_raw < 128 and k17_keyboard.scancode_set is 2 and k17_keyboard.extended is no and k17_keyboard.break_pending is no and k17_keyboard.shift is no and k17_keyboard.ctrl is no and k17_keyboard.alt is no and k17_keyboard.caps is no and k17_keyboard.num is no and k17_keyboard.num_explicit is no and k17_keyboard.scroll is no and k17_keyboard.left_shift is no and k17_keyboard.right_shift is no and k17_keyboard.left_ctrl is no and k17_keyboard.right_ctrl is no and k17_keyboard.left_alt is no and k17_keyboard.right_alt is no and k17_keyboard.queue_index is 0 then
            set k17_fast_name to pk_name_at_ready(k17_keyboard.set2_names, k17_raw)
            if length(k17_fast_name) is 1 and k17_fast_name is not "\n" then
                set k17_keyboard.makes to pk_sat_inc(k17_keyboard.makes)
                set k17_keyboard.bytes to pk_sat_inc(k17_keyboard.bytes)
                set k17_fast_event to {code: k17_raw, raw: k17_raw, name: k17_fast_name, scan_set: 2, pressed: yes, extended: no, shift: no, ctrl: no, alt: no, caps: no, text: k17_fast_name}
                if length(k17_keyboard.events) < PS2_EVENT_CAP then
                    set k17_fast_events to k17_keyboard.events
                    append("k17_fast_events", k17_fast_event)
                    set k17_keyboard.events to k17_fast_events
                else
                    set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
                end
                set k17_keyboard.last_event to k17_fast_event
                if length(k17_keyboard.queue) < PS2_QUEUE_CAP then
                    set k17_fast_queue to k17_keyboard.queue
                    append("k17_fast_queue", k17_fast_name)
                    set k17_keyboard.queue to k17_fast_queue
                else
                    set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
                end
                set k17_fast_typed to pk_capped_append_state(k17_keyboard.typed, k17_fast_name, PS2_TYPED_CAP)
                set k17_keyboard.typed to k17_fast_typed.text
                if k17_fast_typed.truncated is yes then
                    set k17_keyboard.overflow to pk_sat_inc(k17_keyboard.overflow)
                end
                set k17_fast_events_out to []
                append("k17_fast_events_out", k17_fast_event)
                give back {ok: yes, keyboard: k17_keyboard, event: k17_fast_event, events: k17_fast_events_out, text: k17_fast_name, reason: "ok"}
            end
        end
        set k17_core to pk_decode_core_body(k17_keyboard, k17_raw)
        set k17_events to []
        if k17_core.event is not nothing then
            append("k17_events", k17_core.event)
        end
        give back {ok: k17_core.ok, keyboard: k17_core.keyboard, event: k17_core.event, events: k17_events, text: k17_core.text, reason: k17_core.reason}
    end
    to keyboard_decode(k17_keyboard, k17_byte)
        if pk_keyboard_decode_fast_ok(k17_keyboard) is yes then
            give back pk_keyboard_decode_fast(k17_keyboard, k17_byte)
        end
        if pk_keyboard_shape(k17_keyboard) is no then
            give back {ok: no, keyboard: pk_closed_keyboard("bad_keyboard_state"), event: nothing, events: [], text: "", reason: "bad_keyboard_state"}
        end
        if k17_keyboard.scancode_set is not 1 and k17_keyboard.scancode_set is not 2 then
            set k17_keyboard.scancode_set to PS2_SCANCODE_SET
            set k17_keyboard.set_error to yes
        end
        if k17_keyboard.set_error is not yes and k17_keyboard.set_error is not no then
            set k17_keyboard.set_error to pk_strict_latch(k17_keyboard.set_error)
        end
        if k17_keyboard.failed_closed is not yes and k17_keyboard.failed_closed is not no then
            set k17_keyboard.failed_closed to pk_strict_latch(k17_keyboard.failed_closed)
        end
        if k17_keyboard.extended is not yes and k17_keyboard.extended is not no then
            set k17_keyboard.extended to no
        end
        if k17_keyboard.break_pending is not yes and k17_keyboard.break_pending is not no then
            set k17_keyboard.break_pending to no
        end
        if k17_keyboard.shift is not yes and k17_keyboard.shift is not no then
            set k17_keyboard.shift to no
        end
        if k17_keyboard.ctrl is not yes and k17_keyboard.ctrl is not no then
            set k17_keyboard.ctrl to no
        end
        if k17_keyboard.alt is not yes and k17_keyboard.alt is not no then
            set k17_keyboard.alt to no
        end
        if k17_keyboard.left_shift is not yes and k17_keyboard.left_shift is not no then
            set k17_keyboard.left_shift to no
        end
        if k17_keyboard.right_shift is not yes and k17_keyboard.right_shift is not no then
            set k17_keyboard.right_shift to no
        end
        if k17_keyboard.left_ctrl is not yes and k17_keyboard.left_ctrl is not no then
            set k17_keyboard.left_ctrl to no
        end
        if k17_keyboard.right_ctrl is not yes and k17_keyboard.right_ctrl is not no then
            set k17_keyboard.right_ctrl to no
        end
        if k17_keyboard.left_alt is not yes and k17_keyboard.left_alt is not no then
            set k17_keyboard.left_alt to no
        end
        if k17_keyboard.right_alt is not yes and k17_keyboard.right_alt is not no then
            set k17_keyboard.right_alt to no
        end
        if k17_keyboard.caps is not yes and k17_keyboard.caps is not no then
            set k17_keyboard.caps to no
        end
        if k17_keyboard.num is not yes and k17_keyboard.num is not no then
            set k17_keyboard.num to no
        end
        if k17_keyboard.num_explicit is not yes and k17_keyboard.num_explicit is not no then
            set k17_keyboard.num_explicit to no
        end
        if k17_keyboard.scroll is not yes and k17_keyboard.scroll is not no then
            set k17_keyboard.scroll to no
        end
        if is_number(k17_keyboard.dropped) is no then
            set k17_keyboard.dropped to 0
        else
            if floor(k17_keyboard.dropped) is not k17_keyboard.dropped or k17_keyboard.dropped < 0 then
                set k17_keyboard.dropped to 0
            else
                if k17_keyboard.dropped > PS2_COUNTER_CAP then
                    set k17_keyboard.dropped to PS2_COUNTER_CAP
                end
            end
        end
        if is_number(k17_keyboard.unknown) is no then
            set k17_keyboard.unknown to 0
        else
            if floor(k17_keyboard.unknown) is not k17_keyboard.unknown or k17_keyboard.unknown < 0 then
                set k17_keyboard.unknown to 0
            else
                if k17_keyboard.unknown > PS2_COUNTER_CAP then
                    set k17_keyboard.unknown to PS2_COUNTER_CAP
                end
            end
        end
        if is_number(k17_keyboard.makes) is no then
            set k17_keyboard.makes to 0
        else
            if floor(k17_keyboard.makes) is not k17_keyboard.makes or k17_keyboard.makes < 0 then
                set k17_keyboard.makes to 0
            else
                if k17_keyboard.makes > PS2_COUNTER_CAP then
                    set k17_keyboard.makes to PS2_COUNTER_CAP
                end
            end
        end
        if is_number(k17_keyboard.breaks) is no then
            set k17_keyboard.breaks to 0
        else
            if floor(k17_keyboard.breaks) is not k17_keyboard.breaks or k17_keyboard.breaks < 0 then
                set k17_keyboard.breaks to 0
            else
                if k17_keyboard.breaks > PS2_COUNTER_CAP then
                    set k17_keyboard.breaks to PS2_COUNTER_CAP
                end
            end
        end
        if is_number(k17_keyboard.bytes) is no then
            set k17_keyboard.bytes to 0
        else
            if floor(k17_keyboard.bytes) is not k17_keyboard.bytes or k17_keyboard.bytes < 0 then
                set k17_keyboard.bytes to 0
            else
                if k17_keyboard.bytes > PS2_COUNTER_CAP then
                    set k17_keyboard.bytes to PS2_COUNTER_CAP
                end
            end
        end
        if is_number(k17_keyboard.overflow) is no then
            set k17_keyboard.overflow to 0
        else
            if floor(k17_keyboard.overflow) is not k17_keyboard.overflow or k17_keyboard.overflow < 0 then
                set k17_keyboard.overflow to 0
            else
                if k17_keyboard.overflow > PS2_COUNTER_CAP then
                    set k17_keyboard.overflow to PS2_COUNTER_CAP
                end
            end
        end
        if pk_is_byte(k17_byte) is no then
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_byte"}
        end
        if k17_keyboard.set_error is yes then
            set k17_keyboard to keyboard_fail_closed(k17_keyboard, "bad_scancode_set")
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: "bad_scancode_set"}
        end
        if pk_controller_shape(k17_keyboard.controller) is no then
            set k17_keyboard.controller to controller_new()
        end
        if k17_keyboard.failed_closed is yes then
            set k17_keyboard.dropped to pk_sat_inc(k17_keyboard.dropped)
            give back {ok: no, keyboard: k17_keyboard, event: nothing, text: "", reason: pk_closed_reason(k17_keyboard)}
        end
        if is_list(k17_keyboard.queue) is no then
            set k17_keyboard.queue to []
        end
        if is_list(k17_keyboard.events) is no then
            set k17_keyboard.events to []
        end
        if is_list(k17_keyboard.inbox) is no then
            set k17_keyboard.inbox to []
        end
        if is_text(k17_keyboard.typed) is no then
            set k17_keyboard.typed to ""
        else
            if length(k17_keyboard.typed) > PS2_TYPED_CAP then
                set k17_keyboard.typed to pk_cap_text(k17_keyboard.typed, PS2_TYPED_CAP)
            end
        end
        if length(k17_keyboard.queue) > PS2_QUEUE_CAP then
            set k17_keyboard to pk_keyboard_sane_core(k17_keyboard)
        end
        if length(k17_keyboard.events) > PS2_EVENT_CAP then
            set k17_event_excess to length(k17_keyboard.events) - PS2_EVENT_CAP
            set k17_keyboard.events to pk_head_list(k17_keyboard.events, PS2_EVENT_CAP)
            set k17_keyboard.overflow to pk_sat_add(k17_keyboard.overflow, k17_event_excess)
        end
        if length(k17_keyboard.inbox) > PS2_KBD_INBOX_CAP then
            set k17_inbox_excess to length(k17_keyboard.inbox) - PS2_KBD_INBOX_CAP
            set k17_keyboard.inbox to pk_head_list(k17_keyboard.inbox, PS2_KBD_INBOX_CAP)
            set k17_keyboard.dropped to pk_sat_add(k17_keyboard.dropped, k17_inbox_excess)
        end
        set k17_keyboard.queue_index to pk_clamped_index(k17_keyboard.queue_index, length(k17_keyboard.queue))
        set k17_keyboard to pk_pause_sane(k17_keyboard)
        set k17_raw to floor(k17_byte)
        give back pk_decode_replay_ready_body(k17_keyboard, [k17_raw])
    end
    to keyboard_deliver_ready(k18b_keyboard, k18b_byte)
        if pk_keyboard_valid(k18b_keyboard) is no then
            set k18b_keyboard to pk_keyboard_sane_core(k18b_keyboard)
        end
        if pk_is_byte(k18b_byte) is no then
            set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "bad_byte"}
        end
        set k18b_ctrl to k18b_keyboard.controller
        if k18b_ctrl.keyboard_enabled is no then
            set k18b_ctrl.dropped to pk_sat_inc(k18b_ctrl.dropped)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "keyboard_disabled"}
        end
        if k18b_keyboard.failed_closed is yes then
            set k18b_ctrl.dropped to pk_sat_inc(k18b_ctrl.dropped)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: pk_closed_reason(k18b_keyboard)}
        end
        if k18b_keyboard.set_error is yes then
            set k18b_ctrl.dropped to pk_sat_inc(k18b_ctrl.dropped)
            set k18b_keyboard.controller to k18b_ctrl
            set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
            give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: 0, reason: "bad_scancode_set"}
        end
        if controller_has_output(k18b_ctrl) is yes then
            set k18b_keyboard.inbox to pk_ensure_list(k18b_keyboard.inbox)
            if length(k18b_keyboard.inbox) >= PS2_KBD_INBOX_CAP then
                set k18b_ctrl.overrun to yes
                set k18b_ctrl.dropped to pk_sat_inc(k18b_ctrl.dropped)
                set k18b_keyboard.controller to k18b_ctrl
                set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
                give back {ok: no, keyboard: k18b_keyboard, value: 0, irq: controller_irq_line(k18b_ctrl), reason: "overrun"}
            end
            set k18b_inbox_list to k18b_keyboard.inbox
            append("k18b_inbox_list", floor(k18b_byte))
            set k18b_keyboard.inbox to k18b_inbox_list
            set k18b_irq to controller_irq_line(k18b_ctrl)
            give back {ok: yes, keyboard: k18b_keyboard, value: floor(k18b_byte), irq: k18b_irq, reason: "queued"}
        end
        set k18b_before to k18b_ctrl.irqs
        set k18b_received to controller_receive_ready(k18b_ctrl, k18b_byte)
        set k18b_keyboard.controller to k18b_received.controller
        if k18b_received.ok is yes then
            set k18b_keyboard.irqs to pk_sat_add(k18b_keyboard.irqs, (k18b_received.controller.irqs - k18b_before))
        else
            set k18b_keyboard.dropped to pk_sat_inc(k18b_keyboard.dropped)
        end
        give back {ok: k18b_received.ok, keyboard: k18b_keyboard, value: k18b_received.value, irq: k18b_received.irq, reason: k18b_received.reason}
    end
    to keyboard_deliver(k18b_keyboard, k18b_byte)
        set k18b_keyboard to pk_keyboard_sane_core(k18b_keyboard)
        if pk_is_byte(k18b_byte) is no then
            give back keyboard_deliver_ready(k18b_keyboard, k18b_byte)
        end
        if k18b_keyboard.failed_closed is yes then
            give back keyboard_deliver_ready(k18b_keyboard, k18b_byte)
        end
        if k18b_keyboard.set_error is yes then
            give back keyboard_deliver_ready(k18b_keyboard, k18b_byte)
        end
        if k18b_keyboard.controller.keyboard_enabled is no then
            give back keyboard_deliver_ready(k18b_keyboard, k18b_byte)
        end
        give back keyboard_deliver_ready(k18b_keyboard, k18b_byte)
    end
    to keyboard_send(k18_keyboard, k18_byte)
        if pk_keyboard_shape(k18_keyboard) is no then
            give back {ok: no, keyboard: pk_closed_keyboard("bad_keyboard_state"), value: 0, irq: 0, reason: "bad_keyboard_state"}
        end
        give back keyboard_deliver(k18_keyboard, k18_byte)
    end
    to keyboard_send_byte(k19_keyboard, k19_byte)
        give back keyboard_send(k19_keyboard, k19_byte)
    end
    to keyboard_send_bytes(k20_keyboard, k20_bytes)
        if pk_keyboard_shape(k20_keyboard) is no then
            give back {ok: no, keyboard: pk_closed_keyboard("bad_keyboard_state"), sent: [], results: [], dropped: 0, irq: 0, reason: "bad_keyboard_state"}
        end
        set k20_keyboard to pk_keyboard_sane_core(k20_keyboard)
        if is_list(k20_bytes) is no then
            set k20_keyboard.dropped to pk_sat_inc(k20_keyboard.dropped)
            give back {ok: no, keyboard: k20_keyboard, sent: [], results: [], dropped: 1, irq: 0, reason: "bad_bytes"}
        end
        set k20_sent to []
        set k20_results to []
        set k20_irq to 0
        set k20_dropped to 0
        set k20_ok to yes
        set k20_index to 0
        while k20_index < length(k20_bytes)
            if k20_index >= PS2_KBD_SEND_CAP then
                set k20_extra to length(k20_bytes) - k20_index
                set k20_dropped to k20_dropped + k20_extra
                set k20_keyboard.dropped to pk_sat_add(k20_keyboard.dropped, k20_extra)
                set k20_ok to no
                set k20_index to length(k20_bytes)
            else
                set k20_b to k20_bytes[k20_index]
                set k20_r to keyboard_deliver_ready(k20_keyboard, k20_b)
                set k20_keyboard to k20_r.keyboard
                if k20_r.ok is yes then
                    append("k20_sent", k20_r.value)
                else
                    set k20_ok to no
                    set k20_dropped to k20_dropped + 1
                end
                append("k20_results", {ok: k20_r.ok, value: k20_r.value, reason: k20_r.reason})
                if k20_r.irq is 1 then
                    set k20_irq to 1
                end
                set k20_index to k20_index + 1
            end
        end
        set k20_reason to "ok"
        if k20_ok is no then
            set k20_reason to "dropped"
        end
        give back {ok: k20_ok, keyboard: k20_keyboard, sent: k20_sent, results: k20_results, dropped: k20_dropped, irq: k20_irq, reason: k20_reason}
    end
    to keyboard_pending(k21_keyboard)
        if pk_keyboard_shape(k21_keyboard) is no then
            give back 0
        end
        set k21_inbox to 0
        if is_list(k21_keyboard.inbox) is yes then
            set k21_inbox to length(k21_keyboard.inbox)
        end
        if k21_inbox > PS2_KBD_INBOX_CAP then
            set k21_inbox to PS2_KBD_INBOX_CAP
        end
        set k21_ctrl_pending to 0
        if pk_controller_shape(k21_keyboard.controller) is yes then
            set k21_ctrl_pending to controller_pending_output(k21_keyboard.controller)
        end
        set k21_total to k21_ctrl_pending + k21_inbox
        if k21_total > PS2_COUNTER_CAP then
            set k21_total to PS2_COUNTER_CAP
        end
        give back k21_total
    end
    to keyboard_has_irq(k22_keyboard)
        if pk_keyboard_shape(k22_keyboard) is no then
            give back 0
        end
        if pk_controller_shape(k22_keyboard.controller) is no then
            give back 0
        end
        give back controller_irq_line(k22_keyboard.controller)
    end
    to keyboard_irq(k23_keyboard)
        set k23_events to []
        set k23_text to ""
        set k23_count to 0
        set k23_had to no
        if pk_keyboard_shape(k23_keyboard) is no then
            set k23_closed to pk_closed_keyboard("bad_keyboard_state")
            give back {ok: no, keyboard: k23_closed, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_closed), reason: "bad_keyboard_state"}
        end
        if pk_controller_shape(k23_keyboard.controller) is no then
            set k23_closed to keyboard_fail_closed(k23_keyboard, "bad_controller_state")
            give back {ok: no, keyboard: k23_closed, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_closed), reason: "bad_controller_state"}
        end
        set k23_raw_ctrl to k23_keyboard.controller
        if is_list(k23_raw_ctrl.out) is yes and length(k23_raw_ctrl.out) > 0 and is_list(k23_raw_ctrl.response_flags) is yes and length(k23_raw_ctrl.response_flags) is length(k23_raw_ctrl.out) then
            if pk_is_count(k23_raw_ctrl.out_index) is no or k23_raw_ctrl.out_index > length(k23_raw_ctrl.out) then
                set k23_bad_dropped to length(k23_raw_ctrl.out)
                set k23_raw_ctrl.dropped to pk_sat_add(k23_raw_ctrl.dropped, k23_bad_dropped)
                set k23_raw_ctrl.overrun to yes
                set k23_raw_ctrl.out to []
                set k23_raw_ctrl.response_flags to []
                set k23_raw_ctrl.out_index to 0
                set k23_raw_ctrl to controller_note_irq(k23_raw_ctrl)
                set k23_keyboard.controller to k23_raw_ctrl
                set k23_keyboard.dropped to pk_sat_add(k23_keyboard.dropped, k23_bad_dropped)
                give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "bad_controller_state"}
            end
        end
        set k23_keyboard to pk_keyboard_sane(k23_keyboard)
        set k23_keyboard.controller to pk_ensure_controller(k23_keyboard.controller)
        set k23_ctrl to k23_keyboard.controller
        if k23_keyboard.failed_closed is yes then
            set k23_reason to pk_closed_reason(k23_keyboard)
            set k23_kept to pk_ensure_text(k23_keyboard.init_reason)
            if k23_kept is "" or k23_kept is "ok" then
                set k23_keyboard to keyboard_fail_closed(k23_keyboard, k23_reason)
            else
                set k23_keyboard to keyboard_fail_closed(k23_keyboard, k23_kept)
            end
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: k23_reason}
        end
        if k23_keyboard.set_error is yes then
            set k23_keyboard to keyboard_fail_closed(k23_keyboard, "bad_scancode_set")
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "bad_scancode_set"}
        end
        if k23_ctrl.keyboard_enabled is no then
            set k23_disabled_dropped to controller_pending_output(k23_ctrl) + length(k23_keyboard.inbox)
            set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_disabled_dropped)
            set k23_keyboard.dropped to pk_sat_add(k23_keyboard.dropped, k23_disabled_dropped)
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl.bat_pending to no
            set k23_ctrl.overrun to no
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            set k23_keyboard.inbox to []
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "keyboard_disabled"}
        end
        if length(k23_ctrl.response_flags) is not length(k23_ctrl.out) then
            set k23_desync_dropped to length(k23_ctrl.out)
            set k23_ctrl.dropped to pk_sat_add(k23_ctrl.dropped, k23_desync_dropped)
            if k23_desync_dropped > 0 then
                set k23_ctrl.overrun to yes
            end
            set k23_keyboard.dropped to pk_sat_add(k23_keyboard.dropped, k23_desync_dropped)
            set k23_ctrl.out to []
            set k23_ctrl.response_flags to []
            set k23_ctrl.out_index to 0
            set k23_ctrl to controller_note_irq(k23_ctrl)
            set k23_keyboard.controller to k23_ctrl
            give back {ok: no, keyboard: k23_keyboard, events: [], text: "", count: 0, irq: keyboard_has_irq(k23_keyboard), reason: "bad_controller_state"}
        end
        set k23_inbox to k23_keyboard.inbox
        set k23_keyboard.inbox to []
        set k23_inbox_index to 0
        if controller_has_output(k23_keyboard.controller) is yes or length(k23_inbox) > 0 then
            set k23_had to yes
        end
        set k23_iterations to 0
        set k23_iter_cap to PS2_OUT_CAP + PS2_KBD_INBOX_CAP + 1
        while controller_has_output(k23_keyboard.controller) is yes or k23_inbox_index < length(k23_inbox)
            set k23_iterations to k23_iterations + 1
            if k23_iterations > k23_iter_cap then
                set k23_keyboard to keyboard_fail_closed(k23_keyboard, "controller_desync")
                give back {ok: no, keyboard: k23_keyboard, events: k23_events, text: k23_text, count: k23_count, irq: keyboard_has_irq(k23_keyboard), reason: "controller_desync"}
            end
            if controller_has_output(k23_keyboard.controller) is no then
                if k23_inbox_index < length(k23_inbox) then
                    set k23_byte to k23_inbox[k23_inbox_index]
                    set k23_inbox_index to k23_inbox_index + 1
                    set k23_before to k23_keyboard.controller.irqs
                    set k23_deliver to controller_receive_ready(k23_keyboard.controller, k23_byte)
                    set k23_keyboard.controller to k23_deliver.controller
                    if k23_deliver.ok is yes then
                        set k23_keyboard.irqs to pk_sat_add(k23_keyboard.irqs, (k23_deliver.controller.irqs - k23_before))
                    else
                        set k23_keyboard.dropped to pk_sat_inc(k23_keyboard.dropped)
                    end
                end
            end
            if controller_has_output(k23_keyboard.controller) is yes then
                set k23_read to controller_read_data_ready(k23_keyboard.controller)
                set k23_keyboard.controller to k23_read.controller
                if k23_read.ok is yes and k23_read.response is not yes then
                    if k23_keyboard.set_error is yes or k23_keyboard.failed_closed is yes then
                        set k23_keyboard.dropped to pk_sat_inc(k23_keyboard.dropped)
                    else
                        set k23_decoded to pk_decode_replay_ready_body(k23_keyboard, [k23_read.value])
                        set k23_keyboard to k23_decoded.keyboard
                        if is_list(k23_decoded.events) is yes then
                            set k23_event_index to 0
                            while k23_event_index < length(k23_decoded.events)
                                set k23_event to k23_decoded.events[k23_event_index]
                                if k23_event is not nothing then
                                    append("k23_events", k23_event)
                                    set k23_text to pk_append_capped(k23_text, pk_ensure_text(k23_event.text), PS2_TYPED_CAP)
                                    set k23_count to k23_count + 1
                                end
                                set k23_event_index to k23_event_index + 1
                            end
                        else
                            if k23_decoded.ok is yes and k23_decoded.event is not nothing then
                                append("k23_events", k23_decoded.event)
                                set k23_text to pk_append_capped(k23_text, pk_ensure_text(k23_decoded.text), PS2_TYPED_CAP)
                                set k23_count to k23_count + 1
                            end
                        end
                    end
                end
            end
        end
        set k23_keyboard.controller to controller_note_irq_ready(k23_keyboard.controller)
        set k23_keyboard to keyboard_sync_leds(k23_keyboard)
        if k23_had is yes then
            set k23_keyboard.handled to pk_sat_inc(k23_keyboard.handled)
        end
        give back {ok: yes, keyboard: k23_keyboard, events: k23_events, text: k23_text, count: k23_count, irq: keyboard_has_irq(k23_keyboard), reason: "ok"}
    end
    to keyboard_read_char(k24_keyboard)
        if pk_keyboard_shape(k24_keyboard) is no then
            give back {ok: no, keyboard: pk_closed_keyboard("bad_keyboard_state"), text: "", reason: "bad_keyboard_state"}
        end
        set k24_keyboard to pk_keyboard_sane(k24_keyboard)
        if k24_keyboard.failed_closed is yes or k24_keyboard.set_error is yes then
            set k24_lost to length(pk_ensure_list(k24_keyboard.queue))
            set k24_keyboard.queue to []
            set k24_keyboard.queue_index to 0
            set k24_keyboard.dropped to pk_sat_add(k24_keyboard.dropped, k24_lost)
            set k24_keyboard.reads to pk_sat_inc(k24_keyboard.reads)
            give back {ok: no, keyboard: k24_keyboard, text: "", reason: "fail_closed"}
        end
        set k24_total to length(pk_ensure_list(k24_keyboard.queue))
        set k24_keyboard.queue to pk_ensure_list(k24_keyboard.queue)
        set k24_index to pk_clamped_index(k24_keyboard.queue_index, k24_total)
        set k24_keyboard.queue_index to k24_index
        if k24_index >= k24_total then
            set k24_keyboard.queue to []
            set k24_keyboard.queue_index to 0
            give back {ok: no, keyboard: k24_keyboard, text: "", reason: "empty"}
        end
        set k24_entry to k24_keyboard.queue[k24_index]
        if is_text(k24_entry) is no then
            set k24_keyboard.dropped to pk_sat_inc(k24_keyboard.dropped)
            set k24_index to k24_index + 1
            set k24_keyboard.queue_index to k24_index
            set k24_keyboard.reads to pk_sat_inc(k24_keyboard.reads)
            if k24_index >= k24_total then
                set k24_keyboard.queue to []
                set k24_keyboard.queue_index to 0
            else
                if k24_index * 2 >= k24_total then
                    set k24_keyboard to pk_queue_compact(k24_keyboard)
                end
            end
            give back {ok: no, keyboard: k24_keyboard, text: "", reason: "bad_queue_entry"}
        end
        if length(bytes_from_text(k24_entry)) > PS2_QUEUE_ENTRY_CAP then
            set k24_entry to pk_cap_text(k24_entry, PS2_QUEUE_ENTRY_CAP)
            set k24_keyboard.dropped to pk_sat_inc(k24_keyboard.dropped)
        end
        set k24_text to pk_ensure_text(k24_entry)
        set k24_bytes to bytes_from_text(k24_text)
        if length(k24_bytes) > 1 then
            set k24_cut to 1
            set k24_first to pk_cap_text(k24_text, k24_cut)
            set k24_first_bytes to bytes_from_text(k24_first)
            while length(k24_first_bytes) < 1 and k24_cut < 4 and k24_cut < length(k24_bytes)
                set k24_cut to k24_cut + 1
                set k24_first to pk_cap_text(k24_text, k24_cut)
                set k24_first_bytes to bytes_from_text(k24_first)
            end
            if length(k24_first_bytes) < 1 then
                set k24_first to ""
                set k24_first_bytes to []
            end
            if length(k24_first_bytes) < length(k24_bytes) and length(k24_first_bytes) > 0 then
                set k24_rest_bytes to []
                set k24_bi to length(k24_first_bytes)
                while k24_bi < length(k24_bytes)
                    append("k24_rest_bytes", k24_bytes[k24_bi])
                    set k24_bi to k24_bi + 1
                end
                set k24_rest to bytes_text(k24_rest_bytes)
                set k24_queue2 to pk_ensure_list(k24_keyboard.queue)
                set k24_queue2 to pk_list_set(k24_queue2, k24_index, k24_rest)
                set k24_keyboard.queue to k24_queue2
                set k24_text to k24_first
            else
                set k24_index to k24_index + 1
                set k24_keyboard.queue_index to k24_index
            end
        else
            set k24_index to k24_index + 1
            set k24_keyboard.queue_index to k24_index
        end
        set k24_keyboard.reads to pk_sat_inc(k24_keyboard.reads)
        if k24_keyboard.queue_index >= length(pk_ensure_list(k24_keyboard.queue)) then
            set k24_keyboard.queue to []
            set k24_keyboard.queue_index to 0
        else
            if k24_keyboard.queue_index * 2 >= length(pk_ensure_list(k24_keyboard.queue)) then
                set k24_keyboard to pk_queue_compact(k24_keyboard)
            end
        end
        give back {ok: yes, keyboard: k24_keyboard, text: k24_text, reason: "ok"}
    end
    to keyboard_read_line(k25_keyboard)
        if pk_keyboard_shape(k25_keyboard) is no then
            give back {ok: no, keyboard: pk_closed_keyboard("bad_keyboard_state"), text: "", truncated: no, reason: "bad_keyboard_state"}
        end
        set k25_keyboard to pk_keyboard_sane(k25_keyboard)
        if k25_keyboard.failed_closed is yes or k25_keyboard.set_error is yes then
            set k25_lost to length(pk_ensure_list(k25_keyboard.queue))
            set k25_keyboard.queue to []
            set k25_keyboard.queue_index to 0
            set k25_keyboard.dropped to pk_sat_add(k25_keyboard.dropped, k25_lost)
            set k25_keyboard.reads to pk_sat_inc(k25_keyboard.reads)
            give back {ok: no, keyboard: k25_keyboard, text: "", truncated: no, reason: "fail_closed"}
        end
        set k25_keyboard.queue to pk_ensure_list(k25_keyboard.queue)
        set k25_total to length(k25_keyboard.queue)
        set k25_start to pk_clamped_index(k25_keyboard.queue_index, k25_total)
        set k25_keyboard.queue_index to k25_start
        if k25_start >= k25_total then
            set k25_keyboard.queue to []
            set k25_keyboard.queue_index to 0
            give back {ok: no, keyboard: k25_keyboard, text: "", truncated: no, reason: "empty"}
        end
        set k25_index to k25_start
        set k25_found to no
        set k25_newline to 0
        set k25_nl_offset to -1
        while k25_index < k25_total and k25_found is no
            set k25_scan_entry to k25_keyboard.queue[k25_index]
            if is_text(k25_scan_entry) is yes then
                set k25_scan_bytes to bytes_from_text(k25_scan_entry)
                set k25_bi to 0
                while k25_bi < length(k25_scan_bytes) and k25_found is no
                    if k25_scan_bytes[k25_bi] is 10 then
                        set k25_found to yes
                        set k25_newline to k25_index
                        set k25_nl_offset to k25_bi
                    end
                    set k25_bi to k25_bi + 1
                end
            end
            set k25_index to k25_index + 1
        end
        if k25_found is no then
            give back {ok: no, keyboard: k25_keyboard, text: "", truncated: no, reason: "partial"}
        end
        set k25_text to ""
        set k25_truncated to no
        set k25_j to k25_start
        while k25_j <= k25_newline
            set k25_entry to k25_keyboard.queue[k25_j]
            if is_text(k25_entry) is no then
                set k25_keyboard.dropped to pk_sat_inc(k25_keyboard.dropped)
                set k25_truncated to yes
                set k25_entry to ""
            else
                if length(bytes_from_text(k25_entry)) > PS2_QUEUE_ENTRY_CAP then
                    set k25_entry to pk_cap_text(k25_entry, PS2_QUEUE_ENTRY_CAP)
                    set k25_keyboard.dropped to pk_sat_inc(k25_keyboard.dropped)
                    set k25_truncated to yes
                end
            end
            set k25_add to pk_ensure_text(k25_entry)
            if k25_j is k25_newline then
                set k25_prefix to ""
                set k25_suffix to ""
                if k25_nl_offset >= 0 then
                    set k25_entry_bytes to bytes_from_text(k25_add)
                    set k25_pre_bytes to []
                    set k25_suf_bytes to []
                    set k25_pi to 0
                    while k25_pi < length(k25_entry_bytes)
                        if k25_pi < k25_nl_offset then
                            append("k25_pre_bytes", k25_entry_bytes[k25_pi])
                        else
                            if k25_pi > k25_nl_offset then
                                append("k25_suf_bytes", k25_entry_bytes[k25_pi])
                            end
                        end
                        set k25_pi to k25_pi + 1
                    end
                    if length(k25_pre_bytes) > 0 then
                        set k25_prefix to bytes_text(k25_pre_bytes)
                    end
                    if length(k25_suf_bytes) > 0 then
                        set k25_suffix to bytes_text(k25_suf_bytes)
                    end
                end
                set k25_have to length(bytes_from_text(k25_text))
                set k25_need to length(bytes_from_text(k25_prefix))
                set k25_limit to PS2_QUEUE_CAP - 1 - k25_have
                if k25_limit < 0 then
                    set k25_limit to 0
                end
                if k25_need > k25_limit then
                    set k25_room to k25_limit
                    if k25_room > 0 then
                        set k25_text to k25_text + pk_cap_text(k25_prefix, k25_room)
                    end
                    set k25_truncated to yes
                    set k25_keyboard.dropped to pk_sat_inc(k25_keyboard.dropped)
                else
                    set k25_text to k25_text + k25_prefix
                end
                set k25_have_nl to length(bytes_from_text(k25_text))
                if k25_have_nl > PS2_QUEUE_CAP then
                    set k25_text to pk_cap_text(k25_text, PS2_QUEUE_CAP)
                    set k25_truncated to yes
                    set k25_keyboard.dropped to pk_sat_inc(k25_keyboard.dropped)
                end
                set k25_text to k25_text + "\n"
                if k25_suffix is not "" then
                    set k25_q2 to pk_ensure_list(k25_keyboard.queue)
                    set k25_q2 to pk_list_set(k25_q2, k25_newline, k25_suffix)
                    set k25_keyboard.queue to k25_q2
                    set k25_keyboard.queue_index to k25_newline
                else
                    set k25_keyboard.queue_index to k25_newline + 1
                end
            else
                set k25_have to length(bytes_from_text(k25_text))
                set k25_need to length(bytes_from_text(k25_add))
                set k25_limit to PS2_QUEUE_CAP - 1
                if k25_have + k25_need > k25_limit then
                    set k25_room to k25_limit - k25_have
                    if k25_room > 0 then
                        set k25_text to k25_text + pk_cap_text(k25_add, k25_room)
                    end
                    set k25_truncated to yes
                    set k25_keyboard.dropped to pk_sat_inc(k25_keyboard.dropped)
                else
                    set k25_text to k25_text + k25_add
                end
            end
            set k25_j to k25_j + 1
        end
        set k25_consumed to k25_newline - k25_start
        if k25_suffix is "" then
            set k25_consumed to k25_consumed + 1
        end
        if k25_consumed < 0 then
            set k25_consumed to 0
        end
        set k25_keyboard.reads to pk_sat_add(k25_keyboard.reads, k25_consumed)
        set k25_keyboard to pk_queue_compact(k25_keyboard)
        give back {ok: yes, keyboard: k25_keyboard, text: k25_text, truncated: k25_truncated, reason: "ok"}
    end
    to keyboard_clear_buffer(k26_keyboard)
        set k26_keyboard to pk_keyboard_sane_core(k26_keyboard)
        set k26_keyboard.dropped to pk_sat_add(k26_keyboard.dropped, length(k26_keyboard.inbox))
        set k26_keyboard.queue to []
        set k26_keyboard.queue_index to 0
        set k26_keyboard.typed to ""
        set k26_keyboard.events to []
        set k26_keyboard.last_event to nothing
        set k26_keyboard.inbox to []
        set k26_keyboard.led_pending to no
        set k26_keyboard.extended to no
        set k26_keyboard.break_pending to no
        set k26_keyboard.pause_remaining to 0
        set k26_keyboard.pause_expected to []
        set k26_keyboard.pause_buffer to []
        set k26_keyboard.pause_seq to []
        give back k26_keyboard
    end
    to keyboard_flush(k27_keyboard)
        if pk_keyboard_shape(k27_keyboard) is no then
            give back pk_closed_keyboard("bad_keyboard_state")
        end
        set k27_keyboard to pk_keyboard_sane_core(k27_keyboard)
        set k27_ctrl to k27_keyboard.controller
        set k27_ctrl_index to pk_clamped_index(k27_ctrl.out_index, length(k27_ctrl.out))
        set k27_lost to length(k27_ctrl.out) - k27_ctrl_index
        set k27_lost to pk_sat_add(k27_lost, pk_text_list_byte_len(k27_keyboard.queue))
        set k27_lost to pk_sat_add(k27_lost, pk_text_byte_len(k27_keyboard.typed))
        set k27_lost to pk_sat_add(k27_lost, pk_event_list_byte_len(k27_keyboard.events))
        set k27_lost to pk_sat_add(k27_lost, pk_event_byte_len(k27_keyboard.last_event))
        set k27_lost to pk_sat_add(k27_lost, length(pk_ensure_list(k27_keyboard.inbox)))
        set k27_keyboard.dropped to pk_sat_add(k27_keyboard.dropped, k27_lost)
        set k27_ctrl.out to []
        set k27_ctrl.response_flags to []
        set k27_ctrl.out_index to 0
        set k27_ctrl.bat_pending to no
        set k27_ctrl.overrun to no
        set k27_ctrl.pending to ""
        set k27_ctrl.self_test_pending to no
        set k27_ctrl.bat_response_pending to no
        set k27_ctrl.last_was_command to no
        set k27_ctrl to controller_note_irq(k27_ctrl)
        set k27_keyboard.controller to k27_ctrl
        set k27_keyboard.events to []
        set k27_keyboard.queue to []
        set k27_keyboard.queue_index to 0
        set k27_keyboard.typed to ""
        set k27_keyboard.last_event to nothing
        set k27_keyboard.inbox to pk_ensure_list(k27_keyboard.inbox)
        set k27_keyboard.inbox to []
        set k27_keyboard.led_pending to no
        set k27_keyboard.extended to no
        set k27_keyboard.break_pending to no
        set k27_keyboard.pause_remaining to 0
        set k27_keyboard.pause_expected to []
        set k27_keyboard.pause_buffer to []
        set k27_keyboard.pause_seq to []
        give back k27_keyboard
    end
    to keyboard_modifiers(k28_keyboard)
        if pk_keyboard_shape(k28_keyboard) is no then
            set k28_keyboard to keyboard_new()
        end
        set k28_shift to no
        if pk_normalize_flag(k28_keyboard.left_shift) is yes or pk_normalize_flag(k28_keyboard.right_shift) is yes then
            set k28_shift to yes
        end
        set k28_ctrl to no
        if pk_normalize_flag(k28_keyboard.left_ctrl) is yes or pk_normalize_flag(k28_keyboard.right_ctrl) is yes then
            set k28_ctrl to yes
        end
        set k28_alt to no
        if pk_normalize_flag(k28_keyboard.left_alt) is yes or pk_normalize_flag(k28_keyboard.right_alt) is yes then
            set k28_alt to yes
        end
        give back {shift: k28_shift, ctrl: k28_ctrl, alt: k28_alt, caps: pk_normalize_flag(k28_keyboard.caps), num: pk_normalize_flag(k28_keyboard.num), scroll: pk_normalize_flag(k28_keyboard.scroll), leds: pk_ensure_count(k28_keyboard.leds)}
    end
    to keyboard_stats(k29_keyboard)
        set k29_keyboard to pk_keyboard_normalize(pk_keyboard_copy(k29_keyboard))
        set k29_type_text to pk_cap_text(k29_keyboard.typed, PS2_TYPED_CAP)
        give back {scancode_set: k29_keyboard.scancode_set, set_error: k29_keyboard.set_error, init: k29_keyboard.init, init_reason: k29_keyboard.init_reason, failed_closed: k29_keyboard.failed_closed, self_test: k29_keyboard.self_test, interface_ok: k29_keyboard.interface_ok, config: k29_keyboard.config, bytes: k29_keyboard.bytes, makes: k29_keyboard.makes, breaks: k29_keyboard.breaks, unknown: k29_keyboard.unknown, irqs: k29_keyboard.irqs, handled: k29_keyboard.handled, reads: k29_keyboard.reads, dropped: k29_keyboard.dropped, overflow: k29_keyboard.overflow, inbox: length(k29_keyboard.inbox), led_pending: k29_keyboard.led_pending, events: length(k29_keyboard.events), queued: pk_queue_pending(k29_keyboard), typed: k29_type_text, leds: k29_keyboard.leds, led_writes: k29_keyboard.led_writes, pending: keyboard_pending(k29_keyboard), irq_line: keyboard_has_irq(k29_keyboard)}
    end
    to keyboard_init(k30_keyboard)
        set k30_keyboard to pk_keyboard_sane_core(k30_keyboard)
        set k30_tables to pk_keyboard_canon_tables(k30_keyboard)
        set k30_keyboard to k30_tables.keyboard
        if k30_keyboard.set_error is yes and k30_tables.ok is yes and k30_keyboard.failed_closed is yes and pk_ensure_text(k30_keyboard.init_reason) is "bad_name_table" then
            set k30_keyboard.set_error to no
        end
        set k30_keyboard.self_test to no
        set k30_keyboard.interface_ok to no
        set k30_reset_ctrl to k30_keyboard.controller
        set k30_reset_ctrl.self_test_ok to no
        set k30_reset_ctrl.self_test_pending to no
        set k30_reset_ctrl.bat_response_pending to no
        set k30_keyboard.controller to k30_reset_ctrl
        set k30_stale to no
        if controller_has_output(k30_keyboard.controller) is yes then
            set k30_stale to yes
        end
        if length(k30_keyboard.inbox) > 0 then
            set k30_stale to yes
        end
        if k30_keyboard.controller.pending is not "" then
            set k30_stale to yes
        end
        if k30_keyboard.controller.bat_pending is yes then
            set k30_stale to yes
        end
        set k30_keyboard to keyboard_flush(k30_keyboard)
        set k30_keyboard to pk_reset_modifier_state(k30_keyboard)
        if k30_keyboard.set_error is yes then
            give back keyboard_fail_closed(k30_keyboard, "bad_scancode_set")
        end
        if k30_tables.ok is no then
            give back keyboard_fail_closed(k30_keyboard, "bad_name_table")
        end
        if k30_stale is yes then
            give back keyboard_fail_closed(k30_keyboard, "self_test")
        end
        set k30_ok to yes
        set k30_reason to "ok"
        set k30_ctrl to k30_keyboard.controller
        set k30_self to controller_command(k30_ctrl, PS2_CMD_SELF_TEST)
        set k30_ctrl to k30_self.controller
        set k30_self_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_self_read.controller
        if k30_self.ok is yes and k30_self_read.ok is yes and k30_self_read.response is yes and k30_self_read.value is PS2_SELFTEST_OK then
            set k30_keyboard.self_test to yes
        else
            set k30_ok to no
            set k30_reason to "self_test"
        end
        set k30_iface to controller_command(k30_ctrl, PS2_CMD_IFACE_TEST)
        set k30_ctrl to k30_iface.controller
        set k30_iface_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_iface_read.controller
        if k30_iface.ok is yes and k30_iface_read.ok is yes and k30_iface_read.response is yes and k30_iface_read.value is PS2_IFACE_OK then
            set k30_keyboard.interface_ok to yes
        else
            if k30_ok is yes then
                set k30_ok to no
                set k30_reason to "interface"
            end
        end
        set k30_disable to controller_command(k30_ctrl, PS2_CMD_DISABLE_KBD)
        set k30_ctrl to k30_disable.controller
        if k30_disable.ok is no and k30_ok is yes then
            set k30_ok to no
            set k30_reason to "disable"
        end
        set k30_config_cmd to controller_command(k30_ctrl, PS2_CMD_READ_CONFIG)
        set k30_ctrl to k30_config_cmd.controller
        set k30_config_read to controller_read_data(k30_ctrl)
        set k30_ctrl to k30_config_read.controller
        if (k30_config_cmd.ok is no or k30_config_read.ok is no or k30_config_read.response is not yes) and k30_ok is yes then
            set k30_ok to no
            set k30_reason to "config_read"
        end
        set k30_config to k30_config_read.value
        set k30_config to pk_set_bit(k30_config, 0, 1)
        set k30_config to pk_set_bit(k30_config, 4, 0)
        set k30_write_cmd to controller_command(k30_ctrl, PS2_CMD_WRITE_CONFIG)
        set k30_ctrl to k30_write_cmd.controller
        set k30_write to controller_write_data(k30_ctrl, k30_config)
        set k30_ctrl to k30_write.controller
        if (k30_write_cmd.ok is no or k30_write.ok is no or k30_write.reason is not "write_config") and k30_ok is yes then
            set k30_ok to no
            set k30_reason to "config_write"
        end
        set k30_enable to controller_command(k30_ctrl, PS2_CMD_ENABLE_KBD)
        set k30_ctrl to k30_enable.controller
        if (k30_enable.ok is no or k30_enable.reason is not "keyboard_enabled" or k30_ctrl.keyboard_enabled is no) and k30_ok is yes then
            set k30_ok to no
            set k30_reason to "enable"
        end
        set k30_keyboard.controller to k30_ctrl
        if k30_ok is no then
            give back keyboard_fail_closed(k30_keyboard, k30_reason)
        end
        set k30_keyboard.config to k30_config
        set k30_keyboard.init to yes
        set k30_keyboard.init_reason to "ok"
        set k30_keyboard.failed_closed to no
        give back k30_keyboard
    end
    to pk_machine_shape(m0_value)
        if is_record(m0_value) is no then
            give back no
        end
        if m0_value.kind is not "ps2-keyboard-machine" then
            give back no
        end
        give back yes
    end
    to pk_machine_sane(m0_machine)
        if pk_machine_shape(m0_machine) is no then
            give back keyboard_machine_new()
        end
        set m0_machine to {kind: "ps2-keyboard-machine", keyboard: m0_machine.keyboard, irq: m0_machine.irq, vector: m0_machine.vector, data_port: m0_machine.data_port, status_port: m0_machine.status_port, command_port: m0_machine.command_port, mouse_irq: m0_machine.mouse_irq, irqs: m0_machine.irqs, handled: m0_machine.handled}
        set m0_machine.kind to "ps2-keyboard-machine"
        if pk_keyboard_shape(m0_machine.keyboard) is no then
            set m0_machine.keyboard to keyboard_new()
        else
            set m0_machine.keyboard to pk_keyboard_sane(m0_machine.keyboard)
        end
        set m0_machine.irq to PS2_IRQ_KEYBOARD
        set m0_machine.vector to PS2_VECTOR_KEYBOARD
        set m0_machine.data_port to PS2_DATA_PORT
        set m0_machine.status_port to PS2_STATUS_PORT
        set m0_machine.command_port to PS2_COMMAND_PORT
        set m0_machine.mouse_irq to PS2_IRQ_MOUSE
        set m0_machine.irqs to pk_ensure_count(m0_machine.irqs)
        set m0_machine.handled to pk_ensure_count(m0_machine.handled)
        give back m0_machine
    end
    to pk_machine_copy(mc_machine)
        if pk_machine_shape(mc_machine) is no then
            give back {kind: "ps2-keyboard-machine", keyboard: keyboard_new(), irq: PS2_IRQ_KEYBOARD, vector: PS2_VECTOR_KEYBOARD, data_port: PS2_DATA_PORT, status_port: PS2_STATUS_PORT, command_port: PS2_COMMAND_PORT, mouse_irq: PS2_IRQ_MOUSE, irqs: 0, handled: 0}
        end
        give back {kind: "ps2-keyboard-machine", keyboard: pk_keyboard_copy(mc_machine.keyboard), irq: mc_machine.irq, vector: mc_machine.vector, data_port: mc_machine.data_port, status_port: mc_machine.status_port, command_port: mc_machine.command_port, mouse_irq: mc_machine.mouse_irq, irqs: mc_machine.irqs, handled: mc_machine.handled}
    end
    to keyboard_machine_new()
        set m1_keyboard to keyboard_init(keyboard_new())
        give back {kind: "ps2-keyboard-machine", keyboard: m1_keyboard, irq: PS2_IRQ_KEYBOARD, vector: PS2_VECTOR_KEYBOARD, data_port: PS2_DATA_PORT, status_port: PS2_STATUS_PORT, command_port: PS2_COMMAND_PORT, mouse_irq: PS2_IRQ_MOUSE, irqs: 0, handled: 0}
    end
    to keyboard_machine_send(m2_machine, m2_byte)
        set m2_machine to pk_machine_sane(m2_machine)
        set m2_before to m2_machine.keyboard
        set m2_result to keyboard_send(m2_before, m2_byte)
        set m2_machine.keyboard to m2_result.keyboard
        set m2_delta to m2_result.keyboard.irqs - m2_before.irqs
        if m2_delta > 0 then
            set m2_machine.irqs to pk_sat_add(m2_machine.irqs, m2_delta)
        end
        give back {ok: m2_result.ok, machine: m2_machine, keyboard: m2_result.keyboard, value: m2_result.value, irq: m2_result.irq, reason: m2_result.reason}
    end
    to keyboard_machine_send_bytes(m3_machine, m3_bytes)
        set m3_machine to pk_machine_sane(m3_machine)
        set m3_before to m3_machine.keyboard
        set m3_result to keyboard_send_bytes(m3_before, m3_bytes)
        set m3_machine.keyboard to m3_result.keyboard
        set m3_delta to m3_result.keyboard.irqs - m3_before.irqs
        if m3_delta > 0 then
            set m3_machine.irqs to pk_sat_add(m3_machine.irqs, m3_delta)
        end
        give back {ok: m3_result.ok, machine: m3_machine, keyboard: m3_result.keyboard, sent: m3_result.sent, results: m3_result.results, dropped: m3_result.dropped, irq: m3_result.irq, reason: m3_result.reason}
    end
    to keyboard_machine_irq(m4_machine)
        set m4_machine to pk_machine_sane(m4_machine)
        set m4_before to m4_machine.keyboard
        set m4_result to keyboard_irq(m4_before)
        set m4_machine.keyboard to m4_result.keyboard
        set m4_handled_delta to m4_result.keyboard.handled - m4_before.handled
        if m4_handled_delta > 0 then
            set m4_machine.handled to pk_sat_add(m4_machine.handled, m4_handled_delta)
        end
        set m4_irq_delta to m4_result.keyboard.irqs - m4_before.irqs
        if m4_irq_delta > 0 then
            set m4_machine.irqs to pk_sat_add(m4_machine.irqs, m4_irq_delta)
        end
        give back {ok: m4_result.ok, machine: m4_machine, keyboard: m4_result.keyboard, events: m4_result.events, text: m4_result.text, count: m4_result.count, irq: m4_result.irq, reason: m4_result.reason}
    end
    to keyboard_machine_read_char(m5_machine)
        set m5_machine to pk_machine_sane(m5_machine)
        set m5_result to keyboard_read_char(m5_machine.keyboard)
        set m5_machine.keyboard to m5_result.keyboard
        give back {ok: m5_result.ok, machine: m5_machine, keyboard: m5_result.keyboard, text: m5_result.text, reason: m5_result.reason}
    end
    to keyboard_machine_read_line(m6_machine)
        set m6_machine to pk_machine_sane(m6_machine)
        set m6_result to keyboard_read_line(m6_machine.keyboard)
        set m6_machine.keyboard to m6_result.keyboard
        give back {ok: m6_result.ok, machine: m6_machine, keyboard: m6_result.keyboard, text: m6_result.text, truncated: m6_result.truncated, reason: m6_result.reason}
    end
    to keyboard_machine_flush(m7_machine)
        set m7_machine to pk_machine_sane(m7_machine)
        set m7_machine.keyboard to keyboard_flush(m7_machine.keyboard)
        give back {ok: yes, machine: m7_machine, keyboard: m7_machine.keyboard, reason: "ok"}
    end
    to keyboard_machine_stats(m8_machine)
        set m8_machine to pk_machine_sane(pk_machine_copy(m8_machine))
        give back {kind: m8_machine.kind, irq: m8_machine.irq, vector: m8_machine.vector, mouse_irq: m8_machine.mouse_irq, irqs: m8_machine.irqs, handled: m8_machine.handled, keyboard: keyboard_stats(m8_machine.keyboard)}
    end
end
