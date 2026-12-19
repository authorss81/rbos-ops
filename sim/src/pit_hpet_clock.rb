module SimPitHpetClock
    constant PIT_BASE_HZ to 1193182
    constant PIT_MAX_DIVISOR to 65535
    constant DEFAULT_TICK_HZ to 100
    constant NS_PER_SECOND to 1000000000
    constant FS_PER_NS to 1000000
    constant FS_PER_SECOND to 1000000000000000
    constant HPET_BASE to 4272947200
    constant DEFAULT_HPET_PERIOD_FS to 10000000
    constant HPET_COUNTER_SPAN to 4294967296
    constant HPET_TIMER_COUNT to 8
    constant MAX_ALARMS to 256
    constant MAX_ADVANCE_NS to 1000000000000
    constant MAX_ADVANCE_FS to 1000000000000000000
    constant MAX_ELAPSED_NS to 9000000000000
    constant MAX_ELAPSED_FS to 9000000000000000000
    constant MAX_PERIOD_FS to 1000000000000000000
    constant MAX_TICK_CAPACITY to 9000000000000000000
    constant MAX_EPOCHS to 1000000
    constant MAX_TIMELINE_NS to 9000000000000000000
    constant SPLIT_BASE to 67108864

    to is_integer_value(chk_value)
        if is_number(chk_value) is no then
            give back no
        end
        if chk_value is not chk_value then
            give back no
        end
        if chk_value > MAX_ELAPSED_FS then
            give back no
        end
        if chk_value < -MAX_ELAPSED_FS then
            give back no
        end
        if floor(chk_value) is not chk_value then
            give back no
        end
        give back yes
    end

    to is_flag_value(chk_value)
        if chk_value is yes then
            give back yes
        end
        if chk_value is no then
            give back yes
        end
        give back no
    end

    to is_count_value(chk_value)
        if is_integer_value(chk_value) is no then
            give back no
        end
        if chk_value < 0 then
            give back no
        end
        give back yes
    end

    to safe_count(chk_value)
        if is_count_value(chk_value) is no then
            give back 0
        end
        if chk_value <= 0 then
            give back 0
        end
        give back chk_value
    end

    to clamp_epochs(chk_value)
        set v_epochs to safe_count(chk_value)
        if v_epochs > MAX_EPOCHS then
            give back MAX_EPOCHS
        end
        give back v_epochs
    end

    to sat_add(chk_value, chk_delta)
        set v_sat to safe_count(chk_value)
        if is_count_value(chk_delta) is no then
            give back v_sat
        end
        set v_sum to v_sat + chk_delta
        if v_sum > MAX_ELAPSED_FS then
            give back MAX_ELAPSED_FS
        end
        give back v_sum
    end

    to sat_mul_add(chk_base, chk_unit, chk_count)
        if is_count_value(chk_base) is no then
            give back 0
        end
        set v_base to chk_base
        if is_count_value(chk_unit) is no then
            give back v_base
        end
        if is_count_value(chk_count) is no then
            give back v_base
        end
        if chk_unit <= 0 then
            give back v_base
        end
        if chk_count <= 0 then
            give back v_base
        end
        if v_base >= MAX_ELAPSED_FS then
            give back MAX_ELAPSED_FS
        end
        set v_room to floor((MAX_ELAPSED_FS - v_base) / chk_unit)
        if chk_count > v_room then
            give back MAX_ELAPSED_FS
        end
        set v_total to v_base + (chk_unit * chk_count)
        if v_total > MAX_ELAPSED_FS then
            give back MAX_ELAPSED_FS
        end
        give back v_total
    end

    to split_from_count(chk_value)
        if is_count_value(chk_value) is no then
            give back {hi: 0, lo: 0}
        end
        set sfc_hi to floor(chk_value / SPLIT_BASE)
        set sfc_lo to chk_value - (sfc_hi * SPLIT_BASE)
        if sfc_lo < 0 then
            set sfc_hi to sfc_hi - 1
            set sfc_lo to sfc_lo + SPLIT_BASE
        end
        if sfc_lo >= SPLIT_BASE then
            set sfc_carry to floor(sfc_lo / SPLIT_BASE)
            set sfc_hi to sfc_hi + sfc_carry
            set sfc_lo to sfc_lo - (sfc_carry * SPLIT_BASE)
        end
        give back {hi: sfc_hi, lo: sfc_lo}
    end

    to split_add(chk_a, chk_b)
        set sa_lo to chk_a.lo + chk_b.lo
        set sa_hi to chk_a.hi + chk_b.hi
        if sa_lo >= SPLIT_BASE then
            set sa_carry to floor(sa_lo / SPLIT_BASE)
            set sa_hi to sa_hi + sa_carry
            set sa_lo to sa_lo - (sa_carry * SPLIT_BASE)
        end
        give back {hi: sa_hi, lo: sa_lo}
    end

    to split_sub(chk_a, chk_b)
        set ss_lo to chk_a.lo - chk_b.lo
        set ss_hi to chk_a.hi - chk_b.hi
        if ss_lo < 0 then
            set ss_lo to ss_lo + SPLIT_BASE
            set ss_hi to ss_hi - 1
        end
        give back {hi: ss_hi, lo: ss_lo}
    end

    to split_cmp(chk_a, chk_b)
        if chk_a.hi > chk_b.hi then
            give back 1
        end
        if chk_a.hi < chk_b.hi then
            give back -1
        end
        if chk_a.lo > chk_b.lo then
            give back 1
        end
        if chk_a.lo < chk_b.lo then
            give back -1
        end
        give back 0
    end

    to split_mul(chk_a, chk_b)
        set sm_ll to chk_a.lo * chk_b.lo
        set sm_llhi to floor(sm_ll / SPLIT_BASE)
        set sm_llo to sm_ll - (sm_llhi * SPLIT_BASE)
        set sm_hi to (chk_a.hi * chk_b.hi * SPLIT_BASE) + (chk_a.hi * chk_b.lo) + (chk_a.lo * chk_b.hi) + sm_llhi
        give back {hi: sm_hi, lo: sm_llo}
    end

    to split_to_num(chk_a)
        give back (chk_a.hi * SPLIT_BASE) + chk_a.lo
    end

    to split_to_big(chk_a)
        if chk_a.hi < 0 then
            give back {l0: 0, l1: 0, l2: 0, l3: 0}
        end
        set stb_l0 to chk_a.lo
        set stb_l1 to chk_a.hi mod SPLIT_BASE
        set stb_l2 to floor(chk_a.hi / SPLIT_BASE)
        give back {l0: stb_l0, l1: stb_l1, l2: stb_l2, l3: 0}
    end

    to big_add(chk_a, chk_b)
        set ba_t0 to chk_a.l0 + chk_b.l0
        set ba_c0 to floor(ba_t0 / SPLIT_BASE)
        set ba_l0 to ba_t0 - (ba_c0 * SPLIT_BASE)
        set ba_t1 to chk_a.l1 + chk_b.l1 + ba_c0
        set ba_c1 to floor(ba_t1 / SPLIT_BASE)
        set ba_l1 to ba_t1 - (ba_c1 * SPLIT_BASE)
        set ba_t2 to chk_a.l2 + chk_b.l2 + ba_c1
        set ba_c2 to floor(ba_t2 / SPLIT_BASE)
        set ba_l2 to ba_t2 - (ba_c2 * SPLIT_BASE)
        set ba_t3 to chk_a.l3 + chk_b.l3 + ba_c2
        give back {l0: ba_l0, l1: ba_l1, l2: ba_l2, l3: ba_t3}
    end

    to big_cmp(chk_a, chk_b)
        if chk_a.l3 > chk_b.l3 then
            give back 1
        end
        if chk_a.l3 < chk_b.l3 then
            give back -1
        end
        if chk_a.l2 > chk_b.l2 then
            give back 1
        end
        if chk_a.l2 < chk_b.l2 then
            give back -1
        end
        if chk_a.l1 > chk_b.l1 then
            give back 1
        end
        if chk_a.l1 < chk_b.l1 then
            give back -1
        end
        if chk_a.l0 > chk_b.l0 then
            give back 1
        end
        if chk_a.l0 < chk_b.l0 then
            give back -1
        end
        give back 0
    end

    to big_mul_small(chk_big, chk_value)
        if is_count_value(chk_value) is no then
            give back {l0: 0, l1: 0, l2: 0, l3: 0}
        end
        if chk_value <= 0 then
            give back {l0: 0, l1: 0, l2: 0, l3: 0}
        end
        set bms_t0 to chk_big.l0 * chk_value
        set bms_c0 to floor(bms_t0 / SPLIT_BASE)
        set bms_l0 to bms_t0 - (bms_c0 * SPLIT_BASE)
        set bms_t1 to chk_big.l1 * chk_value + bms_c0
        set bms_c1 to floor(bms_t1 / SPLIT_BASE)
        set bms_l1 to bms_t1 - (bms_c1 * SPLIT_BASE)
        set bms_t2 to chk_big.l2 * chk_value + bms_c1
        set bms_c2 to floor(bms_t2 / SPLIT_BASE)
        set bms_l2 to bms_t2 - (bms_c2 * SPLIT_BASE)
        set bms_t3 to chk_big.l3 * chk_value + bms_c2
        set bms_c3 to floor(bms_t3 / SPLIT_BASE)
        set bms_l3 to bms_t3 - (bms_c3 * SPLIT_BASE)
        give back {l0: bms_l0, l1: bms_l1, l2: bms_l2, l3: bms_l3}
    end

    to big_sub(chk_a, chk_b)
        set bs_t0 to chk_a.l0 - chk_b.l0
        if bs_t0 < 0 then
            set bs_t0 to bs_t0 + SPLIT_BASE
            set bs_b0 to 1
        else
            set bs_b0 to 0
        end
        set bs_t1 to chk_a.l1 - chk_b.l1 - bs_b0
        if bs_t1 < 0 then
            set bs_t1 to bs_t1 + SPLIT_BASE
            set bs_b1 to 1
        else
            set bs_b1 to 0
        end
        set bs_t2 to chk_a.l2 - chk_b.l2 - bs_b1
        if bs_t2 < 0 then
            set bs_t2 to bs_t2 + SPLIT_BASE
            set bs_b2 to 1
        else
            set bs_b2 to 0
        end
        set bs_t3 to chk_a.l3 - chk_b.l3 - bs_b2
        give back {l0: bs_t0, l1: bs_t1, l2: bs_t2, l3: bs_t3}
    end

    to big_shift_digit(chk_big, chk_digit)
        give back {
            l0: chk_digit,
            l1: chk_big.l0,
            l2: chk_big.l1,
            l3: chk_big.l2
        }
    end

    to big_to_split(chk_big)
        set bts_hi to chk_big.l1 + (chk_big.l2 * SPLIT_BASE) + (chk_big.l3 * SPLIT_BASE * SPLIT_BASE)
        give back {hi: bts_hi, lo: chk_big.l0}
    end

    to big_to_num(chk_big)
        give back split_to_num(big_to_split(chk_big))
    end

    to big_divmod_count(chk_big, chk_divisor, chk_cap)
        if is_count_value(chk_divisor) is no then
            give back {q: 0, r: 0}
        end
        if chk_divisor <= 0 then
            give back {q: 0, r: 0}
        end
        if is_count_value(chk_cap) is no then
            set chk_cap to MAX_ELAPSED_FS
        end
        set bdc_div to split_to_big(split_from_count(chk_divisor))
        set bdc_rem to {l0: 0, l1: 0, l2: 0, l3: 0}
        set bdc_quo to {l0: 0, l1: 0, l2: 0, l3: 0}
        set bdc_limbs to [chk_big.l3, chk_big.l2, chk_big.l1, chk_big.l0]
        for each bdc_limb in bdc_limbs
            set bdc_rem to big_shift_digit(bdc_rem, bdc_limb)
            set bdc_lo to 0
            set bdc_hi to SPLIT_BASE - 1
            while bdc_lo < bdc_hi
                set bdc_mid to floor((bdc_lo + bdc_hi + 1) / 2)
                set bdc_prod to big_mul_small(bdc_div, bdc_mid)
                if big_cmp(bdc_prod, bdc_rem) <= 0 then
                    set bdc_lo to bdc_mid
                else
                    set bdc_hi to bdc_mid - 1
                end
            end
            if bdc_lo > 0 then
                set bdc_prod to big_mul_small(bdc_div, bdc_lo)
                set bdc_rem to big_sub(bdc_rem, bdc_prod)
            end
            set bdc_quo to big_shift_digit(bdc_quo, bdc_lo)
        end
        set bdc_capbig to split_to_big(split_from_count(chk_cap))
        if big_cmp(bdc_quo, bdc_capbig) > 0 then
            give back {q: chk_cap, r: 0}
        end
        set bdc_q to big_to_num(bdc_quo)
        if bdc_q > chk_cap then
            set bdc_q to chk_cap
        end
        set bdc_r to big_to_num(bdc_rem)
        if bdc_r > chk_divisor then
            set bdc_r to chk_divisor
        end
        give back {q: bdc_q, r: bdc_r}
    end

    to count_divmod(chk_value, chk_divisor, chk_cap)
        if is_count_value(chk_value) is no then
            give back {q: 0, r: 0}
        end
        if is_count_value(chk_divisor) is no then
            give back {q: 0, r: 0}
        end
        if chk_divisor <= 0 then
            give back {q: 0, r: 0}
        end
        if is_count_value(chk_cap) is no then
            set chk_cap to MAX_ELAPSED_FS
        end
        set cd_big to split_to_big(split_from_count(chk_value))
        give back big_divmod_count(cd_big, chk_divisor, chk_cap)
    end

    to split_divmod(chk_a, chk_divisor, chk_maxq)
        if is_count_value(chk_divisor) is no then
            give back {q: 0, qs: {hi: 0, lo: 0}, r: 0, rs: {hi: 0, lo: 0}}
        end
        if chk_divisor <= 0 then
            give back {q: 0, qs: {hi: 0, lo: 0}, r: 0, rs: {hi: 0, lo: 0}}
        end
        if chk_a.hi < 0 then
            give back {q: 0, qs: {hi: 0, lo: 0}, r: 0, rs: {hi: 0, lo: 0}}
        end
        if is_count_value(chk_maxq) is no then
            set chk_maxq to 0
        end
        if chk_divisor <= SPLIT_BASE then
            set sd_qhi to floor(chk_a.hi / chk_divisor)
            set sd_rhi to chk_a.hi - (sd_qhi * chk_divisor)
            set sd_part to (sd_rhi * SPLIT_BASE) + chk_a.lo
            set sd_qlo to floor(sd_part / chk_divisor)
            set sd_rem to sd_part - (sd_qlo * chk_divisor)
            set sd_qsplit to {hi: sd_qhi, lo: sd_qlo}
            if split_cmp(sd_qsplit, split_from_count(chk_maxq)) > 0 then
                give back {q: chk_maxq, qs: split_from_count(chk_maxq), r: 0, rs: {hi: 0, lo: 0}}
            end
            set sd_rs to split_from_count(sd_rem)
            give back {q: split_to_num(sd_qsplit), qs: sd_qsplit, r: sd_rem, rs: sd_rs}
        end
        set sd_big to split_to_big(chk_a)
        set sd_div to big_divmod_count(sd_big, chk_divisor, chk_maxq)
        set sd_qs to split_from_count(sd_div.q)
        set sd_rs to split_from_count(sd_div.r)
        give back {q: sd_div.q, qs: sd_qs, r: sd_div.r, rs: sd_rs}
    end

    to exact_add_capped(chk_a, chk_b, chk_cap)
        set eac_a to split_add(split_from_count(chk_a), split_from_count(chk_b))
        set eac_cap to split_from_count(chk_cap)
        if split_cmp(eac_a, eac_cap) > 0 then
            give back chk_cap
        end
        give back split_to_num(eac_a)
    end

    to exact_sub_capped(chk_a, chk_b, chk_cap)
        if is_count_value(chk_a) is no then
            give back 0
        end
        if is_count_value(chk_b) is no then
            give back chk_a
        end
        if chk_a <= chk_b then
            give back 0
        end
        set esc_a to split_from_count(chk_a)
        set esc_b to split_from_count(chk_b)
        set esc_d to split_sub(esc_a, esc_b)
        if split_cmp(esc_d, split_from_count(chk_cap)) > 0 then
            give back chk_cap
        end
        give back split_to_num(esc_d)
    end

    to exact_diff(chk_a, chk_b)
        if is_count_value(chk_a) is no then
            give back 0
        end
        if is_count_value(chk_b) is no then
            give back chk_a
        end
        set ed_a to split_from_count(chk_a)
        set ed_b to split_from_count(chk_b)
        if split_cmp(ed_a, ed_b) <= 0 then
            give back 0
        end
        give back split_to_num(split_sub(ed_a, ed_b))
    end

    to timeline_ns_from_epochs(chk_epochs, chk_elapsed_ns)
        set tne_epochs to clamp_epochs(chk_epochs)
        set tne_elapsed to safe_count(chk_elapsed_ns)
        if tne_elapsed > MAX_ELAPSED_NS then
            set tne_elapsed to MAX_ELAPSED_NS
        end
        set tne_big to big_add(big_mul_small(split_to_big(split_from_count(MAX_ELAPSED_NS)), tne_epochs), split_to_big(split_from_count(tne_elapsed)))
        if big_cmp(tne_big, split_to_big(split_from_count(MAX_TIMELINE_NS))) > 0 then
            give back MAX_TIMELINE_NS
        end
        give back big_to_num(tne_big)
    end

    to hpet_elapsed_ns(chk_hpet)
        set hen_elapsed to safe_count(chk_hpet.elapsed_fs)
        if hen_elapsed > MAX_ELAPSED_FS then
            set hen_elapsed to MAX_ELAPSED_FS
        end
        set hen_div to split_divmod(split_from_count(hen_elapsed), FS_PER_NS, MAX_ELAPSED_NS)
        give back hen_div.q
    end

    to absolute_ticks(chk_epochs, chk_elapsed, chk_max_unit, chk_period, chk_cap)
        if is_count_value(chk_epochs) is no then
            set chk_epochs to 0
        end
        set at_epochs to clamp_epochs(chk_epochs)
        set at_elapsed to safe_count(chk_elapsed)
        if at_elapsed > chk_max_unit then
            set at_elapsed to chk_max_unit
        end
        if is_count_value(chk_max_unit) is no then
            give back 0
        end
        if is_count_value(chk_period) is no then
            give back 0
        end
        if chk_period <= 0 then
            give back 0
        end
        if is_count_value(chk_cap) is no then
            give back 0
        end
        set at_epoch_big to split_to_big(split_from_count(chk_max_unit))
        set at_big to big_mul_small(at_epoch_big, at_epochs)
        set at_big to big_add(at_big, split_to_big(split_from_count(at_elapsed)))
        set at_div to big_divmod_count(at_big, chk_period, chk_cap)
        give back at_div.q
    end

    to is_alarm_index_value(chk_value)
        if is_integer_value(chk_value) is no then
            give back no
        end
        if chk_value < -1 then
            give back no
        end
        if chk_value > MAX_TIMELINE_NS then
            give back no
        end
        give back yes
    end

    to is_alarm_entry(chk_alarm)
        if is_record(chk_alarm) is no then
            give back no
        end
        if is_count_value(chk_alarm.at) is no then
            give back no
        end
        if chk_alarm.at > MAX_TIMELINE_NS then
            give back no
        end
        if is_flag_value(chk_alarm.fired) is no then
            give back no
        end
        give back yes
    end

    to is_alarm_list(chk_alarms)
        if is_list(chk_alarms) is no then
            give back no
        end
        if length(chk_alarms) > MAX_ALARMS then
            give back no
        end
        for each chk_alarm in chk_alarms
            if is_alarm_entry(chk_alarm) is no then
                give back no
            end
        end
        give back yes
    end

    to pending_alarm_list(chk_alarms)
        if is_alarm_list(chk_alarms) is no then
            give back []
        end
        set v_pending to []
        for each chk_alarm in chk_alarms
            if chk_alarm.fired is not yes then
                set v_pending to push(v_pending, {at: chk_alarm.at, fired: no})
            end
        end
        give back v_pending
    end

    to copy_alarm_list(chk_alarms)
        if is_alarm_list(chk_alarms) is no then
            give back []
        end
        set v_copied to []
        for each chk_alarm in chk_alarms
            set v_copied to push(v_copied, {at: chk_alarm.at, fired: chk_alarm.fired})
        end
        give back v_copied
    end

    to due_alarm_count(chk_alarms, chk_now)
        if is_alarm_list(chk_alarms) is no then
            give back 0
        end
        if is_count_value(chk_now) is no then
            give back 0
        end
        set v_due to 0
        for each chk_alarm in chk_alarms
            if chk_alarm.fired is not yes then
                if chk_alarm.at <= chk_now then
                    set v_due to v_due + 1
                end
            end
        end
        give back v_due
    end

    to safe_positive(chk_value, chk_fallback)
        if is_integer_value(chk_value) is no then
            give back chk_fallback
        end
        if chk_value <= 0 then
            give back chk_fallback
        end
        give back chk_value
    end

    to clamp_positive(v1_value, v1_fallback)
        give back safe_positive(v1_value, v1_fallback)
    end

    to clamp_bounded(v89_value, v89_fallback, v89_max)
        set v89_result to safe_positive(v89_value, v89_fallback)
        if v89_result > v89_max then
            give back v89_fallback
        end
        give back v89_result
    end

    to pit_divisor_for(v26_hz)
        set v26_rate to clamp_positive(v26_hz, DEFAULT_TICK_HZ)
        set v26_divisor to floor((PIT_BASE_HZ + floor(v26_rate / 2)) / v26_rate)
        if v26_divisor < 1 then
            set v26_divisor to 1
        end
        if v26_divisor > PIT_MAX_DIVISOR then
            set v26_divisor to PIT_MAX_DIVISOR
        end
        give back v26_divisor
    end

    to pit_period_ns_for(v27_hz)
        set v27_rate to clamp_positive(v27_hz, DEFAULT_TICK_HZ)
        set v27_period to floor(NS_PER_SECOND / v27_rate)
        if v27_period < 1 then
            set v27_period to 1
        end
        give back v27_period
    end

    to repair_count(chk_value, chk_max)
        if is_number(chk_value) is no then
            give back 0
        end
        if chk_value is not chk_value then
            give back 0
        end
        if chk_value <= 0 then
            give back 0
        end
        if chk_value > chk_max then
            give back chk_max
        end
        if floor(chk_value) is not chk_value then
            give back 0
        end
        give back chk_value
    end

    to clone_alarm_values(chk_alarms)
        if is_list(chk_alarms) is no then
            give back chk_alarms
        end
        set cav_out to []
        for each cav_alarm in chk_alarms
            if is_record(cav_alarm) is yes then
                set cav_out to push(cav_out, {at: cav_alarm.at, fired: cav_alarm.fired})
            else
                set cav_out to push(cav_out, cav_alarm)
            end
        end
        give back cav_out
    end

    to repair_alarm_list(chk_alarms)
        if is_list(chk_alarms) is no then
            give back []
        end
        set ral_out to []
        for each ral_alarm in chk_alarms
            if length(ral_out) >= MAX_ALARMS then
                break
            end
            if is_record(ral_alarm) is yes then
                if is_count_value(ral_alarm.at) is yes then
                    if ral_alarm.at <= MAX_TIMELINE_NS then
                        if is_flag_value(ral_alarm.fired) is yes then
                            set ral_out to push(ral_out, {at: ral_alarm.at, fired: ral_alarm.fired})
                        else
                            set ral_out to push(ral_out, {at: ral_alarm.at, fired: no})
                        end
                    end
                end
            end
        end
        give back ral_out
    end

    to hpet_clone(chk_hpet)
        if is_record(chk_hpet) is no then
            give back chk_hpet
        end
        give back {
            kind: chk_hpet.kind,
            base: chk_hpet.base,
            period_fs: chk_hpet.period_fs,
            tick_capacity: chk_hpet.tick_capacity,
            counter: chk_hpet.counter,
            total_ticks: chk_hpet.total_ticks,
            elapsed_fs: chk_hpet.elapsed_fs,
            epochs: chk_hpet.epochs,
            tick_base: chk_hpet.tick_base,
            running: chk_hpet.running,
            wraps: chk_hpet.wraps,
            reads: chk_hpet.reads,
            writes: chk_hpet.writes,
            advances: chk_hpet.advances,
            alarms: clone_alarm_values(chk_hpet.alarms),
            alarm_hits: chk_hpet.alarm_hits,
            last_alarm: chk_hpet.last_alarm,
            timers: chk_hpet.timers
        }
    end

    to pit_clone(chk_pit)
        if is_record(chk_pit) is no then
            give back chk_pit
        end
        give back {
            kind: chk_pit.kind,
            base_hz: chk_pit.base_hz,
            hz: chk_pit.hz,
            divisor: chk_pit.divisor,
            period_ns: chk_pit.period_ns,
            elapsed_ns: chk_pit.elapsed_ns,
            epochs: chk_pit.epochs,
            tick_base: chk_pit.tick_base,
            ticks: chk_pit.ticks,
            fires: chk_pit.fires,
            running: chk_pit.running,
            reads: chk_pit.reads,
            writes: chk_pit.writes,
            advances: chk_pit.advances,
            alarms: clone_alarm_values(chk_pit.alarms),
            alarm_hits: chk_pit.alarm_hits,
            last_alarm: chk_pit.last_alarm
        }
    end

    to tick_source_clone(chk_source)
        if is_record(chk_source) is no then
            give back chk_source
        end
        give back {
            kind: chk_source.kind,
            hz: chk_source.hz,
            period_ns: chk_source.period_ns,
            elapsed_ns: chk_source.elapsed_ns,
            epochs: chk_source.epochs,
            tick_base: chk_source.tick_base,
            ticks: chk_source.ticks,
            fires: chk_source.fires,
            running: chk_source.running,
            reads: chk_source.reads,
            advances: chk_source.advances
        }
    end

    to clock_clone(chk_clock)
        if is_record(chk_clock) is no then
            give back chk_clock
        end
        give back {
            kind: chk_clock.kind,
            source: chk_clock.source,
            hpet: hpet_clone(chk_clock.hpet),
            pit: pit_clone(chk_clock.pit),
            last_now_ns: chk_clock.last_now_ns,
            tick_remainder_fs: chk_clock.tick_remainder_fs,
            selections: chk_clock.selections,
            advances: chk_clock.advances,
            reads: chk_clock.reads,
            writes: chk_clock.writes,
            alarms: clone_alarm_values(chk_clock.alarms),
            alarm_hits: chk_clock.alarm_hits,
            last_alarm: chk_clock.last_alarm
        }
    end

    to hpet_prepare(chk_hpet)
        if is_record(chk_hpet) is no then
            give back chk_hpet
        end
        set hp_out to hpet_clone(chk_hpet)
        set hp_out.period_fs to clamp_bounded(hp_out.period_fs, DEFAULT_HPET_PERIOD_FS, MAX_PERIOD_FS)
        set hp_out.tick_capacity to clamp_bounded(hp_out.tick_capacity, HPET_COUNTER_SPAN, MAX_TICK_CAPACITY)
        give back hp_out
    end

    to pit_prepare(chk_pit)
        if is_record(chk_pit) is no then
            give back chk_pit
        end
        set pp_out to pit_clone(chk_pit)
        set pp_out.period_ns to safe_positive(pp_out.period_ns, pit_period_ns_for(pp_out.hz))
        give back pp_out
    end

    to tick_source_prepare(chk_source)
        if is_record(chk_source) is no then
            give back chk_source
        end
        set tsp_out to tick_source_clone(chk_source)
        set tsp_out.period_ns to safe_positive(tsp_out.period_ns, pit_period_ns_for(tsp_out.hz))
        give back tsp_out
    end

    to hpet_is_valid(chk_hpet)
        if is_record(chk_hpet) is no then
            give back no
        end
        if chk_hpet.kind is not "hpet" then
            give back no
        end
        if is_count_value(chk_hpet.base) is no then
            give back no
        end
        if chk_hpet.base is not HPET_BASE then
            give back no
        end
        if is_count_value(chk_hpet.period_fs) is no then
            give back no
        end
        if chk_hpet.period_fs <= 0 then
            give back no
        end
        if chk_hpet.period_fs > MAX_PERIOD_FS then
            give back no
        end
        if is_count_value(chk_hpet.tick_capacity) is no then
            give back no
        end
        if chk_hpet.tick_capacity <= 0 then
            give back no
        end
        if chk_hpet.tick_capacity > MAX_TICK_CAPACITY then
            give back no
        end
        if is_count_value(chk_hpet.timers) is no then
            give back no
        end
        if chk_hpet.timers is not HPET_TIMER_COUNT then
            give back no
        end
        if is_count_value(chk_hpet.counter) is no then
            give back no
        end
        if is_count_value(chk_hpet.total_ticks) is no then
            give back no
        end
        if is_count_value(chk_hpet.elapsed_fs) is no then
            give back no
        end
        if is_count_value(chk_hpet.epochs) is no then
            give back no
        end
        if chk_hpet.epochs > MAX_EPOCHS then
            give back no
        end
        if is_count_value(chk_hpet.tick_base) is no then
            give back no
        end
        if is_flag_value(chk_hpet.running) is no then
            give back no
        end
        if is_count_value(chk_hpet.wraps) is no then
            give back no
        end
        if is_count_value(chk_hpet.reads) is no then
            give back no
        end
        if is_count_value(chk_hpet.writes) is no then
            give back no
        end
        if is_count_value(chk_hpet.advances) is no then
            give back no
        end
        if is_alarm_list(chk_hpet.alarms) is no then
            give back no
        end
        if is_count_value(chk_hpet.alarm_hits) is no then
            give back no
        end
        if is_alarm_index_value(chk_hpet.last_alarm) is no then
            give back no
        end
        set hv_div to count_divmod(chk_hpet.total_ticks, chk_hpet.tick_capacity, MAX_ELAPSED_FS)
        if chk_hpet.wraps is not hv_div.q then
            give back no
        end
        if chk_hpet.counter is not hv_div.r then
            give back no
        end
        give back yes
    end

    to pit_is_valid(chk_pit)
        if is_record(chk_pit) is no then
            give back no
        end
        if chk_pit.kind is not "pit" then
            give back no
        end
        if is_count_value(chk_pit.base_hz) is no then
            give back no
        end
        if chk_pit.base_hz is not PIT_BASE_HZ then
            give back no
        end
        if is_count_value(chk_pit.hz) is no then
            give back no
        end
        if chk_pit.hz <= 0 then
            give back no
        end
        if is_count_value(chk_pit.divisor) is no then
            give back no
        end
        if chk_pit.divisor <= 0 then
            give back no
        end
        if chk_pit.divisor > PIT_MAX_DIVISOR then
            give back no
        end
        if chk_pit.divisor is not pit_divisor_for(chk_pit.hz) then
            give back no
        end
        if is_count_value(chk_pit.period_ns) is no then
            give back no
        end
        if chk_pit.period_ns <= 0 then
            give back no
        end
        if chk_pit.period_ns > MAX_ELAPSED_NS then
            give back no
        end
        if is_count_value(chk_pit.elapsed_ns) is no then
            give back no
        end
        if chk_pit.elapsed_ns > MAX_ELAPSED_NS then
            give back no
        end
        if is_count_value(chk_pit.epochs) is no then
            give back no
        end
        if chk_pit.epochs > MAX_EPOCHS then
            give back no
        end
        if is_count_value(chk_pit.tick_base) is no then
            give back no
        end
        if is_count_value(chk_pit.ticks) is no then
            give back no
        end
        if is_count_value(chk_pit.fires) is no then
            give back no
        end
        if is_flag_value(chk_pit.running) is no then
            give back no
        end
        if is_count_value(chk_pit.reads) is no then
            give back no
        end
        if is_count_value(chk_pit.writes) is no then
            give back no
        end
        if is_count_value(chk_pit.advances) is no then
            give back no
        end
        if is_alarm_list(chk_pit.alarms) is no then
            give back no
        end
        if is_count_value(chk_pit.alarm_hits) is no then
            give back no
        end
        if is_alarm_index_value(chk_pit.last_alarm) is no then
            give back no
        end
        give back yes
    end

    to tick_source_is_valid(chk_source)
        if is_record(chk_source) is no then
            give back no
        end
        if chk_source.kind is not "tick_source" then
            give back no
        end
        if is_count_value(chk_source.hz) is no then
            give back no
        end
        if chk_source.hz <= 0 then
            give back no
        end
        if is_count_value(chk_source.period_ns) is no then
            give back no
        end
        if chk_source.period_ns <= 0 then
            give back no
        end
        if chk_source.period_ns > MAX_ELAPSED_NS then
            give back no
        end
        if is_count_value(chk_source.elapsed_ns) is no then
            give back no
        end
        if chk_source.elapsed_ns > MAX_ELAPSED_NS then
            give back no
        end
        if is_count_value(chk_source.epochs) is no then
            give back no
        end
        if chk_source.epochs > MAX_EPOCHS then
            give back no
        end
        if is_count_value(chk_source.tick_base) is no then
            give back no
        end
        if is_count_value(chk_source.ticks) is no then
            give back no
        end
        if is_count_value(chk_source.fires) is no then
            give back no
        end
        if is_flag_value(chk_source.running) is no then
            give back no
        end
        if is_count_value(chk_source.reads) is no then
            give back no
        end
        if is_count_value(chk_source.advances) is no then
            give back no
        end
        give back yes
    end

    to clock_core_valid(chk_clock, chk_strict_source)
        if is_record(chk_clock) is no then
            give back no
        end
        if chk_clock.kind is not "clock" then
            give back no
        end
        if is_text(chk_clock.source) is no then
            give back no
        end
        if chk_strict_source is yes then
            if chk_clock.source is not "hpet" then
                if chk_clock.source is not "pit" then
                    give back no
                end
            end
        end
        if hpet_is_valid(chk_clock.hpet) is no then
            give back no
        end
        if pit_is_valid(chk_clock.pit) is no then
            give back no
        end
        if is_count_value(chk_clock.last_now_ns) is no then
            give back no
        end
        if chk_clock.last_now_ns > MAX_TIMELINE_NS then
            give back no
        end
        if is_count_value(chk_clock.tick_remainder_fs) is no then
            give back no
        end
        if chk_clock.tick_remainder_fs >= FS_PER_NS then
            give back no
        end
        if is_count_value(chk_clock.selections) is no then
            give back no
        end
        if is_count_value(chk_clock.advances) is no then
            give back no
        end
        if is_count_value(chk_clock.reads) is no then
            give back no
        end
        if is_count_value(chk_clock.writes) is no then
            give back no
        end
        if is_alarm_list(chk_clock.alarms) is no then
            give back no
        end
        if is_count_value(chk_clock.alarm_hits) is no then
            give back no
        end
        if is_alarm_index_value(chk_clock.last_alarm) is no then
            give back no
        end
        give back yes
    end

    to clock_is_valid(chk_clock)
        give back clock_core_valid(chk_clock, yes)
    end

    to clock_is_valid_lenient(chk_clock)
        give back clock_core_valid(chk_clock, no)
    end

    to hpet_now_ns(v15_hpet)
        if hpet_is_valid(v15_hpet) is no then
            give back 0
        end
        set v15_epochs to clamp_epochs(v15_hpet.epochs)
        set v15_elapsed to hpet_elapsed_ns(v15_hpet)
        give back timeline_ns_from_epochs(v15_epochs, v15_elapsed)
    end

    to pit_now_ns(v34_pit)
        if pit_is_valid(v34_pit) is no then
            give back 0
        end
        set v34_epochs to clamp_epochs(v34_pit.epochs)
        set v34_elapsed to safe_count(v34_pit.elapsed_ns)
        if v34_elapsed > MAX_ELAPSED_NS then
            set v34_elapsed to MAX_ELAPSED_NS
        end
        give back timeline_ns_from_epochs(v34_epochs, v34_elapsed)
    end

    to tick_source_now_ns(v65_source)
        if tick_source_is_valid(v65_source) is no then
            give back 0
        end
        set v65_epochs to clamp_epochs(v65_source.epochs)
        set v65_elapsed to safe_count(v65_source.elapsed_ns)
        if v65_elapsed > MAX_ELAPSED_NS then
            set v65_elapsed to MAX_ELAPSED_NS
        end
        give back timeline_ns_from_epochs(v65_epochs, v65_elapsed)
    end

    to hpet_new_with(v3_period_fs, v3_span)
        set v3_period to clamp_bounded(v3_period_fs, DEFAULT_HPET_PERIOD_FS, MAX_PERIOD_FS)
        set v3_capacity to clamp_bounded(v3_span, HPET_COUNTER_SPAN, MAX_TICK_CAPACITY)
        give back {
            kind: "hpet",
            base: HPET_BASE,
            period_fs: v3_period,
            tick_capacity: v3_capacity,
            counter: 0,
            total_ticks: 0,
            elapsed_fs: 0,
            epochs: 0,
            tick_base: 0,
            running: no,
            wraps: 0,
            reads: 0,
            writes: 0,
            advances: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1,
            timers: HPET_TIMER_COUNT
        }
    end

    to hpet_new()
        give back hpet_new_with(DEFAULT_HPET_PERIOD_FS, HPET_COUNTER_SPAN)
    end

    to new_hpet()
        give back hpet_new()
    end

    to hpet_period_ns(v6_hpet)
        set v6_work to hpet_prepare(v6_hpet)
        if hpet_is_valid(v6_work) is no then
            give back 0
        end
        set v6_ns to split_divmod(split_from_count(v6_work.period_fs), FS_PER_NS, MAX_ELAPSED_NS).q
        if v6_ns < 1 then
            set v6_ns to 1
        end
        give back v6_ns
    end

    to hpet_period_fs(v7_hpet)
        set v7_work to hpet_prepare(v7_hpet)
        if hpet_is_valid(v7_work) is no then
            give back DEFAULT_HPET_PERIOD_FS
        end
        give back v7_work.period_fs
    end

    to hpet_base_hz(v8_hpet)
        set v8_work to hpet_prepare(v8_hpet)
        if hpet_is_valid(v8_work) is no then
            give back 0
        end
        give back split_divmod(split_from_count(FS_PER_SECOND), v8_work.period_fs, MAX_ELAPSED_FS).q
    end

    to hpet_sync(v9_hpet)
        if is_record(v9_hpet) is no then
            give back v9_hpet
        end
        if v9_hpet.kind is not "hpet" then
            give back hpet_clone(v9_hpet)
        end
        set v9_out to hpet_clone(v9_hpet)
        set v9_out.base to HPET_BASE
        set v9_out.period_fs to clamp_bounded(v9_out.period_fs, DEFAULT_HPET_PERIOD_FS, MAX_PERIOD_FS)
        set v9_out.tick_capacity to clamp_bounded(v9_out.tick_capacity, HPET_COUNTER_SPAN, MAX_TICK_CAPACITY)
        set v9_out.timers to HPET_TIMER_COUNT
        if is_flag_value(v9_out.running) is no then
            set v9_out.running to no
        end
        if is_alarm_index_value(v9_out.last_alarm) is no then
            set v9_out.last_alarm to -1
        end
        set v9_out.alarms to repair_alarm_list(v9_out.alarms)
        set v9_out.elapsed_fs to repair_count(v9_out.elapsed_fs, MAX_ELAPSED_FS)
        set v9_out.epochs to repair_count(v9_out.epochs, MAX_EPOCHS)
        set v9_out.reads to repair_count(v9_out.reads, MAX_ELAPSED_FS)
        set v9_out.writes to repair_count(v9_out.writes, MAX_ELAPSED_FS)
        set v9_out.advances to repair_count(v9_out.advances, MAX_ELAPSED_FS)
        set v9_out.alarm_hits to repair_count(v9_out.alarm_hits, MAX_ELAPSED_FS)
        set v9_base_ticks to absolute_ticks(v9_out.epochs, 0, MAX_ELAPSED_FS, v9_out.period_fs, MAX_ELAPSED_FS)
        set v9_abs_ticks to absolute_ticks(v9_out.epochs, v9_out.elapsed_fs, MAX_ELAPSED_FS, v9_out.period_fs, MAX_ELAPSED_FS)
        set v9_out.tick_base to v9_base_ticks
        set v9_previous to repair_count(v9_out.total_ticks, MAX_ELAPSED_FS)
        set v9_ticks to v9_abs_ticks
        if v9_ticks < v9_previous then
            set v9_ticks to v9_previous
        end
        set v9_out.total_ticks to v9_ticks
        set v9_div to count_divmod(v9_ticks, v9_out.tick_capacity, MAX_ELAPSED_FS)
        set v9_out.wraps to v9_div.q
        set v9_out.counter to v9_div.r
        give back v9_out
    end

    to hpet_start(v10_hpet)
        set v10_original to hpet_clone(v10_hpet)
        set v10_work to hpet_prepare(v10_hpet)
        if hpet_is_valid(v10_work) is no then
            give back v10_original
        end
        set v10_work.running to yes
        set v10_work.writes to sat_add(v10_work.writes, 1)
        give back v10_work
    end

    to hpet_stop(v11_hpet)
        set v11_original to hpet_clone(v11_hpet)
        set v11_work to hpet_prepare(v11_hpet)
        if hpet_is_valid(v11_work) is no then
            give back v11_original
        end
        set v11_work.running to no
        set v11_work.writes to sat_add(v11_work.writes, 1)
        give back v11_work
    end

    to hpet_fire_alarms(v21_hpet)
        set v21_original to hpet_clone(v21_hpet)
        set v21_work to hpet_prepare(v21_hpet)
        if hpet_is_valid(v21_work) is no then
            give back v21_original
        end
        set v21_now to hpet_now_ns(v21_work)
        set v21_out to []
        set v21_hits to 0
        set v21_last to v21_work.last_alarm
        for each v21_alarm in v21_work.alarms
            if v21_alarm.fired is not yes then
                if v21_alarm.at <= v21_now then
                    set v21_hits to v21_hits + 1
                    if v21_alarm.at > v21_last then
                        set v21_last to v21_alarm.at
                    end
                else
                    set v21_out to push(v21_out, {at: v21_alarm.at, fired: no})
                end
            end
        end
        set v21_work.alarms to v21_out
        set v21_work.alarm_hits to sat_add(v21_work.alarm_hits, v21_hits)
        if v21_hits > 0 then
            set v21_work.last_alarm to v21_last
        end
        give back v21_work
    end

    to hpet_advance_fs(v12_hpet, v12_fs)
        set v12_original to hpet_clone(v12_hpet)
        set v12_work to hpet_prepare(v12_hpet)
        if hpet_is_valid(v12_work) is no then
            give back {
                ok: no,
                hpet: v12_original,
                fires: 0,
                ticks: 0,
                nanoseconds: 0,
                reason: "bad_hpet"
            }
        end
        if is_integer_value(v12_fs) is no then
            give back {
                ok: no,
                hpet: v12_original,
                fires: 0,
                ticks: v12_work.total_ticks,
                nanoseconds: hpet_now_ns(v12_work),
                reason: "bad_fs"
            }
        end
        if v12_fs < 0 then
            give back {
                ok: no,
                hpet: v12_original,
                fires: 0,
                ticks: v12_work.total_ticks,
                nanoseconds: hpet_now_ns(v12_work),
                reason: "bad_fs"
            }
        end
        if v12_fs > MAX_ADVANCE_FS then
            give back {
                ok: no,
                hpet: v12_original,
                fires: 0,
                ticks: v12_work.total_ticks,
                nanoseconds: hpet_now_ns(v12_work),
                reason: "too_large"
            }
        end
        if v12_work.running is no then
            give back {
                ok: yes,
                hpet: v12_work,
                fires: 0,
                ticks: v12_work.total_ticks,
                nanoseconds: hpet_now_ns(v12_work),
                reason: "stopped"
            }
        end
        set v12_epochs to v12_work.epochs
        set v12_next to v12_work.elapsed_fs + v12_fs
        if v12_fs > 0 then
            if v12_next >= MAX_ELAPSED_FS + MAX_ADVANCE_FS then
                give back {
                    ok: no,
                    hpet: v12_original,
                    fires: 0,
                    ticks: v12_work.total_ticks,
                    nanoseconds: hpet_now_ns(v12_work),
                    reason: "too_large"
                }
            end
            if v12_next > MAX_ELAPSED_FS then
                if v12_epochs >= MAX_EPOCHS then
                    set v12_next to MAX_ELAPSED_FS
                else
                    set v12_next to v12_next - MAX_ELAPSED_FS
                    set v12_epochs to clamp_epochs(v12_epochs + 1)
                end
            end
        end
        set v12_work.epochs to v12_epochs
        set v12_work.elapsed_fs to v12_next
        set v12_work to hpet_sync(v12_work)
        set v12_work.advances to sat_add(v12_work.advances, 1)
        set v12_now to hpet_now_ns(v12_work)
        set v12_fired to due_alarm_count(v12_work.alarms, v12_now)
        set v12_work to hpet_fire_alarms(v12_work)
        give back {
            ok: yes,
            hpet: v12_work,
            fires: v12_fired,
            ticks: v12_work.total_ticks,
            nanoseconds: hpet_now_ns(v12_work),
            reason: "ok"
        }
    end

    to hpet_advance_ns(v13_hpet, v13_ns)
        set v13_original to hpet_clone(v13_hpet)
        set v13_work to hpet_prepare(v13_hpet)
        if hpet_is_valid(v13_work) is no then
            give back {
                ok: no,
                hpet: v13_original,
                fires: 0,
                ticks: 0,
                nanoseconds: 0,
                reason: "bad_hpet"
            }
        end
        if is_integer_value(v13_ns) is no then
            give back {
                ok: no,
                hpet: v13_original,
                fires: 0,
                ticks: v13_work.total_ticks,
                nanoseconds: hpet_now_ns(v13_work),
                reason: "bad_ns"
            }
        end
        if v13_ns < 0 then
            give back {
                ok: no,
                hpet: v13_original,
                fires: 0,
                ticks: v13_work.total_ticks,
                nanoseconds: hpet_now_ns(v13_work),
                reason: "bad_ns"
            }
        end
        if v13_ns > MAX_ADVANCE_NS then
            give back {
                ok: no,
                hpet: v13_original,
                fires: 0,
                ticks: v13_work.total_ticks,
                nanoseconds: hpet_now_ns(v13_work),
                reason: "too_large"
            }
        end
        give back hpet_advance_fs(v13_work, v13_ns * FS_PER_NS)
    end

    to hpet_tick_once(v14_hpet)
        set v14_original to hpet_clone(v14_hpet)
        set v14_work to hpet_prepare(v14_hpet)
        if hpet_is_valid(v14_work) is no then
            give back {ok: no, hpet: v14_original, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_hpet"}
        end
        give back hpet_advance_fs(v14_work, v14_work.period_fs)
    end

    to hpet_now_us(v16_hpet)
        if hpet_is_valid(v16_hpet) is no then
            give back 0
        end
        give back floor(hpet_now_ns(v16_hpet) / 1000)
    end

    to hpet_now_ms(v17_hpet)
        if hpet_is_valid(v17_hpet) is no then
            give back 0
        end
        give back floor(hpet_now_ns(v17_hpet) / 1000000)
    end

    to hpet_seconds(v18_hpet)
        if hpet_is_valid(v18_hpet) is no then
            give back 0
        end
        give back floor(hpet_now_ns(v18_hpet) / NS_PER_SECOND)
    end

    to hpet_now_s(v74_hpet)
        give back hpet_seconds(v74_hpet)
    end

    to hpet_counter(v19_hpet)
        if hpet_is_valid(v19_hpet) is no then
            give back 0
        end
        give back v19_hpet.counter
    end

    to hpet_read(v20_hpet)
        set v20_original to hpet_clone(v20_hpet)
        set v20_work to hpet_prepare(v20_hpet)
        if hpet_is_valid(v20_work) is no then
            give back {
                ok: no,
                hpet: v20_original,
                counter: 0,
                ticks: 0,
                nanoseconds: 0,
                wraps: 0,
                period_fs: DEFAULT_HPET_PERIOD_FS,
                reason: "bad_hpet"
            }
        end
        set v20_work.reads to sat_add(v20_work.reads, 1)
        give back {
            ok: yes,
            hpet: v20_work,
            counter: v20_work.counter,
            ticks: v20_work.total_ticks,
            nanoseconds: hpet_now_ns(v20_work),
            wraps: v20_work.wraps,
            period_fs: v20_work.period_fs,
            reason: "ok"
        }
    end

    to hpet_set_alarm(v22_hpet, v22_at)
        set v22_original to hpet_clone(v22_hpet)
        set v22_work to hpet_prepare(v22_hpet)
        if hpet_is_valid(v22_work) is no then
            give back {ok: no, hpet: v22_original, index: -1, reason: "bad_hpet"}
        end
        if is_integer_value(v22_at) is no then
            give back {ok: no, hpet: v22_original, index: -1, reason: "bad_at"}
        end
        if v22_at > MAX_TIMELINE_NS then
            give back {ok: no, hpet: v22_original, index: -1, reason: "too_large"}
        end
        set v22_now to hpet_now_ns(v22_work)
        if v22_at < v22_now then
            give back {ok: no, hpet: v22_original, index: -1, reason: "in_past"}
        end
        set v22_pending to pending_alarm_list(v22_work.alarms)
        if length(v22_pending) >= MAX_ALARMS then
            give back {ok: no, hpet: v22_original, index: -1, reason: "full"}
        end
        set v22_work.alarms to push(v22_pending, {at: v22_at, fired: no})
        set v22_work.writes to sat_add(v22_work.writes, 1)
        give back {
            ok: yes,
            hpet: v22_work,
            index: length(v22_work.alarms) - 1,
            reason: "ok"
        }
    end

    to hpet_pending_alarms(v23_hpet)
        set v23_work to hpet_prepare(v23_hpet)
        if hpet_is_valid(v23_work) is no then
            give back 0
        end
        set v23_count to 0
        for each v23_alarm in v23_work.alarms
            if v23_alarm.fired is not yes then
                set v23_count to v23_count + 1
            end
        end
        give back v23_count
    end

    to hpet_reset(v24_hpet)
        set v24_original to hpet_clone(v24_hpet)
        set v24_work to hpet_prepare(v24_hpet)
        if hpet_is_valid(v24_work) is no then
            give back v24_original
        end
        set v24_work.counter to 0
        set v24_work.total_ticks to 0
        set v24_work.elapsed_fs to 0
        set v24_work.epochs to 0
        set v24_work.tick_base to 0
        set v24_work.wraps to 0
        set v24_work.alarms to []
        set v24_work.alarm_hits to 0
        set v24_work.last_alarm to -1
        set v24_work.reads to 0
        set v24_work.advances to 0
        set v24_work.writes to sat_add(v24_work.writes, 1)
        give back v24_work
    end

    to hpet_stats(v25_hpet)
        set v25_work to hpet_prepare(v25_hpet)
        if hpet_is_valid(v25_work) is no then
            give back {ok: no, reason: "bad_hpet"}
        end
        set v25_period_ns to split_divmod(split_from_count(v25_work.period_fs), FS_PER_NS, MAX_ELAPSED_NS).q
        if v25_period_ns < 1 then
            set v25_period_ns to 1
        end
        give back {
            kind: v25_work.kind,
            base: v25_work.base,
            period_fs: v25_work.period_fs,
            period_ns: v25_period_ns,
            tick_capacity: v25_work.tick_capacity,
            counter: v25_work.counter,
            total_ticks: v25_work.total_ticks,
            nanoseconds: hpet_now_ns(v25_work),
            running: v25_work.running,
            wraps: v25_work.wraps,
            reads: v25_work.reads,
            advances: v25_work.advances,
            alarms: length(v25_work.alarms),
            pending_alarms: hpet_pending_alarms(v25_work),
            alarm_hits: v25_work.alarm_hits
        }
    end

    to pit_new(v28_hz)
        set v28_rate to clamp_positive(v28_hz, DEFAULT_TICK_HZ)
        give back {
            kind: "pit",
            base_hz: PIT_BASE_HZ,
            hz: v28_rate,
            divisor: pit_divisor_for(v28_rate),
            period_ns: pit_period_ns_for(v28_rate),
            elapsed_ns: 0,
            epochs: 0,
            tick_base: 0,
            ticks: 0,
            fires: 0,
            running: no,
            reads: 0,
            writes: 0,
            advances: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1
        }
    end

    to new_pit(v29_hz)
        give back pit_new(v29_hz)
    end

    to pit_start(v30_pit)
        set v30_original to pit_clone(v30_pit)
        set v30_work to pit_prepare(v30_pit)
        if pit_is_valid(v30_work) is no then
            give back v30_original
        end
        set v30_work.running to yes
        set v30_work.writes to sat_add(v30_work.writes, 1)
        give back v30_work
    end

    to pit_stop(v31_pit)
        set v31_original to pit_clone(v31_pit)
        set v31_work to pit_prepare(v31_pit)
        if pit_is_valid(v31_work) is no then
            give back v31_original
        end
        set v31_work.running to no
        set v31_work.writes to sat_add(v31_work.writes, 1)
        give back v31_work
    end

    to pit_fire_alarms(v39_pit)
        set v39_original to pit_clone(v39_pit)
        set v39_work to pit_prepare(v39_pit)
        if pit_is_valid(v39_work) is no then
            give back v39_original
        end
        set v39_now to pit_now_ns(v39_work)
        set v39_out to []
        set v39_hits to 0
        set v39_last to v39_work.last_alarm
        for each v39_alarm in v39_work.alarms
            if v39_alarm.fired is not yes then
                if v39_alarm.at <= v39_now then
                    set v39_hits to v39_hits + 1
                    if v39_alarm.at > v39_last then
                        set v39_last to v39_alarm.at
                    end
                else
                    set v39_out to push(v39_out, {at: v39_alarm.at, fired: no})
                end
            end
        end
        set v39_work.alarms to v39_out
        set v39_work.alarm_hits to sat_add(v39_work.alarm_hits, v39_hits)
        if v39_hits > 0 then
            set v39_work.last_alarm to v39_last
        end
        give back v39_work
    end

    to pit_advance_ns(v32_pit, v32_ns)
        set v32_original to pit_clone(v32_pit)
        set v32_work to pit_prepare(v32_pit)
        if pit_is_valid(v32_work) is no then
            give back {
                ok: no,
                pit: v32_original,
                fires: 0,
                ticks: 0,
                nanoseconds: 0,
                reason: "bad_pit"
            }
        end
        if is_integer_value(v32_ns) is no then
            give back {
                ok: no,
                pit: v32_original,
                fires: 0,
                ticks: v32_work.ticks,
                nanoseconds: pit_now_ns(v32_work),
                reason: "bad_ns"
            }
        end
        if v32_ns < 0 then
            give back {
                ok: no,
                pit: v32_original,
                fires: 0,
                ticks: v32_work.ticks,
                nanoseconds: pit_now_ns(v32_work),
                reason: "bad_ns"
            }
        end
        if v32_ns > MAX_ADVANCE_NS then
            give back {
                ok: no,
                pit: v32_original,
                fires: 0,
                ticks: v32_work.ticks,
                nanoseconds: pit_now_ns(v32_work),
                reason: "too_large"
            }
        end
        if v32_work.running is no then
            give back {
                ok: yes,
                pit: v32_work,
                fires: 0,
                ticks: v32_work.ticks,
                nanoseconds: pit_now_ns(v32_work),
                reason: "stopped"
            }
        end
        set v32_period to v32_work.period_ns
        set v32_previous to v32_work.ticks
        set v32_epochs to v32_work.epochs
        set v32_next to v32_work.elapsed_ns + v32_ns
        if v32_ns > 0 then
            if v32_next >= MAX_ELAPSED_NS + MAX_ADVANCE_NS then
                give back {
                    ok: no,
                    pit: v32_original,
                    fires: 0,
                    ticks: v32_work.ticks,
                    nanoseconds: pit_now_ns(v32_work),
                    reason: "too_large"
                }
            end
            if v32_next > MAX_ELAPSED_NS then
                if v32_epochs >= MAX_EPOCHS then
                    set v32_next to MAX_ELAPSED_NS
                else
                    set v32_next to v32_next - MAX_ELAPSED_NS
                    set v32_epochs to clamp_epochs(v32_epochs + 1)
                end
            end
        end
        set v32_work.epochs to v32_epochs
        set v32_work.elapsed_ns to v32_next
        set v32_base_ticks to absolute_ticks(v32_epochs, 0, MAX_ELAPSED_NS, v32_period, MAX_ELAPSED_FS)
        set v32_work.tick_base to v32_base_ticks
        set v32_due to absolute_ticks(v32_epochs, v32_next, MAX_ELAPSED_NS, v32_period, MAX_ELAPSED_FS)
        if v32_due < v32_previous then
            set v32_due to v32_previous
        end
        set v32_fires to v32_due - v32_previous
        if v32_fires < 0 then
            set v32_fires to 0
        end
        set v32_work.ticks to v32_due
        set v32_work.fires to sat_add(v32_work.fires, v32_fires)
        set v32_work.advances to sat_add(v32_work.advances, 1)
        set v32_work to pit_fire_alarms(v32_work)
        give back {
            ok: yes,
            pit: v32_work,
            fires: v32_fires,
            ticks: v32_work.ticks,
            nanoseconds: pit_now_ns(v32_work),
            reason: "ok"
        }
    end

    to pit_tick(v33_pit)
        set v33_original to pit_clone(v33_pit)
        set v33_work to pit_prepare(v33_pit)
        if pit_is_valid(v33_work) is no then
            give back {ok: no, pit: v33_original, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_pit"}
        end
        give back pit_advance_ns(v33_work, v33_work.period_ns)
    end

    to pit_now_us(v35_pit)
        if pit_is_valid(v35_pit) is no then
            give back 0
        end
        give back floor(pit_now_ns(v35_pit) / 1000)
    end

    to pit_now_ms(v36_pit)
        if pit_is_valid(v36_pit) is no then
            give back 0
        end
        give back floor(pit_now_ns(v36_pit) / 1000000)
    end

    to pit_seconds(v37_pit)
        if pit_is_valid(v37_pit) is no then
            give back 0
        end
        give back floor(pit_now_ns(v37_pit) / NS_PER_SECOND)
    end

    to pit_now_s(v75_pit)
        give back pit_seconds(v75_pit)
    end

    to pit_ticks(v38_pit)
        if pit_is_valid(v38_pit) is no then
            give back 0
        end
        give back v38_pit.ticks
    end

    to pit_set_alarm(v40_pit, v40_at)
        set v40_original to pit_clone(v40_pit)
        set v40_work to pit_prepare(v40_pit)
        if pit_is_valid(v40_work) is no then
            give back {ok: no, pit: v40_original, index: -1, reason: "bad_pit"}
        end
        if is_integer_value(v40_at) is no then
            give back {ok: no, pit: v40_original, index: -1, reason: "bad_at"}
        end
        if v40_at > MAX_TIMELINE_NS then
            give back {ok: no, pit: v40_original, index: -1, reason: "too_large"}
        end
        if v40_at < pit_now_ns(v40_work) then
            give back {ok: no, pit: v40_original, index: -1, reason: "in_past"}
        end
        set v40_pending to pending_alarm_list(v40_work.alarms)
        if length(v40_pending) >= MAX_ALARMS then
            give back {ok: no, pit: v40_original, index: -1, reason: "full"}
        end
        set v40_work.alarms to push(v40_pending, {at: v40_at, fired: no})
        set v40_work.writes to sat_add(v40_work.writes, 1)
        give back {
            ok: yes,
            pit: v40_work,
            index: length(v40_work.alarms) - 1,
            reason: "ok"
        }
    end

    to pit_pending_alarms(v41_pit)
        set v41_work to pit_prepare(v41_pit)
        if pit_is_valid(v41_work) is no then
            give back 0
        end
        set v41_count to 0
        for each v41_alarm in v41_work.alarms
            if v41_alarm.fired is not yes then
                set v41_count to v41_count + 1
            end
        end
        give back v41_count
    end

    to pit_read(v42_pit)
        set v42_original to pit_clone(v42_pit)
        set v42_work to pit_prepare(v42_pit)
        if pit_is_valid(v42_work) is no then
            give back {
                ok: no,
                pit: v42_original,
                ticks: 0,
                nanoseconds: 0,
                period_ns: 0,
                reason: "bad_pit"
            }
        end
        set v42_work.reads to sat_add(v42_work.reads, 1)
        give back {
            ok: yes,
            pit: v42_work,
            ticks: v42_work.ticks,
            nanoseconds: pit_now_ns(v42_work),
            period_ns: v42_work.period_ns,
            reason: "ok"
        }
    end

    to pit_reset(v43_pit)
        set v43_original to pit_clone(v43_pit)
        set v43_work to pit_prepare(v43_pit)
        if pit_is_valid(v43_work) is no then
            give back v43_original
        end
        set v43_work.elapsed_ns to 0
        set v43_work.epochs to 0
        set v43_work.tick_base to 0
        set v43_work.ticks to 0
        set v43_work.fires to 0
        set v43_work.alarms to []
        set v43_work.alarm_hits to 0
        set v43_work.last_alarm to -1
        set v43_work.reads to 0
        set v43_work.advances to 0
        set v43_work.writes to sat_add(v43_work.writes, 1)
        give back v43_work
    end

    to pit_stats(v44_pit)
        set v44_work to pit_prepare(v44_pit)
        if pit_is_valid(v44_work) is no then
            give back {ok: no, reason: "bad_pit"}
        end
        give back {
            kind: v44_work.kind,
            base_hz: v44_work.base_hz,
            hz: v44_work.hz,
            divisor: v44_work.divisor,
            period_ns: v44_work.period_ns,
            elapsed_ns: pit_now_ns(v44_work),
            ticks: v44_work.ticks,
            fires: v44_work.fires,
            running: v44_work.running,
            reads: v44_work.reads,
            advances: v44_work.advances,
            alarms: length(v44_work.alarms),
            pending_alarms: pit_pending_alarms(v44_work),
            alarm_hits: v44_work.alarm_hits
        }
    end

    to clock_new()
        set v45_hpet to hpet_start(hpet_new())
        set v45_pit to pit_start(pit_new(DEFAULT_TICK_HZ))
        give back {
            kind: "clock",
            source: "hpet",
            hpet: v45_hpet,
            pit: v45_pit,
            last_now_ns: 0,
            tick_remainder_fs: 0,
            selections: 0,
            advances: 0,
            reads: 0,
            writes: 0,
            alarms: [],
            alarm_hits: 0,
            last_alarm: -1
        }
    end

    to clock_new_with(v46_source)
        set v46_clock to clock_new()
        if is_text(v46_source) is yes then
            if v46_source is "pit" then
                set v46_clock.source to "pit"
                set v46_clock.selections to 1
            else
                if v46_source is not "hpet" then
                    set v46_clock.source to "hpet"
                    set v46_clock.selections to 0
                end
            end
        end
        give back v46_clock
    end

    to hpet_copy(v81_hpet)
        give back hpet_clone(v81_hpet)
    end

    to pit_copy(v82_pit)
        give back pit_clone(v82_pit)
    end

    to hpet_advance_ns_chunked(v90_hpet, v90_ns)
        if hpet_is_valid(v90_hpet) is no then
            give back {ok: no, hpet: v90_hpet, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_hpet"}
        end
        if is_integer_value(v90_ns) is no then
            give back {ok: no, hpet: v90_hpet, fires: 0, ticks: v90_hpet.total_ticks, nanoseconds: hpet_now_ns(v90_hpet), reason: "bad_ns"}
        end
        if v90_ns < 0 then
            give back {ok: no, hpet: v90_hpet, fires: 0, ticks: v90_hpet.total_ticks, nanoseconds: hpet_now_ns(v90_hpet), reason: "bad_ns"}
        end
        if v90_ns > MAX_ELAPSED_NS then
            give back {ok: no, hpet: v90_hpet, fires: 0, ticks: v90_hpet.total_ticks, nanoseconds: hpet_now_ns(v90_hpet), reason: "too_large"}
        end
        if v90_hpet.running is no then
            give back {ok: yes, hpet: v90_hpet, fires: 0, ticks: v90_hpet.total_ticks, nanoseconds: hpet_now_ns(v90_hpet), reason: "stopped"}
        end
        set v90_original to hpet_copy(v90_hpet)
        set v90_current to hpet_copy(v90_hpet)
        set v90_remaining to v90_ns
        set v90_fires to 0
        set v90_ticks to v90_current.total_ticks
        set v90_nanoseconds to hpet_now_ns(v90_current)
        set v90_guard to 0
        set v90_max_guard to floor(MAX_ELAPSED_NS / MAX_ADVANCE_NS) + 2
        while v90_remaining > 0
            set v90_guard to v90_guard + 1
            if v90_guard > v90_max_guard then
                give back {ok: no, hpet: v90_original, fires: 0, ticks: v90_original.total_ticks, nanoseconds: hpet_now_ns(v90_original), reason: "too_large"}
            end
            set v90_chunk to v90_remaining
            if v90_chunk > MAX_ADVANCE_NS then
                set v90_chunk to MAX_ADVANCE_NS
            end
            set v90_result to hpet_advance_ns(v90_current, v90_chunk)
            if v90_result.ok is no then
                give back {ok: no, hpet: v90_original, fires: 0, ticks: v90_original.total_ticks, nanoseconds: hpet_now_ns(v90_original), reason: v90_result.reason}
            end
            set v90_current to v90_result.hpet
            set v90_fires to sat_add(v90_fires, v90_result.fires)
            set v90_ticks to v90_result.ticks
            set v90_nanoseconds to v90_result.nanoseconds
            set v90_remaining to v90_remaining - v90_chunk
        end
        give back {ok: yes, hpet: v90_current, fires: v90_fires, ticks: v90_ticks, nanoseconds: v90_nanoseconds, reason: "ok"}
    end

    to pit_advance_ns_chunked(v91_pit, v91_ns)
        if pit_is_valid(v91_pit) is no then
            give back {ok: no, pit: v91_pit, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_pit"}
        end
        if is_integer_value(v91_ns) is no then
            give back {ok: no, pit: v91_pit, fires: 0, ticks: v91_pit.ticks, nanoseconds: pit_now_ns(v91_pit), reason: "bad_ns"}
        end
        if v91_ns < 0 then
            give back {ok: no, pit: v91_pit, fires: 0, ticks: v91_pit.ticks, nanoseconds: pit_now_ns(v91_pit), reason: "bad_ns"}
        end
        if v91_ns > MAX_ELAPSED_NS then
            give back {ok: no, pit: v91_pit, fires: 0, ticks: v91_pit.ticks, nanoseconds: pit_now_ns(v91_pit), reason: "too_large"}
        end
        if v91_pit.running is no then
            give back {ok: yes, pit: v91_pit, fires: 0, ticks: v91_pit.ticks, nanoseconds: pit_now_ns(v91_pit), reason: "stopped"}
        end
        set v91_original to pit_copy(v91_pit)
        set v91_current to pit_copy(v91_pit)
        set v91_remaining to v91_ns
        set v91_fires to 0
        set v91_ticks to v91_current.ticks
        set v91_nanoseconds to pit_now_ns(v91_current)
        set v91_guard to 0
        set v91_max_guard to floor(MAX_ELAPSED_NS / MAX_ADVANCE_NS) + 2
        while v91_remaining > 0
            set v91_guard to v91_guard + 1
            if v91_guard > v91_max_guard then
                give back {ok: no, pit: v91_original, fires: 0, ticks: v91_original.ticks, nanoseconds: pit_now_ns(v91_original), reason: "too_large"}
            end
            set v91_chunk to v91_remaining
            if v91_chunk > MAX_ADVANCE_NS then
                set v91_chunk to MAX_ADVANCE_NS
            end
            set v91_result to pit_advance_ns(v91_current, v91_chunk)
            if v91_result.ok is no then
                give back {ok: no, pit: v91_original, fires: 0, ticks: v91_original.ticks, nanoseconds: pit_now_ns(v91_original), reason: v91_result.reason}
            end
            set v91_current to v91_result.pit
            set v91_fires to sat_add(v91_fires, v91_result.fires)
            set v91_ticks to v91_result.ticks
            set v91_nanoseconds to v91_result.nanoseconds
            set v91_remaining to v91_remaining - v91_chunk
        end
        give back {ok: yes, pit: v91_current, fires: v91_fires, ticks: v91_ticks, nanoseconds: v91_nanoseconds, reason: "ok"}
    end

    to hpet_advance_ns_unbounded(v92_hpet, v92_ns)
        if hpet_is_valid(v92_hpet) is no then
            give back {ok: no, hpet: v92_hpet, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_hpet"}
        end
        if is_integer_value(v92_ns) is no then
            give back {ok: no, hpet: v92_hpet, fires: 0, ticks: v92_hpet.total_ticks, nanoseconds: hpet_now_ns(v92_hpet), reason: "bad_ns"}
        end
        if v92_ns < 0 then
            give back {ok: no, hpet: v92_hpet, fires: 0, ticks: v92_hpet.total_ticks, nanoseconds: hpet_now_ns(v92_hpet), reason: "bad_ns"}
        end
        if v92_ns > MAX_TIMELINE_NS then
            give back {ok: no, hpet: v92_hpet, fires: 0, ticks: v92_hpet.total_ticks, nanoseconds: hpet_now_ns(v92_hpet), reason: "too_large"}
        end
        if v92_hpet.running is no then
            give back {ok: yes, hpet: v92_hpet, fires: 0, ticks: v92_hpet.total_ticks, nanoseconds: hpet_now_ns(v92_hpet), reason: "stopped"}
        end
        if v92_ns <= MAX_ELAPSED_NS then
            give back hpet_advance_ns_chunked(v92_hpet, v92_ns)
        end
        set v92_original to hpet_copy(v92_hpet)
        set v92_current to hpet_copy(v92_hpet)
        set v92_q to floor(v92_ns / MAX_ELAPSED_NS)
        set v92_r to v92_ns - (v92_q * MAX_ELAPSED_NS)
        set v92_period to clamp_bounded(v92_current.period_fs, DEFAULT_HPET_PERIOD_FS, MAX_PERIOD_FS)
        set v92_unit to floor(MAX_ELAPSED_FS / v92_period)
        set v92_next_epochs to v92_current.epochs + v92_q
        if v92_next_epochs > MAX_EPOCHS then
            set v92_next_epochs to MAX_EPOCHS
            set v92_current.elapsed_fs to MAX_ELAPSED_FS
        end
        set v92_current.epochs to v92_next_epochs
        set v92_current.tick_base to sat_mul_add(v92_current.tick_base, v92_unit, v92_q)
        set v92_current to hpet_sync(v92_current)
        if v92_r > 0 then
            set v92_result to hpet_advance_ns_chunked(v92_current, v92_r)
            if v92_result.ok is no then
                give back {ok: no, hpet: v92_original, fires: 0, ticks: v92_original.total_ticks, nanoseconds: hpet_now_ns(v92_original), reason: v92_result.reason}
            end
            give back v92_result
        end
        set v92_current.advances to sat_add(v92_current.advances, 1)
        set v92_now to hpet_now_ns(v92_current)
        set v92_fired to due_alarm_count(v92_current.alarms, v92_now)
        set v92_current to hpet_fire_alarms(v92_current)
        give back {ok: yes, hpet: v92_current, fires: v92_fired, ticks: v92_current.total_ticks, nanoseconds: hpet_now_ns(v92_current), reason: "ok"}
    end

    to pit_advance_ns_unbounded(v93_pit, v93_ns)
        if pit_is_valid(v93_pit) is no then
            give back {ok: no, pit: v93_pit, fires: 0, ticks: 0, nanoseconds: 0, reason: "bad_pit"}
        end
        if is_integer_value(v93_ns) is no then
            give back {ok: no, pit: v93_pit, fires: 0, ticks: v93_pit.ticks, nanoseconds: pit_now_ns(v93_pit), reason: "bad_ns"}
        end
        if v93_ns < 0 then
            give back {ok: no, pit: v93_pit, fires: 0, ticks: v93_pit.ticks, nanoseconds: pit_now_ns(v93_pit), reason: "bad_ns"}
        end
        if v93_ns > MAX_TIMELINE_NS then
            give back {ok: no, pit: v93_pit, fires: 0, ticks: v93_pit.ticks, nanoseconds: pit_now_ns(v93_pit), reason: "too_large"}
        end
        if v93_pit.running is no then
            give back {ok: yes, pit: v93_pit, fires: 0, ticks: v93_pit.ticks, nanoseconds: pit_now_ns(v93_pit), reason: "stopped"}
        end
        if v93_ns <= MAX_ELAPSED_NS then
            give back pit_advance_ns_chunked(v93_pit, v93_ns)
        end
        set v93_original to pit_copy(v93_pit)
        set v93_current to pit_copy(v93_pit)
        set v93_q to floor(v93_ns / MAX_ELAPSED_NS)
        set v93_r to v93_ns - (v93_q * MAX_ELAPSED_NS)
        set v93_period to safe_positive(v93_current.period_ns, pit_period_ns_for(v93_current.hz))
        set v93_unit to floor(MAX_ELAPSED_NS / v93_period)
        set v93_next_epochs to v93_current.epochs + v93_q
        if v93_next_epochs > MAX_EPOCHS then
            set v93_next_epochs to MAX_EPOCHS
            set v93_current.elapsed_ns to MAX_ELAPSED_NS
        end
        set v93_current.epochs to v93_next_epochs
        set v93_current.tick_base to sat_mul_add(v93_current.tick_base, v93_unit, v93_q)
        set v93_previous to v93_current.ticks
        set v93_due to sat_add(v93_current.tick_base, floor(v93_current.elapsed_ns / v93_period))
        if v93_due < v93_previous then
            set v93_due to v93_previous
        end
        set v93_jump_fires to v93_due - v93_previous
        set v93_current.ticks to v93_due
        set v93_current.fires to sat_add(v93_current.fires, v93_jump_fires)
        if v93_r > 0 then
            set v93_result to pit_advance_ns_chunked(v93_current, v93_r)
            if v93_result.ok is no then
                give back {ok: no, pit: v93_original, fires: 0, ticks: v93_original.ticks, nanoseconds: pit_now_ns(v93_original), reason: v93_result.reason}
            end
            set v93_result.fires to sat_add(v93_result.fires, v93_jump_fires)
            give back v93_result
        end
        set v93_current.advances to sat_add(v93_current.advances, 1)
        set v93_current to pit_fire_alarms(v93_current)
        give back {ok: yes, pit: v93_current, fires: v93_jump_fires, ticks: v93_current.ticks, nanoseconds: pit_now_ns(v93_current), reason: "ok"}
    end

    to clock_live_now_ns(v85_clock)
        set v85_hnow to hpet_now_ns(v85_clock.hpet)
        set v85_pnow to pit_now_ns(v85_clock.pit)
        set v85_raw to 0
        set v85_has to no
        if v85_clock.hpet.running is yes then
            set v85_raw to v85_hnow
            set v85_has to yes
        end
        if v85_clock.pit.running is yes then
            if v85_has is no then
                set v85_raw to v85_pnow
                set v85_has to yes
            else
                if v85_pnow > v85_raw then
                    set v85_raw to v85_pnow
                end
            end
        end
        if v85_clock.source is "hpet" then
            if v85_clock.hpet.running is no then
                if v85_has is no then
                    set v85_raw to v85_hnow
                    set v85_has to yes
                else
                    if v85_hnow > v85_raw then
                        set v85_raw to v85_hnow
                    end
                end
            end
        else
            if v85_clock.pit.running is no then
                if v85_has is no then
                    set v85_raw to v85_pnow
                    set v85_has to yes
                else
                    if v85_pnow > v85_raw then
                        set v85_raw to v85_pnow
                    end
                end
            end
        end
        give back v85_raw
    end

    to clock_effective_source(v83_clock)
        if clock_is_valid_lenient(v83_clock) is no then
            give back "none"
        end
        if v83_clock.source is "pit" then
            if v83_clock.pit.running is yes then
                give back "pit"
            end
            if v83_clock.hpet.running is yes then
                give back "hpet"
            end
            give back "pit"
        end
        if v83_clock.hpet.running is yes then
            give back "hpet"
        end
        if v83_clock.pit.running is yes then
            give back "pit"
        end
        give back "hpet"
    end

    to clock_source_now_ns(v72_clock)
        if clock_is_valid(v72_clock) is no then
            give back 0
        end
        set v72_raw to clock_live_now_ns(v72_clock)
        if v72_raw < v72_clock.last_now_ns then
            give back v72_clock.last_now_ns
        end
        give back v72_raw
    end

    to clock_peak_now_ns(v84_clock)
        give back clock_source_now_ns(v84_clock)
    end

    to clock_ticks(v55_clock)
        if clock_is_valid(v55_clock) is no then
            give back 0
        end
        if v55_clock.source is "pit" then
            if v55_clock.pit.running is yes then
                give back v55_clock.pit.ticks
            end
            if v55_clock.hpet.running is yes then
                give back v55_clock.hpet.total_ticks
            end
            give back v55_clock.pit.ticks
        end
        if v55_clock.hpet.running is yes then
            give back v55_clock.hpet.total_ticks
        end
        if v55_clock.pit.running is yes then
            give back v55_clock.pit.ticks
        end
        give back v55_clock.hpet.total_ticks
    end

    to clock_set_source(v47_clock, v47_source)
        set v47_snapshot to clock_clone(v47_clock)
        if clock_is_valid(v47_clock) is no then
            give back {
                ok: no,
                clock: v47_snapshot,
                source: "none",
                rebased_ns: 0,
                reason: "bad_clock"
            }
        end
        if is_text(v47_source) is no then
            give back {
                ok: no,
                clock: v47_snapshot,
                source: v47_clock.source,
                rebased_ns: 0,
                reason: "bad_source"
            }
        end
        if v47_source is not "hpet" then
            if v47_source is not "pit" then
                give back {
                    ok: no,
                    clock: v47_snapshot,
                    source: v47_clock.source,
                    rebased_ns: 0,
                    reason: "bad_source"
                }
            end
        end
        set v47_work to clock_clone(v47_clock)
        set v47_current to clock_source_now_ns(v47_work)
        set v47_rebased to 0
        if v47_source is "hpet" then
            if v47_work.hpet.running is yes then
                set v47_target to hpet_now_ns(v47_work.hpet)
                if v47_target < v47_current then
                    set v47_rebased to v47_current - v47_target
                    set v47_result to hpet_advance_ns_unbounded(v47_work.hpet, v47_rebased)
                    if v47_result.ok is no then
                        give back {
                            ok: no,
                            clock: v47_snapshot,
                            source: v47_clock.source,
                            rebased_ns: 0,
                            reason: v47_result.reason
                        }
                    end
                    set v47_work.hpet to v47_result.hpet
                end
            end
        else
            if v47_work.pit.running is yes then
                set v47_target to pit_now_ns(v47_work.pit)
                if v47_target < v47_current then
                    set v47_rebased to v47_current - v47_target
                    set v47_result to pit_advance_ns_unbounded(v47_work.pit, v47_rebased)
                    if v47_result.ok is no then
                        give back {
                            ok: no,
                            clock: v47_snapshot,
                            source: v47_clock.source,
                            rebased_ns: 0,
                            reason: v47_result.reason
                        }
                    end
                    set v47_work.pit to v47_result.pit
                end
            end
        end
        set v47_work.source to v47_source
        set v47_work.selections to sat_add(v47_work.selections, 1)
        set v47_work.last_now_ns to v47_current
        give back {
            ok: yes,
            clock: v47_work,
            source: v47_work.source,
            rebased_ns: v47_rebased,
            reason: "ok"
        }
    end

    to clock_best_source(v48_clock)
        if clock_is_valid(v48_clock) is no then
            give back "none"
        end
        if v48_clock.hpet.running is yes then
            give back "hpet"
        end
        if v48_clock.pit.running is yes then
            give back "pit"
        end
        give back "none"
    end

    to clock_fire_alarms(v70_clock)
        set v70_original to clock_clone(v70_clock)
        if clock_is_valid(v70_clock) is no then
            give back v70_original
        end
        set v70_work to clock_clone(v70_clock)
        set v70_now to clock_source_now_ns(v70_work)
        set v70_out to []
        set v70_hits to 0
        set v70_last to v70_work.last_alarm
        for each v70_alarm in v70_work.alarms
            if v70_alarm.fired is not yes then
                if v70_alarm.at <= v70_now then
                    set v70_hits to v70_hits + 1
                    if v70_alarm.at > v70_last then
                        set v70_last to v70_alarm.at
                    end
                else
                    set v70_out to push(v70_out, {at: v70_alarm.at, fired: no})
                end
            end
        end
        set v70_work.alarms to v70_out
        set v70_work.alarm_hits to sat_add(v70_work.alarm_hits, v70_hits)
        if v70_hits > 0 then
            set v70_work.last_alarm to v70_last
        end
        give back v70_work
    end

    to clock_advance_ns(v49_clock, v49_ns)
        set v49_original to clock_clone(v49_clock)
        if clock_is_valid(v49_clock) is no then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: 0,
                nanoseconds: 0,
                source: "none",
                reason: "bad_clock"
            }
        end
        if is_integer_value(v49_ns) is no then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: clock_peak_now_ns(v49_original),
                source: v49_original.source,
                reason: "bad_ns"
            }
        end
        if v49_ns < 0 then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: clock_peak_now_ns(v49_original),
                source: v49_original.source,
                reason: "bad_ns"
            }
        end
        if v49_ns > MAX_ADVANCE_NS then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: clock_peak_now_ns(v49_original),
                source: v49_original.source,
                reason: "too_large"
            }
        end
        set v49_before to clock_peak_now_ns(v49_original)
        if v49_original.hpet.running is no then
            if v49_original.pit.running is no then
                give back {
                    ok: no,
                    clock: v49_original,
                    fires: 0,
                    ticks: clock_ticks(v49_original),
                    nanoseconds: v49_before,
                    source: v49_original.source,
                    reason: "stopped"
                }
            end
        end
        if v49_ns > 0 then
            set v49_room to MAX_TIMELINE_NS - v49_before
            if v49_before >= MAX_TIMELINE_NS then
                set v49_room to 0
            end
            if v49_ns > v49_room then
                give back {
                    ok: no,
                    clock: v49_original,
                    fires: 0,
                    ticks: clock_ticks(v49_original),
                    nanoseconds: v49_before,
                    source: v49_original.source,
                    reason: "too_large"
                }
            end
        end
        set v49_target to v49_before + v49_ns
        if v49_target > MAX_TIMELINE_NS then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: v49_before,
                source: v49_original.source,
                reason: "too_large"
            }
        end
        set v49_work to clock_clone(v49_original)
        set v49_work_hpet to hpet_copy(v49_work.hpet)
        set v49_work_pit to pit_copy(v49_work.pit)
        set v49_hpet_result to hpet_advance_ns(v49_work_hpet, v49_ns)
        if v49_hpet_result.ok is no then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: v49_before,
                source: v49_original.source,
                reason: v49_hpet_result.reason
            }
        end
        set v49_pit_result to pit_advance_ns(v49_work_pit, v49_ns)
        if v49_pit_result.ok is no then
            give back {
                ok: no,
                clock: v49_original,
                fires: 0,
                ticks: clock_ticks(v49_original),
                nanoseconds: v49_before,
                source: v49_original.source,
                reason: v49_pit_result.reason
            }
        end
        set v49_next_hpet to v49_hpet_result.hpet
        set v49_next_pit to v49_pit_result.pit
        set v49_effective to "none"
        if v49_work.source is "pit" then
            if v49_next_pit.running is yes then
                set v49_effective to "pit"
            end
        else
            if v49_next_hpet.running is yes then
                set v49_effective to "hpet"
            end
        end
        if v49_effective is "none" then
            if v49_next_hpet.running is yes then
                set v49_effective to "hpet"
            else
                if v49_next_pit.running is yes then
                    set v49_effective to "pit"
                end
            end
        end
        set v49_rebase_pit to no
        if v49_next_pit.running is yes then
            if v49_effective is "pit" then
                set v49_rebase_pit to yes
            end
            if v49_target > MAX_ELAPSED_NS then
                set v49_rebase_pit to yes
            end
        end
        set v49_rebase_hpet to no
        if v49_next_hpet.running is yes then
            if v49_effective is "hpet" then
                set v49_rebase_hpet to yes
            end
            if v49_target > MAX_ELAPSED_NS then
                set v49_rebase_hpet to yes
            end
        end
        if v49_rebase_pit is yes then
            set v49_gap to v49_target - pit_now_ns(v49_next_pit)
            if v49_gap > 0 then
                set v49_rebase to pit_advance_ns_unbounded(v49_next_pit, v49_gap)
                if v49_rebase.ok is no then
                    give back {
                        ok: no,
                        clock: v49_original,
                        fires: 0,
                        ticks: clock_ticks(v49_original),
                        nanoseconds: v49_before,
                        source: v49_original.source,
                        reason: v49_rebase.reason
                    }
                end
                set v49_next_pit to v49_rebase.pit
            end
        end
        if v49_rebase_hpet is yes then
            set v49_gap to v49_target - hpet_now_ns(v49_next_hpet)
            if v49_gap > 0 then
                set v49_rebase to hpet_advance_ns_unbounded(v49_next_hpet, v49_gap)
                if v49_rebase.ok is no then
                    give back {
                        ok: no,
                        clock: v49_original,
                        fires: 0,
                        ticks: clock_ticks(v49_original),
                        nanoseconds: v49_before,
                        source: v49_original.source,
                        reason: v49_rebase.reason
                    }
                end
                set v49_next_hpet to v49_rebase.hpet
            end
        end
        set v49_work.hpet to v49_next_hpet
        set v49_work.pit to v49_next_pit
        set v49_work.last_now_ns to v49_target
        set v49_work.advances to sat_add(v49_work.advances, 1)
        set v49_ticks to clock_ticks(v49_work)
        set v49_fire_now to clock_source_now_ns(v49_work)
        set v49_fired to due_alarm_count(v49_work.alarms, v49_fire_now)
        set v49_work to clock_fire_alarms(v49_work)
        give back {
            ok: yes,
            clock: v49_work,
            fires: v49_fired,
            ticks: v49_ticks,
            nanoseconds: clock_source_now_ns(v49_work),
            source: v49_work.source,
            reason: "ok"
        }
    end

    to clock_tick(v50_clock)
        set v50_original to clock_clone(v50_clock)
        set v50_work to clock_clone(v50_clock)
        if is_record(v50_clock) is yes then
            set v50_work.hpet to hpet_prepare(v50_work.hpet)
            set v50_work.pit to pit_prepare(v50_work.pit)
        end
        if clock_is_valid(v50_work) is no then
            give back {
                ok: no,
                clock: v50_original,
                fires: 0,
                ticks: 0,
                nanoseconds: 0,
                source: "none",
                reason: "bad_clock"
            }
        end
        set v50_effective to clock_effective_source(v50_work)
        if v50_effective is "hpet" then
            set v50_hpet_period to v50_work.hpet.period_fs
            set v50_remainder to v50_work.tick_remainder_fs
            if v50_remainder >= FS_PER_NS then
                set v50_remainder to 0
            end
            if v50_remainder < 0 then
                set v50_remainder to 0
            end
            set v50_total to v50_remainder + v50_hpet_period
            set v50_period to split_divmod(split_from_count(v50_total), FS_PER_NS, MAX_ELAPSED_NS).q
            set v50_new_remainder to v50_total - (v50_period * FS_PER_NS)
            set v50_result to clock_advance_ns(v50_work, v50_period)
            if v50_result.ok is yes then
                set v50_outclock to clock_clone(v50_result.clock)
                set v50_outclock.tick_remainder_fs to v50_new_remainder
                set v50_result.clock to v50_outclock
            end
            give back v50_result
        end
        set v50_period to v50_work.pit.period_ns
        give back clock_advance_ns(v50_work, v50_period)
    end

    to clock_now_ns(v51_clock)
        give back clock_source_now_ns(v51_clock)
    end

    to clock_now_us(v52_clock)
        give back floor(clock_source_now_ns(v52_clock) / 1000)
    end

    to clock_now_ms(v53_clock)
        give back floor(clock_source_now_ns(v53_clock) / 1000000)
    end

    to clock_now_s(v73_clock)
        give back floor(clock_source_now_ns(v73_clock) / NS_PER_SECOND)
    end

    to clock_seconds(v54_clock)
        give back floor(clock_source_now_ns(v54_clock) / NS_PER_SECOND)
    end

    to clock_set_alarm(v56_clock, v56_at)
        set v56_original to clock_clone(v56_clock)
        if clock_is_valid(v56_clock) is no then
            give back {ok: no, clock: v56_original, index: -1, reason: "bad_clock"}
        end
        if is_integer_value(v56_at) is no then
            give back {ok: no, clock: v56_original, index: -1, reason: "bad_at"}
        end
        if v56_at > MAX_TIMELINE_NS then
            give back {ok: no, clock: v56_original, index: -1, reason: "too_large"}
        end
        if v56_at < clock_peak_now_ns(v56_clock) then
            give back {ok: no, clock: v56_original, index: -1, reason: "in_past"}
        end
        set v56_work to clock_clone(v56_clock)
        set v56_pending to pending_alarm_list(v56_work.alarms)
        if length(v56_pending) >= MAX_ALARMS then
            give back {ok: no, clock: v56_original, index: -1, reason: "full"}
        end
        set v56_work.alarms to push(v56_pending, {at: v56_at, fired: no})
        set v56_work.writes to sat_add(v56_work.writes, 1)
        give back {
            ok: yes,
            clock: v56_work,
            index: length(v56_work.alarms) - 1,
            reason: "ok"
        }
    end

    to clock_pending_alarms(v57_clock)
        if clock_is_valid(v57_clock) is no then
            give back 0
        end
        set v57_count to 0
        for each v57_alarm in v57_clock.alarms
            if v57_alarm.fired is not yes then
                set v57_count to v57_count + 1
            end
        end
        give back v57_count
    end

    to clock_read(v58_clock)
        set v58_original to clock_clone(v58_clock)
        if clock_is_valid(v58_clock) is no then
            give back {
                ok: no,
                clock: v58_original,
                source: "none",
                ticks: 0,
                nanoseconds: 0,
                reads: 0,
                reason: "bad_clock"
            }
        end
        set v58_work to clock_clone(v58_clock)
        set v58_work.reads to sat_add(v58_work.reads, 1)
        give back {
            ok: yes,
            clock: v58_work,
            source: v58_work.source,
            ticks: clock_ticks(v58_work),
            nanoseconds: clock_source_now_ns(v58_work),
            reads: v58_work.reads,
            reason: "ok"
        }
    end

    to clock_stats(v59_clock)
        if clock_is_valid(v59_clock) is no then
            give back {ok: no, reason: "bad_clock"}
        end
        set v59_now to clock_source_now_ns(v59_clock)
        give back {
            kind: v59_clock.kind,
            source: v59_clock.source,
            best_source: clock_best_source(v59_clock),
            selections: v59_clock.selections,
            advances: v59_clock.advances,
            reads: v59_clock.reads,
            ticks: clock_ticks(v59_clock),
            nanoseconds: v59_now,
            microseconds: floor(v59_now / 1000),
            milliseconds: floor(v59_now / 1000000),
            alarms: length(v59_clock.alarms),
            pending_alarms: clock_pending_alarms(v59_clock),
            alarm_hits: v59_clock.alarm_hits,
            hpet: hpet_stats(v59_clock.hpet),
            pit: pit_stats(v59_clock.pit)
        }
    end

    to tick_source_new(v60_hz)
        set v60_rate to clamp_positive(v60_hz, DEFAULT_TICK_HZ)
        give back {
            kind: "tick_source",
            hz: v60_rate,
            period_ns: pit_period_ns_for(v60_rate),
            elapsed_ns: 0,
            epochs: 0,
            tick_base: 0,
            ticks: 0,
            fires: 0,
            running: no,
            reads: 0,
            advances: 0
        }
    end

    to new_tick_source(v61_hz)
        give back tick_source_new(v61_hz)
    end

    to tick_source_period_ns(v62_source)
        set v62_work to tick_source_prepare(v62_source)
        if tick_source_is_valid(v62_work) is no then
            give back 0
        end
        give back v62_work.period_ns
    end

    to tick_source_start(v68_source)
        set v68_original to tick_source_clone(v68_source)
        set v68_work to tick_source_prepare(v68_source)
        if tick_source_is_valid(v68_work) is no then
            give back v68_original
        end
        set v68_work.running to yes
        give back v68_work
    end

    to tick_source_stop(v69_source)
        set v69_original to tick_source_clone(v69_source)
        set v69_work to tick_source_prepare(v69_source)
        if tick_source_is_valid(v69_work) is no then
            give back v69_original
        end
        set v69_work.running to no
        give back v69_work
    end

    to tick_source_advance(v63_source, v63_ns)
        set v63_original to tick_source_clone(v63_source)
        set v63_work to tick_source_prepare(v63_source)
        if tick_source_is_valid(v63_work) is no then
            give back {
                ok: no,
                source: v63_original,
                due: 0,
                ticks: 0,
                nanoseconds: 0,
                reason: "bad_source"
            }
        end
        if is_integer_value(v63_ns) is no then
            give back {
                ok: no,
                source: v63_original,
                due: 0,
                ticks: v63_work.ticks,
                nanoseconds: tick_source_now_ns(v63_work),
                reason: "bad_ns"
            }
        end
        if v63_ns < 0 then
            give back {
                ok: no,
                source: v63_original,
                due: 0,
                ticks: v63_work.ticks,
                nanoseconds: tick_source_now_ns(v63_work),
                reason: "bad_ns"
            }
        end
        if v63_ns > MAX_ADVANCE_NS then
            give back {
                ok: no,
                source: v63_original,
                due: 0,
                ticks: v63_work.ticks,
                nanoseconds: tick_source_now_ns(v63_work),
                reason: "too_large"
            }
        end
        if v63_work.running is no then
            give back {
                ok: yes,
                source: v63_work,
                due: 0,
                ticks: v63_work.ticks,
                nanoseconds: tick_source_now_ns(v63_work),
                reason: "stopped"
            }
        end
        set v63_period to v63_work.period_ns
        set v63_previous to v63_work.ticks
        set v63_epochs to v63_work.epochs
        set v63_next to v63_work.elapsed_ns + v63_ns
        if v63_ns > 0 then
            if v63_next >= MAX_ELAPSED_NS + MAX_ADVANCE_NS then
                give back {
                    ok: no,
                    source: v63_original,
                    due: 0,
                    ticks: v63_work.ticks,
                    nanoseconds: tick_source_now_ns(v63_work),
                    reason: "too_large"
                }
            end
            if v63_next > MAX_ELAPSED_NS then
                if v63_epochs >= MAX_EPOCHS then
                    set v63_next to MAX_ELAPSED_NS
                else
                    set v63_next to v63_next - MAX_ELAPSED_NS
                    set v63_epochs to clamp_epochs(v63_epochs + 1)
                end
            end
        end
        set v63_work.epochs to v63_epochs
        set v63_work.elapsed_ns to v63_next
        set v63_base_ticks to absolute_ticks(v63_epochs, 0, MAX_ELAPSED_NS, v63_period, MAX_ELAPSED_FS)
        set v63_work.tick_base to v63_base_ticks
        set v63_due_now to absolute_ticks(v63_epochs, v63_next, MAX_ELAPSED_NS, v63_period, MAX_ELAPSED_FS)
        if v63_due_now < v63_previous then
            set v63_due_now to v63_previous
        end
        set v63_due to v63_due_now - v63_previous
        if v63_due < 0 then
            set v63_due to 0
        end
        set v63_work.ticks to v63_due_now
        set v63_work.fires to sat_add(v63_work.fires, v63_due)
        set v63_work.advances to sat_add(v63_work.advances, 1)
        give back {
            ok: yes,
            source: v63_work,
            due: v63_due,
            ticks: v63_work.ticks,
            nanoseconds: tick_source_now_ns(v63_work),
            reason: "ok"
        }
    end

    to tick_source_tick(v64_source)
        set v64_original to tick_source_clone(v64_source)
        set v64_work to tick_source_prepare(v64_source)
        if tick_source_is_valid(v64_work) is no then
            give back {
                ok: no,
                source: v64_original,
                due: 0,
                ticks: 0,
                nanoseconds: 0,
                reason: "bad_source"
            }
        end
        give back tick_source_advance(v64_work, v64_work.period_ns)
    end

    to tick_source_now_us(v76_source)
        give back floor(tick_source_now_ns(v76_source) / 1000)
    end

    to tick_source_now_ms(v77_source)
        give back floor(tick_source_now_ns(v77_source) / 1000000)
    end

    to tick_source_now_s(v78_source)
        give back floor(tick_source_now_ns(v78_source) / NS_PER_SECOND)
    end

    to tick_source_ticks(v66_source)
        set v66_work to tick_source_prepare(v66_source)
        if tick_source_is_valid(v66_work) is no then
            give back 0
        end
        give back v66_work.ticks
    end

    to tick_source_read(v67_source)
        set v67_original to tick_source_clone(v67_source)
        set v67_work to tick_source_prepare(v67_source)
        if tick_source_is_valid(v67_work) is no then
            give back {
                ok: no,
                source: v67_original,
                ticks: 0,
                nanoseconds: 0,
                reads: 0,
                reason: "bad_source"
            }
        end
        set v67_work.reads to sat_add(v67_work.reads, 1)
        give back {
            ok: yes,
            source: v67_work,
            ticks: v67_work.ticks,
            nanoseconds: tick_source_now_ns(v67_work),
            reads: v67_work.reads,
            reason: "ok"
        }
    end

    to tick_source_stats(v71_source)
        set v71_work to tick_source_prepare(v71_source)
        if tick_source_is_valid(v71_work) is no then
            give back {ok: no, reason: "bad_source"}
        end
        give back {
            kind: v71_work.kind,
            hz: v71_work.hz,
            period_ns: v71_work.period_ns,
            elapsed_ns: tick_source_now_ns(v71_work),
            ticks: v71_work.ticks,
            fires: v71_work.fires,
            running: v71_work.running,
            reads: v71_work.reads,
            advances: v71_work.advances
        }
    end

    to tick_source_reset(v79_source)
        set v79_original to tick_source_clone(v79_source)
        set v79_work to tick_source_prepare(v79_source)
        if tick_source_is_valid(v79_work) is no then
            give back v79_original
        end
        set v79_work.elapsed_ns to 0
        set v79_work.epochs to 0
        set v79_work.tick_base to 0
        set v79_work.ticks to 0
        set v79_work.fires to 0
        set v79_work.reads to 0
        set v79_work.advances to 0
        give back v79_work
    end

    to clock_reset(v80_clock)
        if clock_is_valid(v80_clock) is no then
            give back v80_clock
        end
        set v80_clock.hpet to hpet_reset(v80_clock.hpet)
        set v80_clock.pit to pit_reset(v80_clock.pit)
        set v80_clock.last_now_ns to 0
        set v80_clock.tick_remainder_fs to 0
        set v80_clock.selections to 0
        set v80_clock.advances to 0
        set v80_clock.reads to 0
        set v80_clock.writes to 0
        set v80_clock.alarms to []
        set v80_clock.alarm_hits to 0
        set v80_clock.last_alarm to -1
        give back v80_clock
    end

    export all
end
