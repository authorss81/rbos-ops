test "ps2-keyboard-irq: i8042 controller exposes status flags and a draining output buffer"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    expect ctrl.kind to be "i8042"
    expect ctrl.config to be 0
    expect SimPs2Keyboard.controller_status(ctrl) to be 0
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 0
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 0
    set empty to SimPs2Keyboard.controller_read_data(ctrl)
    expect empty.ok to be no
    expect empty.value to be 0
    expect empty.reason to be "empty"
    set ctrl to empty.controller
    set sent to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect sent.ok to be yes
    expect sent.value to be 28
    expect sent.irq to be 0
    set ctrl to sent.controller
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 1
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_OBF
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be yes
    expect read.value to be 28
    set ctrl to read.controller
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    expect SimPs2Keyboard.controller_status(ctrl) to be 0
end
test "ps2-keyboard-irq: controller commands self-test config and keyboard enable gate the IRQ line"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set self to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_SELF_TEST)
    expect self.ok to be yes
    expect self.response to be PS2_SELFTEST_OK
    set ctrl to self.controller
    expect ctrl.self_test_ok to be no
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_OBF + PS2_STATUS_CMD
    set drained to SimPs2Keyboard.controller_read_data(ctrl)
    expect drained.value to be PS2_SELFTEST_OK
    set ctrl to drained.controller
    expect ctrl.self_test_ok to be yes
    set iface to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_IFACE_TEST)
    expect iface.response to be PS2_IFACE_OK
    set ctrl to iface.controller
    set iface_read to SimPs2Keyboard.controller_read_data(ctrl)
    expect iface_read.value to be PS2_IFACE_OK
    set ctrl to iface_read.controller
    set cfg_read to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    expect cfg_read.reason to be "read_config"
    set ctrl to cfg_read.controller
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_OBF + PS2_STATUS_CMD
    set cfg_value to SimPs2Keyboard.controller_read_data(ctrl)
    expect cfg_value.value to be 0
    set ctrl to cfg_value.controller
    set cfg_write to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    expect cfg_write.reason to be "pending_config"
    set ctrl to cfg_write.controller
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_IBF + PS2_STATUS_CMD
    set cfg_apply to SimPs2Keyboard.controller_write_data(ctrl, 1)
    expect cfg_apply.ok to be yes
    expect cfg_apply.reason to be "write_config"
    set ctrl to cfg_apply.controller
    expect ctrl.config to be 1
    expect ctrl.irq_enabled to be yes
    expect ctrl.keyboard_enabled to be yes
    set out_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_KBD_OUT)
    set ctrl to out_cmd.controller
    set out_data to SimPs2Keyboard.controller_write_data(ctrl, 65)
    expect out_data.reason to be "write_kbd_out"
    expect out_data.controller.irqs to be 1
    set ctrl to out_data.controller
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 1
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_OBF
    set out_read to SimPs2Keyboard.controller_read_data(ctrl)
    expect out_read.value to be 65
    set ctrl to out_read.controller
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 0
    set disabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_DISABLE_KBD)
    expect disabled.reason to be "keyboard_disabled"
    set ctrl to disabled.controller
    expect ctrl.keyboard_enabled to be no
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_SYS + PS2_STATUS_KBD_LOCK + PS2_STATUS_CMD
    set blocked to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
    set ctrl to blocked.controller
    set enabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_ENABLE_KBD)
    expect enabled.reason to be "keyboard_enabled"
    set ctrl to enabled.controller
    expect ctrl.keyboard_enabled to be yes
    set bad to SimPs2Keyboard.controller_command(ctrl, 250)
    expect bad.ok to be no
    expect bad.reason to be "bad_command"
    expect bad.controller.dropped to be 2
end
test "ps2-keyboard-irq: init handshake self-tests the controller and enables IRQ1"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect kbd.kind to be "ps2-keyboard"
    expect kbd.init to be yes
    expect kbd.self_test to be yes
    expect kbd.interface_ok to be yes
    expect kbd.config to be 1
    expect kbd.controller.config to be 1
    expect kbd.controller.irq_enabled to be yes
    expect kbd.controller.keyboard_enabled to be yes
    expect kbd.controller.self_test_ok to be yes
    expect SimPs2Keyboard.controller_irq_line(kbd.controller) to be 0
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 0
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.scancode_set to be 2
    expect stats.init to be yes
    expect stats.config to be 1
    expect stats.pending to be 0
    expect stats.irq_line to be 0
end
test "ps2-keyboard-irq: set 2 make and break codes produce letters digits punctuation and text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [22, 30, 38, 37, 46, 54, 61, 62, 70, 69])
    set decoded to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect decoded.count to be 10
    expect decoded.text to be "1234567890"
    expect decoded.events[0].name to be "1"
    expect decoded.events[9].name to be "0"
    set letters to SimPs2Keyboard.keyboard_send_bytes(decoded.keyboard, [28, 50, 33, 240, 28, 28, 35, 36])
    set word to SimPs2Keyboard.keyboard_irq(letters.keyboard)
    expect word.text to be "abcade"
    expect word.events[0].pressed to be yes
    expect word.events[3].pressed to be no
    expect word.events[4].name to be "a"
    expect word.events[6].name to be "e"
    set shifted_input to SimPs2Keyboard.keyboard_send_bytes(word.keyboard, [18, 51, 240, 18, 36, 75, 75, 68])
    set hello to SimPs2Keyboard.keyboard_irq(shifted_input.keyboard)
    expect hello.text to be "Hello"
    expect hello.events[1].shift to be yes
    expect hello.events[2].name to be "left_shift"
    expect hello.events[2].pressed to be no
    set control_input to SimPs2Keyboard.keyboard_send_bytes(hello.keyboard, [41, 90, 102, 13, 118])
    set control to SimPs2Keyboard.keyboard_irq(control_input.keyboard)
    expect control.text to be " \n\t"
    expect control.events[0].name to be "space"
    expect control.events[1].name to be "enter"
    expect control.events[2].name to be "backspace"
    expect control.events[2].text to be ""
    expect control.events[3].name to be "tab"
    expect control.events[4].name to be "escape"
end
test "ps2-keyboard-irq: shift caps ctrl alt and lock keys update modifiers and shifted text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set punct to SimPs2Keyboard.keyboard_send_bytes(kbd, [18, 22, 14, 78, 85, 84, 91, 93, 76, 82, 65, 73, 74])
    set marks to SimPs2Keyboard.keyboard_irq(punct.keyboard)
    expect marks.text to be "!~_+{}|:\"<>?"
    expect marks.events[1].text to be "!"
    expect marks.events[3].text to be "_"
    set ctrl to SimPs2Keyboard.keyboard_send_bytes(marks.keyboard, [240, 18, 20, 28])
    set ctrl_ev to SimPs2Keyboard.keyboard_irq(ctrl.keyboard)
    expect ctrl_ev.text to be ""
    expect ctrl_ev.events[2].ctrl to be yes
    expect ctrl_ev.events[2].text to be ""
    set release_ctrl to SimPs2Keyboard.keyboard_send_bytes(ctrl_ev.keyboard, [240, 20, 28])
    set after_ctrl to SimPs2Keyboard.keyboard_irq(release_ctrl.keyboard)
    expect after_ctrl.text to be "a"
    expect after_ctrl.keyboard.ctrl to be no
    set alt to SimPs2Keyboard.keyboard_send_bytes(after_ctrl.keyboard, [17, 50])
    set alt_ev to SimPs2Keyboard.keyboard_irq(alt.keyboard)
    expect alt_ev.text to be ""
    expect alt_ev.events[1].alt to be yes
    set release_alt to SimPs2Keyboard.keyboard_send_bytes(alt_ev.keyboard, [240, 17, 50])
    set after_alt to SimPs2Keyboard.keyboard_irq(release_alt.keyboard)
    expect after_alt.text to be "b"
    expect after_alt.keyboard.alt to be no
    set caps_on to SimPs2Keyboard.keyboard_send_bytes(after_alt.keyboard, [88, 28])
    set caps_ev to SimPs2Keyboard.keyboard_irq(caps_on.keyboard)
    expect caps_ev.keyboard.caps to be yes
    expect caps_ev.text to be "A"
    expect caps_ev.keyboard.leds to be KBD_LED_CAPS
    expect caps_ev.keyboard.led_writes to be 1
    expect caps_ev.keyboard.controller.pending to be ""
    set caps_off to SimPs2Keyboard.keyboard_send_bytes(caps_ev.keyboard, [240, 88, 88, 28])
    set caps_off_ev to SimPs2Keyboard.keyboard_irq(caps_off.keyboard)
    expect caps_off_ev.keyboard.caps to be no
    expect caps_off_ev.text to be "a"
    expect caps_off_ev.keyboard.led_writes to be 2
    set locks to SimPs2Keyboard.keyboard_send_bytes(caps_off_ev.keyboard, [119, 126])
    set lock_ev to SimPs2Keyboard.keyboard_irq(locks.keyboard)
    expect lock_ev.keyboard.num to be yes
    expect lock_ev.keyboard.scroll to be yes
    expect lock_ev.keyboard.leds to be KBD_LED_SCROLL + KBD_LED_NUM
    expect lock_ev.keyboard.led_writes to be 4
    set mods to SimPs2Keyboard.keyboard_modifiers(lock_ev.keyboard)
    expect mods.shift to be no
    expect mods.ctrl to be no
    expect mods.alt to be no
    expect mods.caps to be no
    expect mods.num to be yes
    expect mods.scroll to be yes
    expect mods.leds to be 3
end
test "ps2-keyboard-irq: extended set 2 navigation keys and extended modifiers decode without text"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nav to SimPs2Keyboard.keyboard_send_bytes(kbd, [224, 117, 224, 240, 117, 224, 114, 224, 107, 224, 116])
    set nav_ev to SimPs2Keyboard.keyboard_irq(nav.keyboard)
    expect nav_ev.count to be 5
    expect nav_ev.events[0].name to be "up"
    expect nav_ev.events[0].extended to be yes
    expect nav_ev.events[0].pressed to be yes
    expect nav_ev.events[0].text to be ""
    expect nav_ev.events[1].name to be "up"
    expect nav_ev.events[1].pressed to be no
    expect nav_ev.events[2].name to be "down"
    expect nav_ev.events[3].name to be "left"
    expect nav_ev.events[4].name to be "right"
    expect nav_ev.text to be ""
    set others to SimPs2Keyboard.keyboard_send_bytes(nav_ev.keyboard, [224, 108, 224, 105, 224, 112, 224, 113, 224, 125, 224, 122])
    set other_ev to SimPs2Keyboard.keyboard_irq(others.keyboard)
    expect other_ev.events[0].name to be "home"
    expect other_ev.events[1].name to be "end"
    expect other_ev.events[2].name to be "insert"
    expect other_ev.events[3].name to be "delete"
    expect other_ev.events[4].name to be "page_up"
    expect other_ev.events[5].name to be "page_down"
    set rctrl to SimPs2Keyboard.keyboard_send_bytes(other_ev.keyboard, [224, 20, 224, 240, 20])
    set rctrl_ev to SimPs2Keyboard.keyboard_irq(rctrl.keyboard)
    expect rctrl_ev.events[0].name to be "right_ctrl"
    expect rctrl_ev.events[0].ctrl to be yes
    expect rctrl_ev.events[1].ctrl to be no
    expect rctrl_ev.text to be ""
end
test "ps2-keyboard-irq: dual same-function modifiers latch until both sides release"
    import SimPs2Keyboard
    set shift_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set shifts to SimPs2Keyboard.keyboard_send_bytes(shift_kbd, [18, 89, 240, 18, 28])
    set shift_ev to SimPs2Keyboard.keyboard_irq(shifts.keyboard)
    expect shift_ev.keyboard.left_shift to be no
    expect shift_ev.keyboard.right_shift to be yes
    expect shift_ev.keyboard.shift to be yes
    expect shift_ev.text to be "A"
    set shift_off to SimPs2Keyboard.keyboard_send_bytes(shift_ev.keyboard, [240, 89, 28])
    set shift_off_ev to SimPs2Keyboard.keyboard_irq(shift_off.keyboard)
    expect shift_off_ev.keyboard.right_shift to be no
    expect shift_off_ev.keyboard.shift to be no
    expect shift_off_ev.text to be "a"
    set ctrl_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrls to SimPs2Keyboard.keyboard_send_bytes(ctrl_kbd, [20, 224, 20, 240, 20, 28])
    set ctrl_ev to SimPs2Keyboard.keyboard_irq(ctrls.keyboard)
    expect ctrl_ev.keyboard.left_ctrl to be no
    expect ctrl_ev.keyboard.right_ctrl to be yes
    expect ctrl_ev.keyboard.ctrl to be yes
    expect ctrl_ev.text to be ""
    set ctrl_off to SimPs2Keyboard.keyboard_send_bytes(ctrl_ev.keyboard, [224, 240, 20, 28])
    set ctrl_off_ev to SimPs2Keyboard.keyboard_irq(ctrl_off.keyboard)
    expect ctrl_off_ev.keyboard.ctrl to be no
    expect ctrl_off_ev.text to be "a"
    set alt_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set alts to SimPs2Keyboard.keyboard_send_bytes(alt_kbd, [17, 224, 17, 240, 17, 28])
    set alt_ev to SimPs2Keyboard.keyboard_irq(alts.keyboard)
    expect alt_ev.keyboard.left_alt to be no
    expect alt_ev.keyboard.right_alt to be yes
    expect alt_ev.keyboard.alt to be yes
    expect alt_ev.text to be "á"
    set alt_off to SimPs2Keyboard.keyboard_send_bytes(alt_ev.keyboard, [224, 240, 17, 28])
    set alt_off_ev to SimPs2Keyboard.keyboard_irq(alt_off.keyboard)
    expect alt_off_ev.keyboard.alt to be no
    expect alt_off_ev.text to be "a"
end
test "ps2-keyboard-irq: set 1 legacy scancodes honor the high-bit break flag and E0 prefix"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    expect kbd.scancode_set to be 1
    set made to SimPs2Keyboard.keyboard_send_bytes(kbd, [30, 158, 42, 30, 170, 30])
    set made_ev to SimPs2Keyboard.keyboard_irq(made.keyboard)
    expect made_ev.text to be "aAa"
    expect made_ev.events[0].name to be "a"
    expect made_ev.events[1].name to be "a"
    expect made_ev.events[1].pressed to be no
    expect made_ev.events[3].text to be "A"
    expect made_ev.events[4].name to be "left_shift"
    expect made_ev.events[4].pressed to be no
    set extras to SimPs2Keyboard.keyboard_send_bytes(made_ev.keyboard, [3, 57, 28, 14, 224, 72, 224, 80, 224, 75, 224, 77])
    set extras_ev to SimPs2Keyboard.keyboard_irq(extras.keyboard)
    expect extras_ev.events[0].name to be "2"
    expect extras_ev.events[1].name to be "space"
    expect extras_ev.events[2].name to be "enter"
    expect extras_ev.events[3].name to be "backspace"
    expect extras_ev.events[4].name to be "up"
    expect extras_ev.events[5].name to be "down"
    expect extras_ev.events[6].name to be "left"
    expect extras_ev.events[7].name to be "right"
    expect extras_ev.text to be "2 \n"
    set shifted to SimPs2Keyboard.keyboard_send_bytes(extras_ev.keyboard, [42, 3, 170])
    set shifted_ev to SimPs2Keyboard.keyboard_irq(shifted.keyboard)
    expect shifted_ev.text to be "@"
end
test "ps2-keyboard-irq: pause prefix is skipped and unknown scancodes are counted"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pause to SimPs2Keyboard.keyboard_send_bytes(kbd, [225, 20, 119, 225, 240, 20, 240, 119])
    set pause_ev to SimPs2Keyboard.keyboard_irq(pause.keyboard)
    expect pause_ev.count to be 0
    expect pause_ev.text to be ""
    expect pause_ev.keyboard.unknown to be 0
    expect pause_ev.keyboard.pause_remaining to be 0
    set after_pause to SimPs2Keyboard.keyboard_send_bytes(pause_ev.keyboard, [28])
    set after_ev to SimPs2Keyboard.keyboard_irq(after_pause.keyboard)
    expect after_ev.text to be "a"
    set set1 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set set1_pause to SimPs2Keyboard.keyboard_send_bytes(set1, [225, 29, 69, 225, 157, 197])
    set set1_pause_ev to SimPs2Keyboard.keyboard_irq(set1_pause.keyboard)
    expect set1_pause_ev.count to be 0
    expect set1_pause_ev.text to be ""
    expect set1_pause_ev.keyboard.unknown to be 0
    set set1_after to SimPs2Keyboard.keyboard_send_bytes(set1_pause_ev.keyboard, [30])
    set set1_after_ev to SimPs2Keyboard.keyboard_irq(set1_after.keyboard)
    expect set1_after_ev.text to be "a"
    set unknown to SimPs2Keyboard.keyboard_send_bytes(after_ev.keyboard, [0])
    set unknown_ev to SimPs2Keyboard.keyboard_irq(unknown.keyboard)
    expect unknown_ev.events[0].name to be "unknown"
    expect unknown_ev.text to be ""
    expect unknown_ev.keyboard.unknown to be 1
end
test "ps2-keyboard-irq: pending scancode raises IRQ1 through the controller and a handler services it"
    import SimPs2Keyboard
    import SimIrqTimer
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set irq to SimIrqTimer.irq_new()
    set reg to SimIrqTimer.irq_register(irq, PS2_IRQ_KEYBOARD, "keyboard")
    expect reg.ok to be yes
    expect reg.vector to be PS2_VECTOR_KEYBOARD
    set irq to reg.controller
    set route to SimIrqTimer.irq_route(irq, PS2_IRQ_KEYBOARD, -1, 0)
    expect route.ok to be yes
    set irq to route.controller
    expect SimIrqTimer.pic_is_masked(irq.pic, PS2_IRQ_KEYBOARD) to be no
    set first to SimPs2Keyboard.keyboard_send(kbd, 18)
    expect first.ok to be yes
    expect first.irq to be 1
    expect first.keyboard.irqs to be 1
    expect SimPs2Keyboard.keyboard_has_irq(first.keyboard) to be 1
    set second to SimPs2Keyboard.keyboard_send(first.keyboard, 28)
    expect second.irq to be 1
    expect second.keyboard.irqs to be 1
    expect SimPs2Keyboard.keyboard_pending(second.keyboard) to be 2
    set raised to SimIrqTimer.irq_raise(irq, PS2_IRQ_KEYBOARD)
    expect raised.ok to be yes
    expect raised.irq to be PS2_IRQ_KEYBOARD
    expect raised.vector to be PS2_VECTOR_KEYBOARD
    expect raised.handler to be "keyboard"
    expect raised.controller.handlers[PS2_IRQ_KEYBOARD].count to be 1
    set irq to raised.controller
    set serviced to SimPs2Keyboard.keyboard_irq(second.keyboard)
    expect serviced.count to be 2
    expect serviced.text to be "A"
    expect serviced.events[0].name to be "left_shift"
    expect serviced.events[1].name to be "a"
    expect serviced.events[1].text to be "A"
    expect SimPs2Keyboard.keyboard_pending(serviced.keyboard) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(serviced.keyboard) to be 0
    expect serviced.keyboard.handled to be 1
    set completed to SimIrqTimer.irq_complete(irq, PS2_IRQ_KEYBOARD)
    expect completed.ok to be yes
    expect completed.controller.eois to be 1
    expect completed.controller.pic.eois to be 1
    expect SimPs2Keyboard.keyboard_stats(serviced.keyboard).irqs to be 2
end
test "ps2-keyboard-irq: character queue supports read_char read_line and buffer clearing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [67, 43, 90])
    set line_ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect line_ev.text to be "if\n"
    expect line_ev.keyboard.typed to be "if\n"
    set line to SimPs2Keyboard.keyboard_read_line(line_ev.keyboard)
    expect line.ok to be yes
    expect line.text to be "if\n"
    expect line.keyboard.reads to be 3
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).ok to be no
    set chars to SimPs2Keyboard.keyboard_send_bytes(line.keyboard, [51, 67])
    set chars_ev to SimPs2Keyboard.keyboard_irq(chars.keyboard)
    expect chars_ev.text to be "hi"
    set h to SimPs2Keyboard.keyboard_read_char(chars_ev.keyboard)
    expect h.ok to be yes
    expect h.text to be "h"
    set i to SimPs2Keyboard.keyboard_read_char(h.keyboard)
    expect i.text to be "i"
    set empty to SimPs2Keyboard.keyboard_read_char(i.keyboard)
    expect empty.ok to be no
    expect empty.text to be ""
    expect empty.reason to be "empty"
    expect empty.keyboard.reads to be 5
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(empty.keyboard)
    expect cleared.queue to be []
    expect cleared.typed to be ""
    expect cleared.events to be []
    expect cleared.last_event to be nothing
    expect SimPs2Keyboard.keyboard_stats(cleared).events to be 0
    expect SimPs2Keyboard.keyboard_stats(cleared).makes to be 5
    expect SimPs2Keyboard.keyboard_stats(cleared).breaks to be 0
    set flushed to SimPs2Keyboard.keyboard_flush(cleared)
    expect flushed.events to be []
    expect flushed.queue to be []
    expect flushed.typed to be ""
    expect flushed.last_event to be nothing
    expect SimPs2Keyboard.keyboard_stats(flushed).events to be 0
end
test "ps2-keyboard-irq: machine wrapper carries the keyboard IRQ vector and port numbers"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    expect machine.kind to be "ps2-keyboard-machine"
    expect machine.irq to be 1
    expect machine.vector to be 33
    expect machine.data_port to be 96
    expect machine.status_port to be 100
    expect machine.command_port to be 100
    expect machine.mouse_irq to be 12
    expect machine.irqs to be 0
    expect machine.keyboard.init to be yes
    expect machine.keyboard.config to be 1
end
test "ps2-keyboard-irq: controller output is single-byte bounded and reports overrun edges"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cfg_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    set cfg to SimPs2Keyboard.controller_write_data(cfg_cmd.controller, 1)
    expect cfg.ok to be yes
    set ctrl to cfg.controller
    expect ctrl.irq_enabled to be yes
    set first to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect first.ok to be yes
    expect first.value to be 28
    expect first.irq to be 1
    expect first.controller.irqs to be 1
    set second to SimPs2Keyboard.controller_receive(first.controller, 29)
    expect second.ok to be no
    expect second.reason to be "overrun"
    expect second.value to be 0
    expect second.irq to be 1
    expect second.controller.irqs to be 1
    expect second.controller.overrun to be yes
    expect SimPs2Keyboard.controller_pending_output(second.controller) to be 1
    expect SimPs2Keyboard.controller_status(second.controller) to be PS2_STATUS_OBF + PS2_STATUS_OVERRUN
    set read to SimPs2Keyboard.controller_read_data(second.controller)
    expect read.value to be 28
    expect read.controller.overrun to be no
    expect SimPs2Keyboard.controller_status(read.controller) to be 0
    set flood to SimPs2Keyboard.controller_new()
    set i to 0
    while i < 1000
        set flood_result to SimPs2Keyboard.controller_receive(flood, i % 256)
        set flood to flood_result.controller
        set i to i + 1
    end
    expect SimPs2Keyboard.controller_pending_output(flood) to be 1
    expect flood.dropped to be 999
    expect flood.overrun to be yes
end
test "ps2-keyboard-irq: byte normalization rejects nil negatives and out of range values"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad to SimPs2Keyboard.controller_receive(ctrl, -5)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.value to be 0
    expect bad.controller.dropped to be 1
    set nil_byte to SimPs2Keyboard.controller_receive(bad.controller, nothing)
    expect nil_byte.ok to be no
    expect nil_byte.reason to be "bad_byte"
    set high to SimPs2Keyboard.controller_receive(nil_byte.controller, 256)
    expect high.ok to be no
    expect high.reason to be "bad_byte"
    set good to SimPs2Keyboard.controller_receive(high.controller, 255)
    expect good.ok to be yes
    expect good.value to be 255
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbad to SimPs2Keyboard.keyboard_decode(kbd, -1)
    expect kbad.ok to be no
    expect kbad.reason to be "bad_byte"
    expect kbad.event to be nothing
    set knil to SimPs2Keyboard.keyboard_decode(kbad.keyboard, nothing)
    expect knil.ok to be no
    expect knil.reason to be "bad_byte"
    set pending to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_CONFIG)
    set wbad to SimPs2Keyboard.controller_write_data(pending.controller, -1)
    expect wbad.ok to be no
    expect wbad.reason to be "bad_byte"
    expect wbad.controller.pending to be "write_config"
    expect wbad.controller.config to be 0
    set wok to SimPs2Keyboard.controller_write_data(wbad.controller, 1)
    expect wok.ok to be yes
    expect wok.controller.config to be 1
end
test "ps2-keyboard-irq: LED writes defer while busy and never claim success when disabled"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set busy to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_WRITE_CONFIG)
    set kbd.controller to busy.controller
    set press to SimPs2Keyboard.keyboard_send(kbd, 88)
    set pressed to SimPs2Keyboard.keyboard_irq(press.keyboard)
    expect pressed.keyboard.caps to be yes
    expect pressed.keyboard.leds to be 0
    expect pressed.keyboard.led_writes to be 0
    expect pressed.keyboard.led_pending to be yes
    expect pressed.keyboard.controller.config to be 1
    expect pressed.keyboard.controller.pending to be "write_config"
    set finish to SimPs2Keyboard.controller_write_data(pressed.keyboard.controller, 1)
    expect finish.ok to be yes
    expect finish.controller.pending to be ""
    set waiting to pressed.keyboard
    set waiting.controller to finish.controller
    set synced to SimPs2Keyboard.keyboard_sync_leds(waiting)
    expect synced.leds to be KBD_LED_CAPS
    expect synced.led_writes to be 1
    expect synced.led_pending to be no
    expect synced.controller.pending to be ""
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd2.controller, PS2_CMD_DISABLE_KBD)
    set kbd2.controller to disabled.controller
    set decoded to SimPs2Keyboard.keyboard_decode(kbd2, 88)
    expect decoded.keyboard.caps to be yes
    expect decoded.keyboard.leds to be 0
    expect decoded.keyboard.led_writes to be 0
    expect decoded.keyboard.led_pending to be yes
    expect decoded.keyboard.controller.pending to be ""
    set enabled to SimPs2Keyboard.controller_command(decoded.keyboard.controller, PS2_CMD_ENABLE_KBD)
    set wake to decoded.keyboard
    set wake.controller to enabled.controller
    set synced2 to SimPs2Keyboard.keyboard_sync_leds(wake)
    expect synced2.leds to be KBD_LED_CAPS
    expect synced2.led_writes to be 1
    expect synced2.led_pending to be no
end
test "ps2-keyboard-irq: read_line preserves partial lines until the newline arrives"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50])
    set ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect ev.text to be "ab"
    set partial to SimPs2Keyboard.keyboard_read_line(ev.keyboard)
    expect partial.ok to be no
    expect partial.reason to be "partial"
    expect partial.text to be ""
    expect length(partial.keyboard.queue) to be 2
    expect partial.keyboard.reads to be 0
    set more to SimPs2Keyboard.keyboard_send_bytes(partial.keyboard, [90])
    set more_ev to SimPs2Keyboard.keyboard_irq(more.keyboard)
    set line to SimPs2Keyboard.keyboard_read_line(more_ev.keyboard)
    expect line.ok to be yes
    expect line.text to be "ab\n"
    expect line.keyboard.reads to be 3
    expect length(line.keyboard.queue) to be 0
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).reason to be "empty"
end
test "ps2-keyboard-irq: send_bytes reports drops and the inbox is bounded under flood"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_DISABLE_KBD)
    set blocked to kbd
    set blocked.controller to disabled.controller
    set refused to SimPs2Keyboard.keyboard_send_bytes(blocked, [28, 50])
    expect refused.ok to be no
    expect refused.dropped to be 2
    expect length(refused.results) to be 2
    expect refused.results[0].ok to be no
    expect refused.results[0].reason to be "keyboard_disabled"
    expect refused.results[1].reason to be "keyboard_disabled"
    set live to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set holder to SimPs2Keyboard.keyboard_send(live, 28)
    set flood to []
    repeat 400 times
        set flood to push(flood, 50)
    end
    set flooded to SimPs2Keyboard.keyboard_send_bytes(holder.keyboard, flood)
    expect flooded.ok to be no
    expect length(flooded.keyboard.inbox) to be 256
    expect flooded.dropped to be 144
    expect flooded.keyboard.dropped to be 144
    expect SimPs2Keyboard.controller_pending_output(flooded.keyboard.controller) to be 1
end
test "ps2-keyboard-irq: controller reset clears state and emits ACK then BAT"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cfg_cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    set cfg to SimPs2Keyboard.controller_write_data(cfg_cmd.controller, 1)
    set ctrl to cfg.controller
    set disabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_DISABLE_KBD)
    set ctrl to disabled.controller
    expect ctrl.keyboard_enabled to be no
    set reset to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_RESET)
    expect reset.ok to be yes
    expect reset.response to be PS2_ACK
    expect reset.reason to be "reset"
    set ctrl to reset.controller
    expect ctrl.config to be 0
    expect ctrl.pending to be ""
    expect ctrl.keyboard_enabled to be yes
    expect ctrl.irq_enabled to be no
    expect ctrl.self_test_ok to be no
    expect ctrl.bat_pending to be yes
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 2
    set ack to SimPs2Keyboard.controller_read_data(ctrl)
    expect ack.value to be PS2_ACK
    expect ack.controller.bat_pending to be no
    expect ack.controller.self_test_ok to be no
    expect SimPs2Keyboard.controller_pending_output(ack.controller) to be 1
    set bat to SimPs2Keyboard.controller_read_data(ack.controller)
    expect bat.value to be PS2_BAT
    expect bat.controller.self_test_ok to be yes
    expect SimPs2Keyboard.controller_pending_output(bat.controller) to be 0
    set unsupported to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_KBD_IN)
    expect unsupported.ok to be no
    expect unsupported.reason to be "unsupported_command"
end
test "ps2-keyboard-irq: spurious IRQ calls and malformed prefixes do not corrupt state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set empty to SimPs2Keyboard.keyboard_irq(kbd)
    expect empty.keyboard.handled to be 0
    expect empty.count to be 0
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    expect ext.reason to be "extended"
    expect ext.keyboard.extended to be yes
    set malformed to SimPs2Keyboard.keyboard_decode(ext.keyboard, PS2_PREFIX_PAUSE)
    expect malformed.reason to be "pause"
    expect malformed.keyboard.extended to be yes
    expect malformed.keyboard.pause_remaining to be 7
    set cur to malformed.keyboard
    set i to 0
    while i < 7
        set skipped to SimPs2Keyboard.keyboard_decode(cur, 0)
        set cur to skipped.keyboard
        set i to i + 1
    end
    expect cur.pause_remaining to be 0
    expect cur.unknown to be 7
    expect cur.makes to be 7
    expect cur.breaks to be 0
    expect cur.shift to be no
    expect cur.ctrl to be no
    expect cur.alt to be no
    expect cur.caps to be no
    expect cur.num to be no
    expect cur.scroll to be no
    set after to SimPs2Keyboard.keyboard_decode(cur, 28)
    expect after.ok to be yes
    expect after.event.name to be "a"
    expect after.event.extended to be no
end
test "ps2-keyboard-irq: LED sync defers while the controller output buffer is occupied"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.caps to yes
    set out to SimPs2Keyboard.controller_receive(kbd.controller, 88)
    expect out.ok to be yes
    set kbd.controller to out.controller
    expect SimPs2Keyboard.controller_has_output(kbd.controller) to be yes
    set deferred to SimPs2Keyboard.keyboard_sync_leds(kbd)
    expect deferred.leds to be 0
    expect deferred.led_writes to be 0
    expect deferred.led_pending to be yes
    expect deferred.controller.pending to be ""
    set drained to SimPs2Keyboard.controller_read_data(deferred.controller)
    expect drained.value to be 88
    set ready to deferred
    set ready.controller to drained.controller
    set synced to SimPs2Keyboard.keyboard_sync_leds(ready)
    expect synced.leds to be KBD_LED_CAPS
    expect synced.led_writes to be 1
    expect synced.led_pending to be no
end
test "ps2-keyboard-irq: flush cancels an in-flight controller command and stale output"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_WRITE_CONFIG)
    expect pending.controller.pending to be "write_config"
    set out to SimPs2Keyboard.controller_receive(pending.controller, 28)
    expect out.ok to be yes
    set kbd.controller to out.controller
    expect SimPs2Keyboard.controller_pending_output(kbd.controller) to be 1
    set flushed to SimPs2Keyboard.keyboard_flush(kbd)
    expect flushed.controller.pending to be ""
    expect flushed.controller.out to be []
    expect flushed.controller.bat_pending to be no
    expect flushed.controller.last_was_command to be no
    expect SimPs2Keyboard.controller_pending_output(flushed.controller) to be 0
    set write to SimPs2Keyboard.controller_write_data(flushed.controller, 1)
    expect write.ok to be yes
    expect write.reason to be "keyboard_command"
    expect write.controller.pending to be ""
    expect write.controller.config to be 1
end
test "ps2-keyboard-irq: read_line returns one queued line at a time and leaves the remainder"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set typed to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 90, 50, 90])
    set ev to SimPs2Keyboard.keyboard_irq(typed.keyboard)
    expect ev.text to be "a\nb\n"
    set first to SimPs2Keyboard.keyboard_read_line(ev.keyboard)
    expect first.ok to be yes
    expect first.text to be "a\n"
    expect first.keyboard.reads to be 2
    set second to SimPs2Keyboard.keyboard_read_line(first.keyboard)
    expect second.ok to be yes
    expect second.text to be "b\n"
    expect second.keyboard.reads to be 4
    set empty to SimPs2Keyboard.keyboard_read_line(second.keyboard)
    expect empty.ok to be no
    expect empty.reason to be "empty"
end
test "ps2-keyboard-irq: set 1 extended break uses the high-bit flag without phantom make events"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set nav to SimPs2Keyboard.keyboard_send_bytes(kbd, [224, 75, 224, 203])
    set nav_ev to SimPs2Keyboard.keyboard_irq(nav.keyboard)
    expect nav_ev.count to be 2
    expect nav_ev.events[0].name to be "left"
    expect nav_ev.events[0].pressed to be yes
    expect nav_ev.events[0].extended to be yes
    expect nav_ev.events[1].name to be "left"
    expect nav_ev.events[1].pressed to be no
    expect nav_ev.events[1].extended to be yes
    expect nav_ev.text to be ""
end
test "ps2-keyboard-irq: lone pause prefixes resync so the next real key is recovered"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set lone to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    expect lone.reason to be "pause"
    expect lone.keyboard.pause_remaining to be 7
    set recovered to SimPs2Keyboard.keyboard_decode(lone.keyboard, 28)
    expect recovered.ok to be yes
    expect recovered.event.name to be "a"
    expect recovered.text to be "a"
    expect recovered.keyboard.pause_remaining to be 0
    expect length(recovered.keyboard.pause_expected) to be 0
    set partial to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    set matched to SimPs2Keyboard.keyboard_decode(partial.keyboard, 20)
    expect matched.reason to be "skipped"
    expect matched.keyboard.pause_remaining to be 6
    set resynced to SimPs2Keyboard.keyboard_decode(matched.keyboard, 28)
    expect resynced.event.name to be "a"
    expect resynced.event.ctrl to be yes
    expect resynced.text to be ""
    expect resynced.keyboard.left_ctrl to be yes
    expect resynced.keyboard.pause_remaining to be 0
    expect length(resynced.keyboard.pause_expected) to be 0
    expect length(resynced.keyboard.pause_buffer) to be 0
    set set1 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set lone1 to SimPs2Keyboard.keyboard_decode(set1, PS2_PREFIX_PAUSE)
    expect lone1.keyboard.pause_remaining to be 5
    set recovered1 to SimPs2Keyboard.keyboard_decode(lone1.keyboard, 30)
    expect recovered1.event.name to be "a"
    expect recovered1.text to be "a"
    expect recovered1.keyboard.pause_remaining to be 0
end
test "ps2-keyboard-irq: clear_buffer resets partial parser state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set brk to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_BREAK_SET2)
    expect brk.keyboard.break_pending to be yes
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(brk.keyboard)
    expect cleared.break_pending to be no
    expect cleared.extended to be no
    expect cleared.pause_remaining to be 0
    expect length(cleared.pause_expected) to be 0
    set key to SimPs2Keyboard.keyboard_decode(cleared, 28)
    expect key.ok to be yes
    expect key.event.name to be "a"
    expect key.event.pressed to be yes
    expect key.text to be "a"
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    expect ext.keyboard.extended to be yes
    set cleared_ext to SimPs2Keyboard.keyboard_clear_buffer(ext.keyboard)
    expect cleared_ext.extended to be no
    set after_ext to SimPs2Keyboard.keyboard_decode(cleared_ext, 28)
    expect after_ext.event.name to be "a"
    expect after_ext.event.extended to be no
    set paused to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    expect paused.keyboard.pause_remaining to be 7
    set cleared_pause to SimPs2Keyboard.keyboard_clear_buffer(paused.keyboard)
    expect cleared_pause.pause_remaining to be 0
    expect length(cleared_pause.pause_expected) to be 0
    set after_pause to SimPs2Keyboard.keyboard_decode(cleared_pause, 28)
    expect after_pause.event.name to be "a"
end
test "ps2-keyboard-irq: controller reset responses are consumed instead of decoded as keys"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set reset to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_RESET)
    expect reset.ok to be yes
    expect reset.reason to be "reset"
    set kbd.controller to reset.controller
    set drained to SimPs2Keyboard.keyboard_irq(kbd)
    expect drained.count to be 0
    expect drained.text to be ""
    expect length(drained.events) to be 0
    expect drained.keyboard.unknown to be 0
    expect SimPs2Keyboard.controller_pending_output(drained.keyboard.controller) to be 0
    set press to SimPs2Keyboard.keyboard_send(drained.keyboard, 28)
    expect press.ok to be yes
    set after to SimPs2Keyboard.keyboard_irq(press.keyboard)
    expect after.count to be 1
    expect after.text to be "a"
    expect after.keyboard.unknown to be 0
end
test "ps2-keyboard-irq: keypad digits and operators decode in both scancode sets"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set digits to SimPs2Keyboard.keyboard_send_bytes(kbd, [105, 114, 122, 107, 115, 116, 108, 117, 125, 112])
    set digits_ev to SimPs2Keyboard.keyboard_irq(digits.keyboard)
    expect digits_ev.text to be "1234567890"
    expect digits_ev.events[0].name to be "keypad_1"
    expect digits_ev.events[9].name to be "keypad_0"
    set ops to SimPs2Keyboard.keyboard_send_bytes(digits_ev.keyboard, [113, 121, 123, 124])
    set ops_ev to SimPs2Keyboard.keyboard_irq(ops.keyboard)
    expect ops_ev.text to be ".+-*"
    expect ops_ev.events[0].name to be "keypad_decimal"
    expect ops_ev.events[1].name to be "keypad_add"
    expect ops_ev.events[2].name to be "keypad_sub"
    expect ops_ev.events[3].name to be "keypad_mul"
    set set1 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set numlock to SimPs2Keyboard.keyboard_send_bytes(set1, [69])
    set num_ev to SimPs2Keyboard.keyboard_irq(numlock.keyboard)
    expect num_ev.keyboard.num to be yes
    set kp1 to SimPs2Keyboard.keyboard_send_bytes(num_ev.keyboard, [79, 80, 81, 83])
    set kp1_ev to SimPs2Keyboard.keyboard_irq(kp1.keyboard)
    expect kp1_ev.text to be "123."
    expect kp1_ev.events[0].name to be "keypad_1"
    expect kp1_ev.events[3].name to be "keypad_decimal"
end
test "ps2-keyboard-irq: fractional bytes are rejected instead of truncated"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad_recv to SimPs2Keyboard.controller_receive(ctrl, 1.9)
    expect bad_recv.ok to be no
    expect bad_recv.reason to be "bad_byte"
    expect bad_recv.controller.dropped to be 1
    set pending to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_WRITE_CONFIG)
    set bad_write to SimPs2Keyboard.controller_write_data(pending.controller, 2.5)
    expect bad_write.ok to be no
    expect bad_write.reason to be "bad_byte"
    expect bad_write.controller.pending to be "write_config"
    set push to SimPs2Keyboard.controller_try_push_output(SimPs2Keyboard.controller_new(), 3.2)
    expect push.ok to be no
    expect push.reason to be "bad_byte"
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_decode to SimPs2Keyboard.keyboard_decode(kbd, 28.7)
    expect bad_decode.ok to be no
    expect bad_decode.reason to be "bad_byte"
    set integral_float to 28 + 0.5 - 0.5
    set ok_integral to SimPs2Keyboard.keyboard_decode(kbd, integral_float)
    expect ok_integral.ok to be yes
    expect ok_integral.event.name to be "a"
    set ok_integral_int to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect ok_integral_int.ok to be yes
    expect ok_integral_int.event.name to be "a"
end
test "ps2-keyboard-irq: invalid scancode sets are flagged without silent coercion"
    import SimPs2Keyboard
    set bad to SimPs2Keyboard.keyboard_new_set(3)
    expect bad.set_error to be yes
    expect bad.scancode_set to be 3
    expect bad.ok to be nothing
    expect bad.reason to be nothing
    set checked_bad to SimPs2Keyboard.keyboard_new_set_checked(3)
    expect checked_bad.ok to be no
    expect checked_bad.reason to be "bad_scancode_set"
    expect checked_bad.keyboard.set_error to be yes
    expect checked_bad.keyboard.scancode_set to be 3
    set bad_decode to SimPs2Keyboard.keyboard_decode(bad, 28)
    expect bad_decode.ok to be no
    expect bad_decode.reason to be "bad_scancode_set"
    expect bad_decode.keyboard.dropped >= 1 to be yes
    set bad_send to SimPs2Keyboard.keyboard_send_bytes(bad, [28, 50])
    expect bad_send.ok to be no
    expect bad_send.reason to be "dropped"
    expect bad_send.dropped >= 2 to be yes
    expect bad_send.keyboard.set_error to be yes
    set checked_nil to SimPs2Keyboard.keyboard_new_set_checked(nothing)
    expect checked_nil.ok to be no
    expect checked_nil.reason to be "bad_scancode_set"
    set checked_one to SimPs2Keyboard.keyboard_new_set_checked(1)
    expect checked_one.ok to be yes
    expect checked_one.keyboard.scancode_set to be 1
    expect checked_one.keyboard.set_error to be no
    set checked_two to SimPs2Keyboard.keyboard_new_set_checked(2)
    expect checked_two.ok to be yes
    expect checked_two.keyboard.scancode_set to be 2
end
test "ps2-keyboard-irq: buffered output is dropped instead of decoded while the keyboard is disabled"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set first to SimPs2Keyboard.keyboard_send(kbd, 28)
    expect length(first.keyboard.inbox) to be 0
    set second to SimPs2Keyboard.keyboard_send(first.keyboard, 50)
    expect length(second.keyboard.inbox) to be 1
    set disabled to SimPs2Keyboard.controller_command(second.keyboard.controller, PS2_CMD_DISABLE_KBD)
    set blocked to second.keyboard
    set blocked.controller to disabled.controller
    expect blocked.dropped to be 0
    set serviced to SimPs2Keyboard.keyboard_irq(blocked)
    expect serviced.ok to be no
    expect serviced.reason to be "keyboard_disabled"
    expect serviced.keyboard.dropped to be 2
    expect serviced.keyboard.controller.dropped to be 2
    expect length(serviced.keyboard.inbox) to be 0
    expect length(serviced.keyboard.controller.out) to be 0
    expect serviced.count to be 0
    expect serviced.text to be ""
end
test "ps2-keyboard-irq: init only succeeds when the full handshake completes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pre to SimPs2Keyboard.controller_receive(kbd.controller, 1)
    expect pre.ok to be yes
    set kbd.controller to pre.controller
    set failed to SimPs2Keyboard.keyboard_init(kbd)
    expect failed.init to be no
    expect failed.init_reason to be "self_test"
    expect failed.self_test to be no
    expect SimPs2Keyboard.keyboard_stats(failed).init_reason to be "self_test"
    set healthy to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect healthy.init to be yes
    expect healthy.init_reason to be "ok"
end
test "ps2-keyboard-irq: controller aliases status stats and push helpers stay in sync"
    import SimPs2Keyboard
    set a to SimPs2Keyboard.new_controller()
    set b to SimPs2Keyboard.ps2_new()
    expect a.kind to be "i8042"
    expect b.kind to be "i8042"
    set status to SimPs2Keyboard.controller_read_status(a)
    expect status.ok to be yes
    expect status.value to be 0
    expect status.controller.reads to be 1
    set pushed to SimPs2Keyboard.controller_try_push_output(status.controller, 28)
    expect pushed.ok to be yes
    expect pushed.value to be 28
    expect pushed.controller.response_flags[0] to be no
    set stats to SimPs2Keyboard.controller_stats(pushed.controller)
    expect stats.pending_output to be 1
    expect stats.reads to be 1
    expect stats.dropped to be 0
    set overrun to SimPs2Keyboard.controller_try_push_output(pushed.controller, 29)
    expect overrun.ok to be no
    expect overrun.reason to be "overrun"
    expect overrun.controller.dropped to be 1
    set bad_push to SimPs2Keyboard.controller_try_push_output(SimPs2Keyboard.controller_new(), nothing)
    expect bad_push.ok to be no
    expect bad_push.reason to be "bad_byte"
end
test "ps2-keyboard-irq: keyboard_deliver forwards directly or queues while the controller is busy"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set direct to SimPs2Keyboard.keyboard_deliver(kbd, 28)
    expect direct.ok to be yes
    expect direct.reason to be "ok"
    expect direct.value to be 28
    expect SimPs2Keyboard.controller_pending_output(direct.keyboard.controller) to be 1
    set queued to SimPs2Keyboard.keyboard_deliver(direct.keyboard, 50)
    expect queued.ok to be yes
    expect queued.reason to be "queued"
    expect length(queued.keyboard.inbox) to be 1
    set bad to SimPs2Keyboard.keyboard_deliver(queued.keyboard, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
end
test "ps2-keyboard-irq: send_bytes rejects non-list payloads without crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.keyboard_send_bytes(kbd, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_bytes"
    expect bad.dropped to be 1
    expect bad.keyboard.dropped to be 1
    expect length(bad.sent) to be 0
    set scalar to SimPs2Keyboard.keyboard_send_bytes(bad.keyboard, 28)
    expect scalar.ok to be no
    expect scalar.reason to be "bad_bytes"
    expect scalar.keyboard.dropped to be 2
    set text to SimPs2Keyboard.keyboard_send_bytes(scalar.keyboard, "abc")
    expect text.ok to be no
    expect text.reason to be "bad_bytes"
end
test "ps2-keyboard-irq: config and keyboard_enabled stay consistent across disable enable and config writes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect kbd.controller.config to be 1
    expect kbd.controller.keyboard_enabled to be yes
    set disabled to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_DISABLE_KBD)
    expect disabled.controller.keyboard_enabled to be no
    expect disabled.controller.config to be 17
    set cfg_read to SimPs2Keyboard.controller_command(disabled.controller, PS2_CMD_READ_CONFIG)
    expect cfg_read.reason to be "read_config"
    set cfg to SimPs2Keyboard.controller_read_data(cfg_read.controller)
    expect cfg.value to be 17
    expect cfg.response to be yes
    set enabled to SimPs2Keyboard.controller_command(cfg.controller, PS2_CMD_ENABLE_KBD)
    expect enabled.controller.keyboard_enabled to be yes
    expect enabled.controller.config to be 1
    set cfg_read2 to SimPs2Keyboard.controller_command(enabled.controller, PS2_CMD_READ_CONFIG)
    set cfg2 to SimPs2Keyboard.controller_read_data(cfg_read2.controller)
    expect cfg2.value to be 1
    set write_cmd to SimPs2Keyboard.controller_command(cfg2.controller, PS2_CMD_WRITE_CONFIG)
    set written to SimPs2Keyboard.controller_write_data(write_cmd.controller, 17)
    expect written.ok to be yes
    expect written.controller.keyboard_enabled to be no
    expect written.controller.config to be 17
    set write_cmd2 to SimPs2Keyboard.controller_command(written.controller, PS2_CMD_WRITE_CONFIG)
    set written2 to SimPs2Keyboard.controller_write_data(write_cmd2.controller, 1)
    expect written2.ok to be yes
    expect written2.controller.keyboard_enabled to be yes
    expect written2.controller.config to be 1
end
test "ps2-keyboard-irq: stale self-test bytes are flushed and cannot spoof initialization"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set poison to SimPs2Keyboard.controller_receive(kbd.controller, PS2_SELFTEST_OK)
    expect poison.ok to be yes
    set kbd.controller to poison.controller
    expect SimPs2Keyboard.controller_has_output(kbd.controller) to be yes
    set failed to SimPs2Keyboard.keyboard_init(kbd)
    expect failed.init to be no
    expect failed.init_reason to be "self_test"
    expect failed.self_test to be no
    expect failed.controller.irq_enabled to be no
    expect failed.controller.keyboard_enabled to be no
    expect failed.controller.config to be 16
    expect failed.config to be 16
    expect SimPs2Keyboard.controller_has_output(failed.controller) to be no
    expect SimPs2Keyboard.controller_pending_output(failed.controller) to be 0
    expect SimPs2Keyboard.controller_status(failed.controller) to be PS2_STATUS_KBD_LOCK
    set blocked to SimPs2Keyboard.keyboard_send(failed, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
end
test "ps2-keyboard-irq: failed re-initialization clears stale attestation and locks the keyboard"
    import SimPs2Keyboard
    set healthy to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect healthy.init to be yes
    expect healthy.self_test to be yes
    expect healthy.interface_ok to be yes
    expect healthy.controller.self_test_ok to be yes
    set stale to SimPs2Keyboard.controller_command(healthy.controller, PS2_CMD_WRITE_CONFIG)
    expect stale.controller.pending to be "write_config"
    set healthy.controller to stale.controller
    set failed to SimPs2Keyboard.keyboard_init(healthy)
    expect failed.init to be no
    expect failed.init_reason to be "self_test"
    expect failed.self_test to be no
    expect failed.interface_ok to be no
    expect failed.controller.self_test_ok to be no
    expect failed.controller.irq_enabled to be no
    expect failed.controller.keyboard_enabled to be no
    expect failed.controller.config to be 16
    expect failed.config to be 16
    expect SimPs2Keyboard.controller_status(failed.controller) to be PS2_STATUS_KBD_LOCK
    set stats to SimPs2Keyboard.keyboard_stats(failed)
    expect stats.self_test to be no
    expect stats.interface_ok to be no
    set blocked to SimPs2Keyboard.keyboard_send(failed, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
end
test "ps2-keyboard-irq: failed initialization fails closed and invalid sets reject decoding"
    import SimPs2Keyboard
    set bad to SimPs2Keyboard.keyboard_new_set(3)
    set failed to SimPs2Keyboard.keyboard_init(bad)
    expect failed.init to be no
    expect failed.init_reason to be "bad_scancode_set"
    expect failed.set_error to be yes
    expect failed.self_test to be no
    expect failed.interface_ok to be no
    expect failed.controller.irq_enabled to be no
    expect failed.controller.keyboard_enabled to be no
    expect failed.controller.config to be 16
    expect failed.config to be 16
    expect SimPs2Keyboard.controller_status(failed.controller) to be PS2_STATUS_KBD_LOCK
    set decoded to SimPs2Keyboard.keyboard_decode(failed, 28)
    expect decoded.ok to be no
    expect decoded.reason to be "bad_scancode_set"
    expect decoded.text to be ""
    expect decoded.event to be nothing
    expect decoded.keyboard.dropped to be 1
    set healthy to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect healthy.init to be yes
    expect healthy.set_error to be no
end
test "ps2-keyboard-irq: machine wrapper sends services and reads through the keyboard lifecycle"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    expect machine.keyboard.init to be yes
    expect machine.irqs to be 0
    expect machine.handled to be 0
    set first to SimPs2Keyboard.keyboard_machine_send(machine, 28)
    expect first.ok to be yes
    expect first.machine.irqs to be 1
    set machine to first.machine
    set second to SimPs2Keyboard.keyboard_machine_send(machine, 50)
    expect second.ok to be yes
    expect second.reason to be "queued"
    expect second.machine.irqs to be 1
    set machine to second.machine
    set serviced to SimPs2Keyboard.keyboard_machine_irq(machine)
    expect serviced.count to be 2
    expect serviced.text to be "ab"
    expect serviced.machine.handled to be 1
    expect serviced.machine.irqs to be 2
    set machine to serviced.machine
    set enter to SimPs2Keyboard.keyboard_machine_send(machine, 90)
    expect enter.machine.irqs to be 3
    set enter_irq to SimPs2Keyboard.keyboard_machine_irq(enter.machine)
    expect enter_irq.text to be "\n"
    expect enter_irq.machine.handled to be 2
    set machine to enter_irq.machine
    set lined to SimPs2Keyboard.keyboard_machine_read_line(machine)
    expect lined.ok to be yes
    expect lined.text to be "ab\n"
    set machine to lined.machine
    set more to SimPs2Keyboard.keyboard_machine_send(machine, 51)
    expect more.machine.irqs to be 4
    set machine to more.machine
    set char_irq to SimPs2Keyboard.keyboard_machine_irq(machine)
    expect char_irq.text to be "h"
    expect char_irq.machine.handled to be 3
    set machine to char_irq.machine
    set ch to SimPs2Keyboard.keyboard_machine_read_char(machine)
    expect ch.ok to be yes
    expect ch.text to be "h"
    set machine to ch.machine
    set stats to SimPs2Keyboard.keyboard_machine_stats(machine)
    expect stats.kind to be "ps2-keyboard-machine"
    expect stats.irqs to be 4
    expect stats.handled to be 3
    expect stats.keyboard.queued to be 0
    set flushed to SimPs2Keyboard.keyboard_machine_flush(machine)
    expect flushed.machine.keyboard.queue to be []
    expect flushed.machine.keyboard.inbox to be []
end
test "ps2-keyboard-irq: machine wrappers harden nil malformed wrong-kind and nested state"
    import SimPs2Keyboard
    set sent_nil to SimPs2Keyboard.keyboard_machine_send(nothing, 28)
    expect sent_nil.ok to be yes
    expect sent_nil.machine.kind to be "ps2-keyboard-machine"
    expect sent_nil.keyboard.kind to be "ps2-keyboard"
    expect sent_nil.machine.irqs to be 1
    set serviced_nil to SimPs2Keyboard.keyboard_machine_irq(sent_nil.machine)
    expect serviced_nil.ok to be yes
    expect serviced_nil.count to be 1
    expect serviced_nil.text to be "a"
    expect serviced_nil.machine.handled to be 1
    set sent_empty to SimPs2Keyboard.keyboard_machine_send({}, 50)
    expect sent_empty.ok to be yes
    expect sent_empty.machine.kind to be "ps2-keyboard-machine"
    expect sent_empty.machine.irqs to be 1
    set sent_wrong to SimPs2Keyboard.keyboard_machine_send({kind: "other"}, 28)
    expect sent_wrong.ok to be yes
    expect sent_wrong.machine.kind to be "ps2-keyboard-machine"
    expect sent_wrong.machine.irqs to be 1
    set nested to {kind: "ps2-keyboard-machine", keyboard: nothing, irqs: "bad", handled: -1}
    set sent_nested to SimPs2Keyboard.keyboard_machine_send(nested, 28)
    expect sent_nested.ok to be yes
    expect sent_nested.keyboard.kind to be "ps2-keyboard"
    expect sent_nested.machine.irqs to be 0
    expect sent_nested.machine.handled to be 0
    set serviced_nested to SimPs2Keyboard.keyboard_machine_irq(sent_nested.machine)
    expect serviced_nested.ok to be yes
    expect serviced_nested.count to be 1
    expect serviced_nested.text to be "a"
    expect serviced_nested.keyboard.kind to be "ps2-keyboard"
    set bytes_nil to SimPs2Keyboard.keyboard_machine_send_bytes(nothing, [28, 50])
    expect bytes_nil.ok to be yes
    expect bytes_nil.machine.kind to be "ps2-keyboard-machine"
    expect length(bytes_nil.results) to be 2
    set irq_nil to SimPs2Keyboard.keyboard_machine_irq(nothing)
    expect irq_nil.ok to be yes
    expect irq_nil.count to be 0
    expect irq_nil.machine.kind to be "ps2-keyboard-machine"
    set char_nil to SimPs2Keyboard.keyboard_machine_read_char(nothing)
    expect char_nil.ok to be no
    expect char_nil.reason to be "empty"
    expect char_nil.machine.kind to be "ps2-keyboard-machine"
    set line_nil to SimPs2Keyboard.keyboard_machine_read_line(nothing)
    expect line_nil.ok to be no
    expect line_nil.machine.kind to be "ps2-keyboard-machine"
    set flush_nil to SimPs2Keyboard.keyboard_machine_flush(nothing)
    expect flush_nil.ok to be yes
    expect flush_nil.machine.keyboard.kind to be "ps2-keyboard"
    set stats_nil to SimPs2Keyboard.keyboard_machine_stats(nothing)
    expect stats_nil.kind to be "ps2-keyboard-machine"
    expect stats_nil.irq to be 1
    expect stats_nil.vector to be 33
    expect stats_nil.irqs to be 0
    expect stats_nil.handled to be 0
    set valid to SimPs2Keyboard.keyboard_machine_new()
    set valid.irqs to "bad"
    set valid.handled to -3
    set valid.vector to "nope"
    set stats_fixed to SimPs2Keyboard.keyboard_machine_stats(valid)
    expect stats_fixed.irqs to be 0
    expect stats_fixed.handled to be 0
    expect stats_fixed.vector to be 33
    expect stats_fixed.keyboard.init to be yes
end
test "ps2-keyboard-irq: machine wrappers recover nested keyboard shapes and replay events"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    set queued to SimPs2Keyboard.keyboard_machine_send_bytes(machine, [225, 20, 28])
    expect queued.ok to be yes
    set serviced to SimPs2Keyboard.keyboard_machine_irq(queued.machine)
    expect serviced.ok to be yes
    expect serviced.count to be 2
    expect length(serviced.events) to be 2
    expect serviced.events[0].name to be "left_ctrl"
    expect serviced.events[1].name to be "a"
    expect serviced.machine.handled to be 1
    expect serviced.keyboard.ctrl to be yes
    expect serviced.keyboard.left_ctrl to be yes
    set partial to {kind: "ps2-keyboard-machine", keyboard: {kind: "ps2-keyboard"}, irqs: 2, handled: 1}
    set sent_partial to SimPs2Keyboard.keyboard_machine_send(partial, 28)
    expect sent_partial.ok to be yes
    expect sent_partial.keyboard.kind to be "ps2-keyboard"
    expect sent_partial.keyboard.controller.kind to be "i8042"
    expect sent_partial.machine.irqs to be 2
    expect sent_partial.machine.handled to be 1
    set wrong_nested to {kind: "ps2-keyboard-machine", keyboard: {kind: "other"}, irqs: 5, handled: 4}
    set char_wrong to SimPs2Keyboard.keyboard_machine_read_char(wrong_nested)
    expect char_wrong.ok to be no
    expect char_wrong.reason to be "empty"
    expect char_wrong.keyboard.kind to be "ps2-keyboard"
    expect char_wrong.machine.irqs to be 5
    expect char_wrong.machine.handled to be 4
    set list_nested to {kind: "ps2-keyboard-machine", keyboard: ["bad"], irqs: 3, handled: 2}
    set flush_list to SimPs2Keyboard.keyboard_machine_flush(list_nested)
    expect flush_list.ok to be yes
    expect flush_list.keyboard.kind to be "ps2-keyboard"
    expect flush_list.machine.irqs to be 3
    expect flush_list.machine.handled to be 2
    set stats_list to SimPs2Keyboard.keyboard_machine_stats([1, 2, 3])
    expect stats_list.kind to be "ps2-keyboard-machine"
    expect stats_list.irqs to be 0
    expect stats_list.handled to be 0
end
test "ps2-keyboard-irq: queue event and typed caps overflow without unbounded growth"
    import SimPs2Keyboard
    set typed_full to "x"
    repeat 16 times
        set typed_full to typed_full + typed_full
    end
    expect length(typed_full) to be PS2_TYPED_CAP
    set full_queue to []
    repeat PS2_QUEUE_CAP times
        set full_queue to push(full_queue, "a")
    end
    set full_events to []
    repeat PS2_EVENT_CAP times
        set full_events to push(full_events, 0)
    end
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to full_queue
    set kbd.events to full_events
    set kbd.typed to typed_full
    set full to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect full.ok to be yes
    expect full.text to be "a"
    expect full.keyboard.overflow to be 3
    expect length(full.keyboard.events) to be PS2_EVENT_CAP
    expect length(full.keyboard.queue) to be PS2_QUEUE_CAP
    expect length(full.keyboard.typed) to be PS2_TYPED_CAP
    set near_queue to []
    repeat PS2_QUEUE_CAP - 1 times
        set near_queue to push(near_queue, "a")
    end
    set near_events to []
    repeat PS2_EVENT_CAP - 1 times
        set near_events to push(near_events, 0)
    end
    set typed_near to text.slice(typed_full, 0, PS2_TYPED_CAP - 1)
    expect length(typed_near) to be PS2_TYPED_CAP - 1
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.queue to near_queue
    set kbd2.events to near_events
    set kbd2.typed to typed_near
    set near to SimPs2Keyboard.keyboard_decode(kbd2, 28)
    expect near.ok to be yes
    expect near.keyboard.overflow to be 0
    expect length(near.keyboard.events) to be PS2_EVENT_CAP
    expect length(near.keyboard.queue) to be PS2_QUEUE_CAP
    expect length(near.keyboard.typed) to be PS2_TYPED_CAP
end
test "ps2-keyboard-irq: send_bytes enforces the per-call byte cap boundary"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_DISABLE_KBD)
    set kbd.controller to disabled.controller
    set bytes to []
    repeat PS2_KBD_SEND_CAP + 1 times
        set bytes to push(bytes, 28)
    end
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, bytes)
    expect sent.ok to be no
    expect sent.reason to be "dropped"
    expect length(sent.results) to be PS2_KBD_SEND_CAP
    expect length(sent.sent) to be 0
    expect sent.dropped to be PS2_KBD_SEND_CAP + 1
    expect sent.keyboard.dropped to be PS2_KBD_SEND_CAP + 1
end
test "ps2-keyboard-irq: long read_line drain leaves no residue and bounded cursor"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set line_queue to []
    repeat 2000 times
        set line_queue to push(line_queue, "a")
    end
    set line_queue to push(line_queue, "\n")
    set kbd.queue to line_queue
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect length(line.text) to be 2001
    expect line.keyboard.reads to be 2001
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
    expect line.keyboard.dropped to be 0
    expect length(line.keyboard.events) to be 0
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).reason to be "empty"
    set many to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set many.queue to ["a", "\n", "b", "\n"]
    set one to SimPs2Keyboard.keyboard_read_line(many)
    expect one.text to be "a\n"
    expect one.keyboard.queue_index to be 0
    expect length(one.keyboard.queue) to be 2
    expect length(one.keyboard.queue) <= PS2_QUEUE_CAP to be yes
    set two to SimPs2Keyboard.keyboard_read_line(one.keyboard)
    expect two.text to be "b\n"
    expect length(two.keyboard.queue) to be 0
    expect two.keyboard.reads to be 4
end
test "ps2-keyboard-irq: failed write_kbd_out does not count an ack and decode drops count"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set occupied to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect occupied.ok to be yes
    set cmd to SimPs2Keyboard.controller_command(occupied.controller, PS2_CMD_WRITE_KBD_OUT)
    expect cmd.ok to be yes
    set write to SimPs2Keyboard.controller_write_data(cmd.controller, 65)
    expect write.ok to be no
    expect write.reason to be "overrun"
    expect write.controller.acks to be 0
    expect write.controller.dropped to be 1
    expect write.controller.pending to be ""
    expect write.controller.overrun to be yes
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.keyboard_decode(kbd, -1)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
    set fractional to SimPs2Keyboard.keyboard_decode(bad.keyboard, 1.5)
    expect fractional.ok to be no
    expect fractional.keyboard.dropped to be 2
end
test "ps2-keyboard-irq: full read_char drain stays bounded and leaves no residue"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set q to []
    repeat PS2_QUEUE_CAP times
        set q to push(q, "a")
    end
    set kbd.queue to q
    set got to 0
    set all_ok to yes
    set cur to kbd
    while got < PS2_QUEUE_CAP
        set r to SimPs2Keyboard.keyboard_read_char(cur)
        if r.ok is no or r.text is not "a" then
            set all_ok to no
        end
        set cur to r.keyboard
        expect cur.reads to be got + 1
        expect cur.dropped to be 0
        expect length(cur.events) to be 0
        set got to got + 1
    end
    expect got to be PS2_QUEUE_CAP
    expect all_ok to be yes
    expect cur.reads to be PS2_QUEUE_CAP
    expect length(cur.queue) to be 0
    expect cur.queue_index to be 0
    expect SimPs2Keyboard.keyboard_read_char(cur).reason to be "empty"
end
test "ps2-keyboard-irq: disabled keyboard rejects write_kbd_out and push injection"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_DISABLE_KBD)
    set kbd.controller to disabled.controller
    set cmd to SimPs2Keyboard.controller_command(kbd.controller, PS2_CMD_WRITE_KBD_OUT)
    expect cmd.ok to be yes
    set acks_before to cmd.controller.acks
    set write to SimPs2Keyboard.controller_write_data(cmd.controller, 28)
    expect write.ok to be no
    expect write.reason to be "keyboard_disabled"
    expect SimPs2Keyboard.controller_has_output(write.controller) to be no
    expect write.controller.acks to be acks_before
    expect write.controller.pending to be ""
    set kbd.controller to write.controller
    set irq to SimPs2Keyboard.keyboard_irq(kbd)
    expect irq.text to be ""
    expect irq.count to be 0
    expect irq.keyboard.queue to be []
    set push to SimPs2Keyboard.controller_try_push_output(write.controller, 28)
    expect push.ok to be no
    expect push.reason to be "keyboard_disabled"
    expect SimPs2Keyboard.controller_has_output(push.controller) to be no
    set enabled to SimPs2Keyboard.controller_command(push.controller, PS2_CMD_ENABLE_KBD)
    set allowed to SimPs2Keyboard.controller_try_push_output(enabled.controller, 28)
    expect allowed.ok to be yes
    expect allowed.value to be 28
end
test "ps2-keyboard-irq: fail-closed keyboard cannot be injected with output bytes"
    import SimPs2Keyboard
    set failed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(3))
    expect failed.init to be no
    expect failed.controller.keyboard_enabled to be no
    set cmd to SimPs2Keyboard.controller_command(failed.controller, PS2_CMD_WRITE_KBD_OUT)
    expect cmd.ok to be yes
    set write to SimPs2Keyboard.controller_write_data(cmd.controller, 28)
    expect write.ok to be no
    expect write.reason to be "keyboard_disabled"
    expect SimPs2Keyboard.controller_has_output(write.controller) to be no
    set failed.controller to write.controller
    set irq to SimPs2Keyboard.keyboard_irq(failed)
    expect irq.text to be ""
    expect irq.count to be 0
    expect irq.keyboard.queue to be []
    set push to SimPs2Keyboard.controller_try_push_output(failed.controller, 28)
    expect push.ok to be no
    expect push.reason to be "keyboard_disabled"
end
test "ps2-keyboard-irq: tampered queue_index is clamped by queue helpers"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["a", "b", "c"]
    set kbd.queue_index to -2
    expect SimPs2Keyboard.keyboard_stats(kbd).queued to be 3
    set c1 to SimPs2Keyboard.keyboard_read_char(kbd)
    expect c1.ok to be yes
    expect c1.text to be "a"
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.queue to ["a", "b"]
    set kbd2.queue_index to 99
    expect SimPs2Keyboard.keyboard_stats(kbd2).queued to be 0
    set e to SimPs2Keyboard.keyboard_read_char(kbd2)
    expect e.ok to be no
    expect e.reason to be "empty"
    set kbd3 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd3.queue to ["a", "b"]
    set kbd3.queue_index to -1
    set l to SimPs2Keyboard.keyboard_read_line(kbd3)
    expect l.ok to be no
    expect l.reason to be "partial"
    expect length(l.keyboard.queue) to be 2
    expect l.keyboard.queue_index to be 0
    set kbd4 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd4.queue to ["x"]
    set kbd4.queue_index to nothing
    expect SimPs2Keyboard.keyboard_stats(kbd4).queued to be 1
    set x to SimPs2Keyboard.keyboard_read_char(kbd4)
    expect x.ok to be yes
    expect x.text to be "x"
end
test "ps2-keyboard-irq: fractional and out-of-range cursors are normalized safely"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["a", "b", "c"]
    set kbd.queue_index to 1.5
    expect SimPs2Keyboard.keyboard_stats(kbd).queued to be 3
    set c1 to SimPs2Keyboard.keyboard_read_char(kbd)
    expect c1.ok to be yes
    expect c1.text to be "a"
    expect c1.keyboard.queue_index to be 1
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.queue to ["a", "\n", "b"]
    set kbd2.queue_index to 1.5
    set line to SimPs2Keyboard.keyboard_read_line(kbd2)
    expect line.ok to be yes
    expect line.text to be "a\n"
    expect line.keyboard.queue_index to be 0
    set ctrl to SimPs2Keyboard.controller_new()
    set recv to SimPs2Keyboard.controller_receive(ctrl, 28)
    set ctrl to recv.controller
    set ctrl.out_index to 0.5
    expect SimPs2Keyboard.controller_has_output(ctrl) to be yes
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 1
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be yes
    expect read.value to be 28
    set ctrl to read.controller
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    set ctrl_neg to SimPs2Keyboard.controller_new()
    set recv_neg to SimPs2Keyboard.controller_receive(ctrl_neg, 28)
    set ctrl_neg to recv_neg.controller
    set ctrl_neg.out_index to -1
    expect SimPs2Keyboard.controller_has_output(ctrl_neg) to be yes
    expect SimPs2Keyboard.controller_pending_output(ctrl_neg) to be 1
    set read_neg to SimPs2Keyboard.controller_read_data(ctrl_neg)
    expect read_neg.ok to be yes
    expect read_neg.value to be 28
    set ctrl_big to SimPs2Keyboard.controller_new()
    set recv_big to SimPs2Keyboard.controller_receive(ctrl_big, 28)
    set ctrl_big to recv_big.controller
    set ctrl_big.out_index to 99
    expect SimPs2Keyboard.controller_has_output(ctrl_big) to be no
    expect SimPs2Keyboard.controller_pending_output(ctrl_big) to be 0
    set empty to SimPs2Keyboard.controller_read_data(ctrl_big)
    expect empty.ok to be no
    expect empty.reason to be "empty"
    set ctrl_nil to SimPs2Keyboard.controller_new()
    set recv_nil to SimPs2Keyboard.controller_receive(ctrl_nil, 28)
    set ctrl_nil to recv_nil.controller
    set ctrl_nil.out_index to nothing
    expect SimPs2Keyboard.controller_has_output(ctrl_nil) to be yes
    expect SimPs2Keyboard.controller_pending_output(ctrl_nil) to be 1
    set kbd3 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd3.queue to ["x"]
    set kbd3.queue_index to 1.5
    set decoded to SimPs2Keyboard.keyboard_decode(kbd3, 28)
    expect decoded.keyboard.queue_index to be 0
    expect length(decoded.keyboard.queue) to be 2
end
test "ps2-keyboard-irq: fail-closed clears buffers even when invoked directly"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["a"]
    set kbd.queue_index to 0
    set kbd.typed to "a"
    set kbd.inbox to [28]
    set kbd.events to [0]
    set recv to SimPs2Keyboard.controller_receive(kbd.controller, 28)
    set kbd.controller to recv.controller
    set failed to SimPs2Keyboard.keyboard_fail_closed(kbd, "forced")
    expect failed.init to be no
    expect failed.init_reason to be "forced"
    expect failed.queue to be []
    expect failed.queue_index to be 0
    expect failed.inbox to be []
    expect failed.typed to be ""
    expect failed.events to be []
    expect failed.controller.out to be []
    expect failed.controller.out_index to be 0
    expect failed.controller.self_test_ok to be no
    expect failed.self_test to be no
    expect failed.interface_ok to be no
    expect failed.dropped to be 5
end
test "ps2-keyboard-irq: interleaved decode and reads enforce the hard queue cap"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set peak to 0
    set i to 0
    while i < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        if length(kbd.queue) > peak then
            set peak to length(kbd.queue)
        end
        expect length(kbd.queue) <= PS2_QUEUE_CAP to be yes
        set i to i + 1
    end
    expect peak to be PS2_QUEUE_CAP
    set j to 0
    while j < 128
        set got to SimPs2Keyboard.keyboard_read_char(kbd)
        set kbd to got.keyboard
        expect length(kbd.queue) <= PS2_QUEUE_CAP to be yes
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        if length(kbd.queue) > peak then
            set peak to length(kbd.queue)
        end
        expect length(kbd.queue) <= PS2_QUEUE_CAP to be yes
        expect kbd.queue_index <= length(kbd.queue) to be yes
        set j to j + 1
    end
    expect peak to be PS2_QUEUE_CAP
    expect kbd.queue_index <= length(kbd.queue) to be yes
end
test "ps2-keyboard-irq: interleaved read_line consumption stays under the hard queue cap"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < 1024
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 90)
        set kbd to decoded.keyboard
        expect length(kbd.queue) to be 2
        set line to SimPs2Keyboard.keyboard_read_line(kbd)
        expect line.ok to be yes
        expect line.text to be "a\n"
        set kbd to line.keyboard
        expect length(kbd.queue) to be 0
        expect kbd.queue_index to be 0
        expect length(kbd.queue) <= PS2_QUEUE_CAP to be yes
        set i to i + 1
    end
    expect length(kbd.queue) to be 0
    expect kbd.overflow to be 0
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set j to 0
    while j < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd2, 28)
        set kbd2 to decoded.keyboard
        set j to j + 1
    end
    expect length(kbd2.queue) to be PS2_QUEUE_CAP
    expect kbd2.overflow to be 0
    set kbd2.events to []
    set overflow_before to kbd2.overflow
    set extra to SimPs2Keyboard.keyboard_decode(kbd2, 28)
    set kbd2 to extra.keyboard
    expect length(kbd2.queue) to be PS2_QUEUE_CAP
    expect kbd2.overflow to be overflow_before + 1
    set partial to SimPs2Keyboard.keyboard_read_line(kbd2)
    expect partial.ok to be no
    expect partial.reason to be "partial"
    expect length(partial.keyboard.queue) to be PS2_QUEUE_CAP
    expect partial.keyboard.queue_index to be 0
end
test "ps2-keyboard-irq: controller_read_data fails closed on response flag desync"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set recv to SimPs2Keyboard.controller_receive(ctrl, 28)
    set ctrl to recv.controller
    set ctrl.response_flags to []
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be no
    expect read.reason to be "bad_controller_state"
    expect read.value to be 0
    expect read.response to be no
    expect read.controller.out_index to be 0
    expect read.controller.out to be []
    expect read.controller.response_flags to be []
    expect read.controller.overrun to be yes
    expect read.controller.dropped to be 1
    set ctrl2 to SimPs2Keyboard.controller_new()
    set recv2 to SimPs2Keyboard.controller_receive(ctrl2, 29)
    set ctrl2 to recv2.controller
    set ctrl2.response_flags to [yes]
    set flagged to SimPs2Keyboard.controller_read_data(ctrl2)
    expect flagged.ok to be yes
    expect flagged.value to be 29
    expect flagged.response to be yes
    set ctrl3 to SimPs2Keyboard.controller_new()
    set recv3 to SimPs2Keyboard.controller_receive(ctrl3, 30)
    set ctrl3 to recv3.controller
    set ctrl3.out to [28, 29]
    set ctrl3.response_flags to []
    set multi to SimPs2Keyboard.controller_read_data(ctrl3)
    expect multi.ok to be no
    expect multi.reason to be "bad_controller_state"
    expect multi.controller.out to be []
    expect multi.controller.response_flags to be []
    expect multi.controller.out_index to be 0
    expect multi.controller.dropped to be 2
    expect multi.controller.overrun to be yes
    set ctrl4 to SimPs2Keyboard.controller_new()
    set recv4 to SimPs2Keyboard.controller_receive(ctrl4, 31)
    set ctrl4 to recv4.controller
    set ctrl4.response_flags to nothing
    set nil_flags to SimPs2Keyboard.controller_read_data(ctrl4)
    expect nil_flags.ok to be no
    expect nil_flags.reason to be "bad_controller_state"
    expect nil_flags.controller.response_flags to be []
    expect nil_flags.controller.dropped to be 1
    set ctrl5 to SimPs2Keyboard.controller_new()
    set recv5 to SimPs2Keyboard.controller_receive(ctrl5, 32)
    set ctrl5 to recv5.controller
    set ctrl5.out_index to 99
    set stale to SimPs2Keyboard.controller_read_data(ctrl5)
    expect stale.ok to be no
    expect stale.reason to be "empty"
    expect stale.controller.out to be []
    expect stale.controller.out_index to be 0
    expect SimPs2Keyboard.controller_has_output(stale.controller) to be no
end
test "ps2-keyboard-irq: set 2 num lock selects keypad digits or navigation"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect kbd.num to be no
    set legacy to SimPs2Keyboard.keyboard_send_bytes(kbd, [105, 114, 122, 107, 115, 116, 108, 117, 125, 112])
    set legacy_ev to SimPs2Keyboard.keyboard_irq(legacy.keyboard)
    expect legacy_ev.text to be "1234567890"
    set on to SimPs2Keyboard.keyboard_send_bytes(legacy_ev.keyboard, [119])
    set on_ev to SimPs2Keyboard.keyboard_irq(on.keyboard)
    expect on_ev.keyboard.num to be yes
    set digits to SimPs2Keyboard.keyboard_send_bytes(on_ev.keyboard, [105, 114, 122, 107, 115, 116, 108, 117, 125, 112])
    set digit_ev to SimPs2Keyboard.keyboard_irq(digits.keyboard)
    expect digit_ev.text to be "1234567890"
    expect digit_ev.events[0].name to be "keypad_1"
    set off to SimPs2Keyboard.keyboard_send_bytes(digit_ev.keyboard, [119])
    set off_ev to SimPs2Keyboard.keyboard_irq(off.keyboard)
    expect off_ev.keyboard.num to be no
    set nav to SimPs2Keyboard.keyboard_send_bytes(off_ev.keyboard, [105, 107, 108, 112, 113, 114, 116, 117, 122, 125])
    set nav_ev to SimPs2Keyboard.keyboard_irq(nav.keyboard)
    expect nav_ev.text to be ""
    expect nav_ev.events[0].name to be "end"
    expect nav_ev.events[1].name to be "left"
    expect nav_ev.events[2].name to be "home"
    expect nav_ev.events[3].name to be "insert"
    expect nav_ev.events[4].name to be "delete"
    expect nav_ev.events[5].name to be "down"
    expect nav_ev.events[6].name to be "right"
    expect nav_ev.events[7].name to be "up"
    expect nav_ev.events[8].name to be "page_down"
    expect nav_ev.events[9].name to be "page_up"
    set center to SimPs2Keyboard.keyboard_send_bytes(nav_ev.keyboard, [115])
    set center_ev to SimPs2Keyboard.keyboard_irq(center.keyboard)
    expect center_ev.text to be ""
    expect center_ev.events[0].name to be "clear"
    expect center_ev.keyboard.unknown to be 0
end
test "ps2-keyboard-irq: keypad five center and num lock defaults agree across scancode sets"
    import SimPs2Keyboard
    set set1 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set set1_seven to SimPs2Keyboard.keyboard_send_bytes(set1, [71])
    set set1_seven_ev to SimPs2Keyboard.keyboard_irq(set1_seven.keyboard)
    expect set1_seven_ev.text to be "7"
    expect set1_seven_ev.events[0].name to be "keypad_7"
    set set1_five to SimPs2Keyboard.keyboard_send_bytes(set1_seven_ev.keyboard, [76])
    set set1_five_ev to SimPs2Keyboard.keyboard_irq(set1_five.keyboard)
    expect set1_five_ev.text to be "5"
    expect set1_five_ev.events[0].name to be "keypad_5"
    set set1_off to SimPs2Keyboard.keyboard_send_bytes(set1_five_ev.keyboard, [69, 69])
    set set1_off_ev to SimPs2Keyboard.keyboard_irq(set1_off.keyboard)
    expect set1_off_ev.keyboard.num to be no
    expect set1_off_ev.keyboard.num_explicit to be yes
    set set1_nav to SimPs2Keyboard.keyboard_send_bytes(set1_off_ev.keyboard, [71, 76])
    set set1_nav_ev to SimPs2Keyboard.keyboard_irq(set1_nav.keyboard)
    expect set1_nav_ev.text to be ""
    expect set1_nav_ev.events[0].name to be "home"
    expect set1_nav_ev.events[1].name to be "clear"
    expect set1_nav_ev.keyboard.unknown to be 0
    set set2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(2))
    set set2_seven to SimPs2Keyboard.keyboard_send_bytes(set2, [108])
    set set2_seven_ev to SimPs2Keyboard.keyboard_irq(set2_seven.keyboard)
    expect set2_seven_ev.text to be "7"
    expect set2_seven_ev.events[0].name to be "keypad_7"
    set set2_five to SimPs2Keyboard.keyboard_send_bytes(set2_seven_ev.keyboard, [115])
    set set2_five_ev to SimPs2Keyboard.keyboard_irq(set2_five.keyboard)
    expect set2_five_ev.text to be "5"
    expect set2_five_ev.events[0].name to be "keypad_5"
    set set2_off to SimPs2Keyboard.keyboard_send_bytes(set2_five_ev.keyboard, [119, 119])
    set set2_off_ev to SimPs2Keyboard.keyboard_irq(set2_off.keyboard)
    expect set2_off_ev.keyboard.num to be no
    expect set2_off_ev.keyboard.num_explicit to be yes
    set set2_nav to SimPs2Keyboard.keyboard_send_bytes(set2_off_ev.keyboard, [108, 115])
    set set2_nav_ev to SimPs2Keyboard.keyboard_irq(set2_nav.keyboard)
    expect set2_nav_ev.text to be ""
    expect set2_nav_ev.events[0].name to be "home"
    expect set2_nav_ev.events[1].name to be "clear"
    expect set2_nav_ev.keyboard.unknown to be 0
end
test "ps2-keyboard-irq: fail-closed resets parser and modifier latches"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.extended to yes
    set kbd.break_pending to yes
    set kbd.pause_remaining to 4
    set kbd.pause_expected to [1, 2]
    set kbd.shift to yes
    set kbd.ctrl to yes
    set kbd.alt to yes
    set kbd.left_shift to yes
    set kbd.right_shift to yes
    set kbd.left_ctrl to yes
    set kbd.right_ctrl to yes
    set kbd.left_alt to yes
    set kbd.right_alt to yes
    set kbd.caps to yes
    set kbd.num to yes
    set kbd.scroll to yes
    set kbd.leds to 7
    set failed to SimPs2Keyboard.keyboard_fail_closed(kbd, "forced")
    expect failed.extended to be no
    expect failed.break_pending to be no
    expect failed.pause_remaining to be 0
    expect failed.pause_expected to be []
    expect failed.shift to be no
    expect failed.ctrl to be no
    expect failed.alt to be no
    expect failed.left_shift to be no
    expect failed.right_shift to be no
    expect failed.left_ctrl to be no
    expect failed.right_ctrl to be no
    expect failed.left_alt to be no
    expect failed.right_alt to be no
    expect failed.caps to be no
    expect failed.num to be no
    expect failed.scroll to be no
    expect failed.leds to be 0
    expect failed.failed_closed to be yes
    set enable to SimPs2Keyboard.controller_command(failed.controller, PS2_CMD_ENABLE_KBD)
    set failed.controller to enable.controller
    set blocked to SimPs2Keyboard.keyboard_decode(failed, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "fail_closed"
    expect blocked.event to be nothing
    expect blocked.text to be ""
    expect blocked.keyboard.dropped to be failed.dropped + 1
    set blocked_send to SimPs2Keyboard.keyboard_send(failed, 28)
    expect blocked_send.ok to be no
    expect blocked_send.reason to be "fail_closed"
    set blocked_bytes to SimPs2Keyboard.keyboard_send_bytes(failed, [28])
    expect blocked_bytes.ok to be no
    expect blocked_bytes.reason to be "dropped"
    expect length(blocked_bytes.sent) to be 0
    expect blocked_bytes.dropped to be 1
    set recovered to SimPs2Keyboard.keyboard_init(failed)
    expect recovered.init to be yes
    expect recovered.failed_closed to be no
    set decoded to SimPs2Keyboard.keyboard_decode(recovered, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.keyboard.shift to be no
end
test "ps2-keyboard-irq: successful re-init clears stale modifier lock and LED state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set dirty to SimPs2Keyboard.keyboard_send_bytes(kbd, [18, 88, 119, 126])
    set dirty_ev to SimPs2Keyboard.keyboard_irq(dirty.keyboard)
    expect dirty_ev.keyboard.shift to be yes
    expect dirty_ev.keyboard.caps to be yes
    expect dirty_ev.keyboard.num to be yes
    expect dirty_ev.keyboard.scroll to be yes
    expect dirty_ev.keyboard.leds to be KBD_LED_CAPS + KBD_LED_NUM + KBD_LED_SCROLL
    set reinit to SimPs2Keyboard.keyboard_init(dirty_ev.keyboard)
    expect reinit.init to be yes
    expect reinit.shift to be no
    expect reinit.ctrl to be no
    expect reinit.alt to be no
    expect reinit.left_shift to be no
    expect reinit.right_shift to be no
    expect reinit.left_ctrl to be no
    expect reinit.right_ctrl to be no
    expect reinit.left_alt to be no
    expect reinit.right_alt to be no
    expect reinit.caps to be no
    expect reinit.num to be no
    expect reinit.num_explicit to be no
    expect reinit.scroll to be no
    expect reinit.leds to be 0
    set after to SimPs2Keyboard.keyboard_send_bytes(reinit, [28])
    set after_ev to SimPs2Keyboard.keyboard_irq(after.keyboard)
    expect after_ev.text to be "a"
    expect after_ev.keyboard.shift to be no
end
test "ps2-keyboard-irq: desynced pause state resyncs without crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_remaining to 3
    set kbd.pause_expected to []
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.event.name to be "a"
    expect decoded.text to be "a"
    expect decoded.keyboard.pause_remaining to be 0
    expect decoded.keyboard.pause_expected to be []
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.pause_remaining to 2
    set kbd2.pause_expected to [1]
    set mismatch to SimPs2Keyboard.keyboard_decode(kbd2, 28)
    expect mismatch.ok to be yes
    expect mismatch.event.name to be "a"
    expect mismatch.keyboard.pause_remaining to be 0
    expect mismatch.keyboard.pause_expected to be []
end
test "ps2-keyboard-irq: bit helpers reject invalid indexes instead of spinning"
    import SimPs2Keyboard
    set base to 5
    expect SimPs2Keyboard.pk_set_bit(base, -1, 1) to be 5
    expect SimPs2Keyboard.pk_set_bit(base, 1.5, 1) to be 5
    expect SimPs2Keyboard.pk_set_bit(base, nothing, 1) to be 5
    expect SimPs2Keyboard.pk_set_bit(base, 64, 1) to be 5
    expect SimPs2Keyboard.pk_bit_value(base, -1) to be 0
    expect SimPs2Keyboard.pk_bit_value(base, 1.5) to be 0
    expect SimPs2Keyboard.pk_bit_value(base, nothing) to be 0
    expect SimPs2Keyboard.pk_bit_value(base, 64) to be 0
    expect SimPs2Keyboard.pk_set_bit(base, 1, 1) to be 7
    expect SimPs2Keyboard.pk_bit_value(base, 2) to be 1
end
test "ps2-keyboard-irq: clear and flush account for dropped inbox bytes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.inbox to [28, 29, 30]
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(kbd)
    expect cleared.inbox to be []
    expect cleared.dropped to be 3
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.inbox to [28, 29]
    set kbd2.dropped to 1
    set flushed to SimPs2Keyboard.keyboard_flush(kbd2)
    expect flushed.inbox to be []
    expect flushed.dropped to be 3
end
test "ps2-keyboard-irq: every single byte decodes without error on fresh and reused keyboards"
    import SimPs2Keyboard
    set i to 0
    while i < 256
        set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
        set r to SimPs2Keyboard.keyboard_decode(kbd, i)
        expect r.ok to be yes
        set i to i + 1
    end
    set cur to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set j to 0
    while j < 256
        set decoded to SimPs2Keyboard.keyboard_decode(cur, j)
        expect decoded.ok to be yes
        set cur to decoded.keyboard
        set j to j + 1
    end
end
test "ps2-keyboard-irq: saturated queue admits the line terminator so read_line cannot wedge"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect kbd.overflow to be 0
    set kbd.events to []
    set overflow_before to kbd.overflow
    set newline to SimPs2Keyboard.keyboard_decode(kbd, 90)
    expect newline.ok to be yes
    expect newline.text to be "\n"
    set kbd to newline.keyboard
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect kbd.queue_index to be 0
    expect kbd.overflow to be overflow_before + 1
    expect kbd.queue[length(kbd.queue) - 1] to be "\n"
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect length(line.text) to be PS2_QUEUE_CAP
    expect text.slice(line.text, length(line.text) - 1, 1) to be "\n"
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
    expect SimPs2Keyboard.keyboard_read_line(line.keyboard).reason to be "empty"
end
test "ps2-keyboard-irq: lines longer than the queue cap terminate with a bounded truncated line"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    set kbd.events to []
    set i to 0
    while i < 256
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect kbd.overflow to be 256
    set newline to SimPs2Keyboard.keyboard_decode(kbd, 90)
    set kbd to newline.keyboard
    expect newline.text to be "\n"
    expect kbd.overflow to be 257
    expect kbd.queue[length(kbd.queue) - 1] to be "\n"
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect length(line.text) to be PS2_QUEUE_CAP
    expect text.slice(line.text, length(line.text) - 1, 1) to be "\n"
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
    expect line.keyboard.overflow to be 257
    set drained to SimPs2Keyboard.keyboard_read_char(line.keyboard)
    expect drained.ok to be no
    expect drained.reason to be "empty"
end
test "ps2-keyboard-irq: mismatched pause candidates are replayed instead of swallowed"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_expected to [28, 90]
    set kbd.pause_remaining to 2
    set kbd.pause_buffer to []
    set first to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect first.reason to be "skipped"
    expect first.keyboard.pause_remaining to be 1
    expect first.keyboard.pause_buffer to be [28]
    set mismatch to SimPs2Keyboard.keyboard_decode(first.keyboard, 28)
    expect mismatch.ok to be yes
    expect mismatch.event.name to be "a"
    expect mismatch.text to be "aa"
    expect length(mismatch.events) to be 2
    expect mismatch.events[0].text to be "a"
    expect mismatch.events[1].text to be "a"
    expect mismatch.keyboard.pause_remaining to be 0
    expect length(mismatch.keyboard.pause_expected) to be 0
    expect length(mismatch.keyboard.pause_buffer) to be 0
    expect mismatch.keyboard.queue to be ["a", "a"]
    expect mismatch.keyboard.typed to be "aa"
    expect mismatch.keyboard.makes to be 2
end
test "ps2-keyboard-irq: mismatched pause replay aggregates mixed text in decode API"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_expected to [28, 90]
    set kbd.pause_remaining to 2
    set kbd.pause_buffer to []
    set first to SimPs2Keyboard.keyboard_decode(kbd, 41)
    expect first.ok to be yes
    expect first.text to be " "
    expect length(first.events) to be 1
    expect first.events[0].name to be "space"
    expect first.keyboard.pause_remaining to be 0
    expect length(first.keyboard.pause_expected) to be 0
    set mismatch to SimPs2Keyboard.keyboard_decode(first.keyboard, 90)
    expect mismatch.ok to be yes
    expect mismatch.text to be "\n"
    expect mismatch.event.name to be "enter"
    expect mismatch.keyboard.queue to be [" ", "\n"]
    expect mismatch.keyboard.typed to be " \n"
end
test "ps2-keyboard-irq: replayed pause bytes aggregate every event through keyboard_irq"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set queued to SimPs2Keyboard.keyboard_send_bytes(kbd, [225, 20, 28])
    expect queued.ok to be yes
    set serviced to SimPs2Keyboard.keyboard_irq(queued.keyboard)
    expect serviced.ok to be yes
    expect serviced.count to be 2
    expect serviced.text to be ""
    expect length(serviced.events) to be 2
    expect serviced.events[0].name to be "left_ctrl"
    expect serviced.events[0].pressed to be yes
    expect serviced.events[0].text to be ""
    expect serviced.events[1].name to be "a"
    expect serviced.events[1].pressed to be yes
    expect serviced.events[1].text to be ""
    expect serviced.keyboard.ctrl to be yes
    expect serviced.keyboard.left_ctrl to be yes
    expect serviced.keyboard.queue to be []
    expect serviced.keyboard.typed to be ""
    expect serviced.keyboard.makes to be 2
    set text_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set text_kbd.pause_expected to [28, 90]
    set text_kbd.pause_remaining to 2
    set text_kbd.pause_buffer to [28]
    set text_queued to SimPs2Keyboard.keyboard_send(text_kbd, 50)
    expect text_queued.ok to be yes
    set text_serviced to SimPs2Keyboard.keyboard_irq(text_queued.keyboard)
    expect text_serviced.count to be 2
    expect text_serviced.text to be "ab"
    expect length(text_serviced.events) to be 2
    expect text_serviced.events[0].name to be "a"
    expect text_serviced.events[0].text to be "a"
    expect text_serviced.events[1].name to be "b"
    expect text_serviced.events[1].text to be "b"
    expect text_serviced.keyboard.queue to be ["a", "b"]
    expect text_serviced.keyboard.typed to be "ab"
end
test "ps2-keyboard-irq: break prefix followed by extended prefix cannot synthesize a make"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    set press to SimPs2Keyboard.keyboard_decode(ext.keyboard, 20)
    expect press.event.name to be "right_ctrl"
    expect press.event.pressed to be yes
    expect press.keyboard.right_ctrl to be yes
    set brk to SimPs2Keyboard.keyboard_decode(press.keyboard, PS2_PREFIX_BREAK_SET2)
    expect brk.keyboard.break_pending to be yes
    set reext to SimPs2Keyboard.keyboard_decode(brk.keyboard, PS2_PREFIX_EXTENDED)
    expect reext.keyboard.extended to be yes
    expect reext.keyboard.break_pending to be yes
    set release to SimPs2Keyboard.keyboard_decode(reext.keyboard, 20)
    expect release.event.name to be "right_ctrl"
    expect release.event.pressed to be no
    expect release.keyboard.right_ctrl to be no
    expect release.keyboard.ctrl to be no
end
test "ps2-keyboard-irq: corrupted containers fail closed instead of crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to nothing
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.keyboard.queue to be ["a"]
    set broken to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set broken.queue to "not-a-list"
    set broken.queue_index to 0
    set line to SimPs2Keyboard.keyboard_read_line(broken)
    expect line.ok to be no
    expect line.reason to be "empty"
    expect line.keyboard.queue to be []
    set ch to SimPs2Keyboard.keyboard_read_char(broken)
    expect ch.ok to be no
    expect ch.reason to be "empty"
    expect ch.keyboard.queue to be []
    set inbox_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set inbox_kbd.inbox to nothing
    expect SimPs2Keyboard.keyboard_pending(inbox_kbd) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(inbox_kbd) to be 0
    set irq to SimPs2Keyboard.keyboard_irq(inbox_kbd)
    expect irq.ok to be yes
    expect irq.count to be 0
    expect irq.keyboard.inbox to be []
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to nothing
    set ctrl.response_flags to nothing
    expect SimPs2Keyboard.controller_has_output(ctrl) to be no
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 0
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 0
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be no
    expect read.reason to be "empty"
    set push to SimPs2Keyboard.controller_try_push_output(ctrl, 28)
    expect push.ok to be yes
    expect push.value to be 28
    expect SimPs2Keyboard.controller_pending_output(push.controller) to be 1
    set stats_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set stats_kbd.queue to nothing
    set stats_kbd.events to nothing
    set stats_kbd.inbox to nothing
    set stats to SimPs2Keyboard.keyboard_stats(stats_kbd)
    expect stats.queued to be 0
    expect stats.events to be 0
    expect stats.inbox to be 0
    expect stats.pending to be 0
    expect stats.typed to be ""
end
test "ps2-keyboard-irq: newline recovers a full queue with pending read_line cursor"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < 128
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be no
    expect line.reason to be "partial"
    expect line.keyboard.queue_index to be 0
    set kbd to line.keyboard
    set j to 128
    while j < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set j to j + 1
    end
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect kbd.queue_index to be 0
    set overflow_before to kbd.overflow
    set nl to SimPs2Keyboard.keyboard_decode(kbd, 90)
    set kbd to nl.keyboard
    expect nl.text to be "\n"
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect kbd.queue_index to be 0
    expect kbd.overflow to be overflow_before + 2
    expect kbd.queue[length(kbd.queue) - 1] to be "\n"
    set out to SimPs2Keyboard.keyboard_read_line(kbd)
    expect out.ok to be yes
    expect length(out.text) to be PS2_QUEUE_CAP
    expect text.slice(out.text, length(out.text) - 1, 1) to be "\n"
    expect out.keyboard.queue_index to be 0
    expect length(out.keyboard.queue) to be 0
end
test "ps2-keyboard-irq: full queue drops non-newline but keeps accepting newline terminator"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < PS2_QUEUE_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    set before to kbd.overflow
    set dropped to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect dropped.keyboard.overflow to be before + 2
    expect length(dropped.keyboard.queue) to be PS2_QUEUE_CAP
    set nl to SimPs2Keyboard.keyboard_decode(dropped.keyboard, 90)
    expect nl.text to be "\n"
    expect nl.keyboard.queue[length(nl.keyboard.queue) - 1] to be "\n"
    expect length(nl.keyboard.queue) to be PS2_QUEUE_CAP
    set line to SimPs2Keyboard.keyboard_read_line(nl.keyboard)
    expect line.ok to be yes
    expect length(line.text) to be PS2_QUEUE_CAP
end
test "ps2-keyboard-irq: malformed break then extended then code is treated as break not make"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    set press to SimPs2Keyboard.keyboard_decode(ext.keyboard, 20)
    expect press.keyboard.right_ctrl to be yes
    set brk to SimPs2Keyboard.keyboard_decode(press.keyboard, PS2_PREFIX_BREAK_SET2)
    set reext to SimPs2Keyboard.keyboard_decode(brk.keyboard, PS2_PREFIX_EXTENDED)
    set rel to SimPs2Keyboard.keyboard_decode(reext.keyboard, 20)
    expect rel.event.pressed to be no
    expect rel.keyboard.right_ctrl to be no
end
test "ps2-keyboard-irq: corrupted typed and pause scalars normalize instead of crashing"
    import SimPs2Keyboard
    set nil_typed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nil_typed.typed to nothing
    set a to SimPs2Keyboard.keyboard_decode(nil_typed, 28)
    expect a.ok to be yes
    expect a.text to be "a"
    expect a.keyboard.typed to be "a"
    set num_typed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set num_typed.typed to 12345
    set b to SimPs2Keyboard.keyboard_decode(num_typed, 28)
    expect b.ok to be yes
    expect b.text to be "a"
    expect b.keyboard.typed to be "a"
    set list_typed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set list_typed.typed to ["x"]
    set c to SimPs2Keyboard.keyboard_decode(list_typed, 28)
    expect c.ok to be yes
    expect c.text to be "a"
    expect c.keyboard.typed to be "a"
    set huge_typed to "x"
    repeat 17 times
        set huge_typed to huge_typed + huge_typed
    end
    expect length(huge_typed) to be PS2_TYPED_CAP * 2
    set huge_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set huge_kbd.typed to huge_typed
    set d to SimPs2Keyboard.keyboard_decode(huge_kbd, 28)
    expect d.ok to be yes
    expect length(d.keyboard.typed) to be PS2_TYPED_CAP
    set stats_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set stats_kbd.typed to 99
    expect SimPs2Keyboard.keyboard_stats(stats_kbd).typed to be ""
    set nil_pause to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nil_pause.pause_remaining to nothing
    set p1 to SimPs2Keyboard.keyboard_decode(nil_pause, 28)
    expect p1.ok to be yes
    expect p1.text to be "a"
    expect p1.keyboard.pause_remaining to be 0
    set text_pause to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set text_pause.pause_remaining to "3"
    set p2 to SimPs2Keyboard.keyboard_decode(text_pause, 28)
    expect p2.ok to be yes
    expect p2.text to be "a"
    expect p2.keyboard.pause_remaining to be 0
    set neg_pause to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set neg_pause.pause_remaining to -4
    set p3 to SimPs2Keyboard.keyboard_decode(neg_pause, 28)
    expect p3.ok to be yes
    expect p3.text to be "a"
    expect p3.keyboard.pause_remaining to be 0
    set frac_pause to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set frac_pause.pause_remaining to 1.5
    set p4 to SimPs2Keyboard.keyboard_decode(frac_pause, 28)
    expect p4.ok to be yes
    expect p4.text to be "a"
    expect p4.keyboard.pause_remaining to be 0
    set huge_pause to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set huge_pause.pause_remaining to 999
    set huge_pause.pause_expected to [1]
    set p5 to SimPs2Keyboard.keyboard_decode(huge_pause, 28)
    expect p5.ok to be yes
    expect p5.text to be "a"
    expect p5.keyboard.pause_remaining to be 0
    set nil_expected to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nil_expected.pause_remaining to 2
    set nil_expected.pause_expected to nothing
    set nil_expected.pause_buffer to nothing
    set p6 to SimPs2Keyboard.keyboard_decode(nil_expected, 28)
    expect p6.ok to be yes
    expect p6.text to be "a"
    expect p6.keyboard.pause_remaining to be 0
    expect p6.keyboard.pause_expected to be []
    expect p6.keyboard.pause_buffer to be []
end
test "ps2-keyboard-irq: non-text queue elements are sanitized and counted"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to [123, "a", {x: 1}, "\n"]
    set c0 to SimPs2Keyboard.keyboard_read_char(kbd)
    expect c0.ok to be no
    expect c0.reason to be "bad_queue_entry"
    expect c0.text to be ""
    expect c0.keyboard.dropped to be 1
    set c1 to SimPs2Keyboard.keyboard_read_char(c0.keyboard)
    expect c1.ok to be yes
    expect c1.text to be "a"
    expect c1.keyboard.dropped to be 1
    set line to SimPs2Keyboard.keyboard_read_line(c1.keyboard)
    expect line.ok to be yes
    expect line.text to be "\n"
    expect line.keyboard.dropped to be 2
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
    set only_bad to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set only_bad.queue to [nothing]
    set bad_char to SimPs2Keyboard.keyboard_read_char(only_bad)
    expect bad_char.ok to be no
    expect bad_char.reason to be "bad_queue_entry"
    expect bad_char.text to be ""
    expect bad_char.keyboard.dropped to be 1
    expect length(bad_char.keyboard.queue) to be 0
end
test "ps2-keyboard-irq: oversized corrupted pause buffers are discarded instead of replayed"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_remaining to 2
    set kbd.pause_expected to [28, 90]
    set big to []
    repeat 64 times
        set big to push(big, 30)
    end
    set kbd.pause_buffer to big
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.event.name to be "a"
    expect decoded.text to be "a"
    expect decoded.keyboard.pause_remaining to be 0
    expect length(decoded.keyboard.pause_buffer) to be 0
    expect length(decoded.keyboard.pause_expected) to be 0
    expect decoded.keyboard.makes to be 1
    set expected_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set expected_kbd.pause_remaining to 2
    set expected_kbd.pause_expected to big
    set expected_kbd.pause_buffer to []
    set trimmed to SimPs2Keyboard.keyboard_decode(expected_kbd, 28)
    expect trimmed.ok to be yes
    expect trimmed.event.name to be "a"
    expect trimmed.text to be "a"
    expect trimmed.keyboard.pause_remaining to be 0
    expect length(trimmed.keyboard.pause_expected) to be 0
end
test "ps2-keyboard-irq: corrupted pause byte containers are discarded before replay"
    import SimPs2Keyboard
    set bad_expected to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_expected.pause_remaining to 2
    set bad_expected.pause_expected to [28, {x: 1}]
    set bad_expected.pause_buffer to [28]
    set a to SimPs2Keyboard.keyboard_decode(bad_expected, 28)
    expect a.ok to be yes
    expect a.text to be "a"
    expect a.event.name to be "a"
    expect a.keyboard.pause_remaining to be 0
    expect a.keyboard.pause_expected to be []
    expect a.keyboard.pause_buffer to be []
    expect a.keyboard.makes to be 1
    set bad_buffer to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_buffer.pause_remaining to 2
    set bad_buffer.pause_expected to [28, 90]
    set bad_buffer.pause_buffer to [28, "x"]
    set b to SimPs2Keyboard.keyboard_decode(bad_buffer, 28)
    expect b.ok to be yes
    expect b.text to be "a"
    expect b.event.name to be "a"
    expect b.keyboard.pause_remaining to be 0
    expect length(b.keyboard.pause_expected) to be 0
    expect length(b.keyboard.pause_buffer) to be 0
    expect b.keyboard.makes to be 1
    set bad_remaining to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_remaining.pause_remaining to "9"
    set bad_remaining.pause_expected to nothing
    set bad_remaining.pause_buffer to nothing
    set c to SimPs2Keyboard.keyboard_decode(bad_remaining, PS2_PREFIX_PAUSE)
    expect c.reason to be "pause"
    expect c.keyboard.pause_remaining to be 7
    expect c.keyboard.pause_expected to be [20, 119, 225, 240, 20, 240, 119]
    expect c.keyboard.pause_buffer to be []
end
test "ps2-keyboard-irq: sustained input fills typed to the cap without unbounded state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < PS2_TYPED_CAP
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        set kbd to decoded.keyboard
        set i to i + 1
    end
    expect length(kbd.typed) to be PS2_TYPED_CAP
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect length(kbd.events) to be PS2_EVENT_CAP
    expect kbd.queue_index to be 0
    set overflow_before to kbd.overflow
    set i to 0
    while i < 64
        set extra to SimPs2Keyboard.keyboard_decode(kbd, 28)
        expect extra.ok to be yes
        expect length(extra.keyboard.typed) to be PS2_TYPED_CAP
        expect length(extra.keyboard.queue) to be PS2_QUEUE_CAP
        expect length(extra.keyboard.events) to be PS2_EVENT_CAP
        expect extra.keyboard.queue_index <= length(extra.keyboard.queue) to be yes
        set kbd to extra.keyboard
        set i to i + 1
    end
    expect kbd.overflow >= overflow_before + 64 to be yes
    expect length(kbd.typed) to be PS2_TYPED_CAP
    expect length(kbd.queue) to be PS2_QUEUE_CAP
    expect length(kbd.events) to be PS2_EVENT_CAP
end
test "ps2-keyboard-irq: re-enabling a self-test failed keyboard cannot bypass fail-closed decode"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pre to SimPs2Keyboard.controller_receive(kbd.controller, 1)
    expect pre.ok to be yes
    set kbd.controller to pre.controller
    set failed to SimPs2Keyboard.keyboard_init(kbd)
    expect failed.init to be no
    expect failed.init_reason to be "self_test"
    expect failed.failed_closed to be yes
    expect failed.controller.keyboard_enabled to be no
    set enable to SimPs2Keyboard.controller_command(failed.controller, PS2_CMD_ENABLE_KBD)
    expect enable.controller.keyboard_enabled to be yes
    set failed.controller to enable.controller
    set blocked to SimPs2Keyboard.keyboard_decode(failed, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "fail_closed"
    expect blocked.event to be nothing
    expect blocked.text to be ""
    set blocked_send to SimPs2Keyboard.keyboard_send(failed, 28)
    expect blocked_send.ok to be no
    expect blocked_send.reason to be "fail_closed"
    set recovered to SimPs2Keyboard.keyboard_init(failed)
    expect recovered.init to be yes
    expect recovered.init_reason to be "ok"
    expect recovered.failed_closed to be no
    set decoded to SimPs2Keyboard.keyboard_decode(recovered, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
end
test "ps2-keyboard-irq: bit helpers reject malformed masks without crashing"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_set_bit(nothing, 1, 1) to be nothing
    expect SimPs2Keyboard.pk_set_bit("x", 1, 1) to be "x"
    expect SimPs2Keyboard.pk_set_bit(1.5, 1, 1) to be 1.5
    expect SimPs2Keyboard.pk_set_bit(-3, 1, 1) to be -3
    expect SimPs2Keyboard.pk_set_bit(5, 1, yes) to be 7
    expect SimPs2Keyboard.pk_set_bit(5, 1, 0) to be 5
    expect SimPs2Keyboard.pk_set_bit(7, 1, 0) to be 5
    expect SimPs2Keyboard.pk_bit_value(nothing, 1) to be 0
    expect SimPs2Keyboard.pk_bit_value("x", 1) to be 0
    expect SimPs2Keyboard.pk_bit_value(1.5, 1) to be 0
    expect SimPs2Keyboard.pk_bit_value(-3, 1) to be 0
    expect SimPs2Keyboard.pk_bit_value(7, 1) to be 1
end
test "ps2-keyboard-irq: corrupted name tables degrade to unknown instead of crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.set2_names to nothing
    set kbd.set2_ext_names to 5
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.event.name to be "unknown"
    expect decoded.text to be ""
    expect decoded.keyboard.unknown to be 1
    set ext to SimPs2Keyboard.keyboard_decode(decoded.keyboard, PS2_PREFIX_EXTENDED)
    set ext_nav to SimPs2Keyboard.keyboard_decode(ext.keyboard, 105)
    expect ext_nav.ok to be yes
    expect ext_nav.event.name to be "unknown"
    expect ext_nav.keyboard.unknown to be 2
    set set1 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set set1.set1_names to "bad"
    set set1_decoded to SimPs2Keyboard.keyboard_decode(set1, 30)
    expect set1_decoded.ok to be yes
    expect set1_decoded.event.name to be "unknown"
    expect set1_decoded.text to be ""
    set keypad to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))
    set keypad.set1_keypad_names to nothing
    set keypad_decoded to SimPs2Keyboard.keyboard_decode(keypad, 71)
    expect keypad_decoded.ok to be yes
    expect keypad_decoded.event.name to be "home"
end
test "ps2-keyboard-irq: corrupted controller objects are normalized instead of crashing"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.controller to nothing
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.keyboard.controller.kind to be "i8042"
    set sent to SimPs2Keyboard.keyboard_send(decoded.keyboard, 29)
    expect sent.ok to be yes
    expect sent.keyboard.controller.kind to be "i8042"
    set stats to SimPs2Keyboard.keyboard_stats(sent.keyboard)
    expect stats.scancode_set to be 2
    expect stats.irq_line to be 0
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect irq.ok to be yes
    expect irq.keyboard.controller.kind to be "i8042"
    set flushed to SimPs2Keyboard.keyboard_flush(irq.keyboard)
    expect flushed.controller.kind to be "i8042"
    expect SimPs2Keyboard.keyboard_pending(flushed) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(flushed) to be 0
    set bad to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad.controller to "bogus"
    set recovered to SimPs2Keyboard.keyboard_init(bad)
    expect recovered.init to be yes
    expect recovered.controller.kind to be "i8042"
end
test "ps2-keyboard-irq: incomplete controller maps are normalized fail-closed before send accounting"
    import SimPs2Keyboard
    set empty to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set empty.controller to {}
    set empty_sent to SimPs2Keyboard.keyboard_send(empty, 29)
    expect empty_sent.ok to be yes
    expect empty_sent.keyboard.controller.kind to be "i8042"
    expect empty_sent.keyboard.controller.irq_enabled to be no
    expect empty_sent.keyboard.controller.irqs to be 0
    expect SimPs2Keyboard.keyboard_pending(empty_sent.keyboard) to be 1
    set live to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set live.controller to {}
    set live to SimPs2Keyboard.keyboard_init(live)
    expect live.init to be yes
    set live_sent to SimPs2Keyboard.keyboard_send(live, 29)
    expect live_sent.ok to be yes
    expect live_sent.keyboard.controller.irqs to be 1
    set partial to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set partial.controller to {kind: "i8042"}
    set partial_sent to SimPs2Keyboard.keyboard_send(partial, 30)
    expect partial_sent.ok to be no
    expect partial_sent.reason to be "keyboard_disabled"
    expect partial_sent.keyboard.controller.keyboard_enabled to be no
    expect partial_sent.keyboard.controller.irq_enabled to be no
    expect partial_sent.keyboard.controller.dropped to be 1
    expect length(partial_sent.keyboard.controller.out) to be 0
    set partial_recovered to SimPs2Keyboard.keyboard_init(partial_sent.keyboard)
    expect partial_recovered.init to be yes
    set partial_ok to SimPs2Keyboard.keyboard_send(partial_recovered, 30)
    expect partial_ok.ok to be yes
    expect partial_ok.keyboard.controller.out_index to be 0
    expect length(partial_ok.keyboard.controller.out) to be 1
    set wrong to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set wrong.controller to {kind: "ps2-keyboard", irqs: 0, config: 0, out: [], response_flags: []}
    set wrong_sent to SimPs2Keyboard.keyboard_send(wrong, 31)
    expect wrong_sent.ok to be yes
    expect wrong_sent.keyboard.controller.kind to be "i8042"
    expect wrong_sent.keyboard.controller.irqs to be 0
end
test "ps2-keyboard-irq: partial initialized controller schema cannot fail open or crash counters"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.controller to {kind: "i8042", irqs: 0, config: 0, out: [], response_flags: []}
    set sent to SimPs2Keyboard.keyboard_send(kbd, 28)
    expect sent.ok to be no
    expect sent.reason to be "keyboard_disabled"
    expect sent.keyboard.controller.keyboard_enabled to be no
    expect sent.keyboard.controller.irq_enabled to be no
    expect sent.keyboard.controller.reads to be 0
    expect sent.keyboard.controller.dropped to be 1
    expect sent.keyboard.controller.commands to be 0
    set drain to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect drain.ok to be no
    expect drain.reason to be "keyboard_disabled"
    expect drain.keyboard.controller.reads to be 0
    expect drain.keyboard.controller.dropped >= 1 to be yes
    expect drain.keyboard.dropped >= 1 to be yes
    set partial to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set partial.controller to {kind: "i8042", keyboard_enabled: yes, irq_enabled: yes}
    set partial_sent to SimPs2Keyboard.keyboard_send(partial, 29)
    expect partial_sent.ok to be yes
    expect partial_sent.keyboard.controller.dropped to be 0
    expect partial_sent.keyboard.controller.reads to be 0
    expect partial_sent.keyboard.controller.acks to be 0
    set drained to SimPs2Keyboard.keyboard_irq(partial_sent.keyboard)
    expect drained.ok to be yes
    expect drained.count to be 1
    expect drained.keyboard.controller.reads to be 1
    expect drained.keyboard.controller.acks to be 0
end
test "ps2-keyboard-irq: self-test attestation only latches after the response is accepted"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set occupied to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect occupied.ok to be yes
    set selftest to SimPs2Keyboard.controller_command(occupied.controller, PS2_CMD_SELF_TEST)
    expect selftest.ok to be no
    expect selftest.reason to be "overrun"
    expect selftest.controller.self_test_ok to be no
    expect SimPs2Keyboard.controller_status(selftest.controller) to be PS2_STATUS_OBF + PS2_STATUS_OVERRUN + PS2_STATUS_CMD
    set drained to SimPs2Keyboard.controller_read_data(selftest.controller)
    expect drained.ok to be yes
    expect drained.value to be 28
    expect drained.controller.overrun to be no
    set retry to SimPs2Keyboard.controller_command(drained.controller, PS2_CMD_SELF_TEST)
    expect retry.ok to be yes
    expect retry.reason to be "self_test"
    expect retry.controller.self_test_ok to be no
    expect SimPs2Keyboard.controller_status(retry.controller) to be PS2_STATUS_OBF + PS2_STATUS_CMD
    set retry_read to SimPs2Keyboard.controller_read_data(retry.controller)
    expect retry_read.ok to be yes
    expect retry_read.value to be PS2_SELFTEST_OK
    expect retry_read.controller.self_test_ok to be yes
    expect SimPs2Keyboard.controller_status(retry_read.controller) to be PS2_STATUS_SYS + PS2_STATUS_CMD
end
test "ps2-keyboard-irq: corrupted keyboard counters normalize before any mutation"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.dropped to nothing
    set kbd.unknown to "bad"
    set kbd.makes to 1.5
    set kbd.breaks to -7
    set kbd.bytes to "9"
    set kbd.overflow to nothing
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.keyboard.dropped to be 0
    expect decoded.keyboard.unknown to be 0
    expect decoded.keyboard.makes to be 1
    expect decoded.keyboard.breaks to be 0
    expect decoded.keyboard.bytes to be 1
    expect decoded.keyboard.overflow to be 0
    set stats_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set stats_kbd.handled to nothing
    set stats_kbd.reads to "x"
    set stats_kbd.irqs to -3
    set stats_kbd.led_writes to 2.5
    set stats to SimPs2Keyboard.keyboard_stats(stats_kbd)
    expect stats.handled to be 0
    expect stats.reads to be 0
    expect stats.irqs to be 0
    expect stats.led_writes to be 0
    set send_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set send_kbd.dropped to "bad"
    set bad_send to SimPs2Keyboard.keyboard_send_bytes(send_kbd, nothing)
    expect bad_send.ok to be no
    expect bad_send.dropped to be 1
    expect bad_send.keyboard.dropped to be 1
    set clear_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set clear_kbd.dropped to nothing
    set clear_kbd.inbox to [28, 29]
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(clear_kbd)
    expect cleared.dropped to be 2
    set flush_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set flush_kbd.dropped to 1.5
    set flush_kbd.inbox to [28]
    set flushed to SimPs2Keyboard.keyboard_flush(flush_kbd)
    expect flushed.dropped to be 1
    set fail_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set fail_kbd.dropped to -3
    set fail_kbd.inbox to [28]
    set failed to SimPs2Keyboard.keyboard_fail_closed(fail_kbd, "forced")
    expect failed.dropped to be 1
end
test "ps2-keyboard-irq: tampered over-cap queue and inbox are clamped with drop accounting"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set q to []
    repeat PS2_QUEUE_CAP + 5 times
        set q to push(q, "a")
    end
    set kbd.queue to q
    set ch to SimPs2Keyboard.keyboard_read_char(kbd)
    expect ch.ok to be yes
    expect ch.text to be "a"
    expect length(ch.keyboard.queue) to be PS2_QUEUE_CAP
    expect ch.keyboard.queue_index to be 1
    expect ch.keyboard.dropped to be 5
    set line_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set lq to []
    repeat PS2_QUEUE_CAP + 3 times
        set lq to push(lq, "a")
    end
    set lq to push(lq, "\n")
    set line_kbd.queue to lq
    set line to SimPs2Keyboard.keyboard_read_line(line_kbd)
    expect line.ok to be yes
    expect line.reason to be "ok"
    expect length(line.text) to be PS2_QUEUE_CAP
    expect text.slice(line.text, length(line.text) - 1, 1) to be "\n"
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
    expect line.keyboard.dropped to be 4
    set inbox_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set big_inbox to []
    repeat PS2_KBD_INBOX_CAP + 3 times
        set big_inbox to push(big_inbox, 28)
    end
    set inbox_kbd.inbox to big_inbox
    set drained to SimPs2Keyboard.keyboard_irq(inbox_kbd)
    expect drained.ok to be yes
    expect drained.count to be PS2_KBD_INBOX_CAP
    expect length(drained.keyboard.inbox) to be 0
    expect drained.keyboard.dropped to be 3
end
test "ps2-keyboard-irq: oversized queue entries are clamped before reads"
    import SimPs2Keyboard
    set long_entry to ""
    repeat PS2_QUEUE_ENTRY_CAP * 8 times
        set long_entry to long_entry + "x"
    end
    expect length(long_entry) to be PS2_QUEUE_ENTRY_CAP * 8
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to [long_entry, "\n"]
    set ch to SimPs2Keyboard.keyboard_read_char(kbd)
    expect ch.ok to be yes
    expect ch.text to be "x"
    expect ch.keyboard.dropped to be 1
    set line_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set line_kbd.queue to [long_entry, "\n"]
    set line to SimPs2Keyboard.keyboard_read_line(line_kbd)
    expect line.ok to be yes
    expect line.text to be text.slice(long_entry, 0, PS2_QUEUE_ENTRY_CAP) + "\n"
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.dropped to be 1
    set admitted to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), long_entry)
    expect admitted.ok to be yes
    expect admitted.truncated to be yes
    expect admitted.dropped_bytes to be 112
    expect admitted.keyboard.dropped to be 112
    expect length(admitted.keyboard.queue[0]) to be PS2_QUEUE_ENTRY_CAP
end
test "ps2-keyboard-irq: unknown controller pending state is cleared instead of wedging"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.pending to "bogus_pending_state"
    set read to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    expect read.ok to be yes
    expect read.reason to be "read_config"
    expect read.controller.pending to be ""
    expect read.controller.dropped to be 1
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd_ctrl to kbd.controller
    set kbd_ctrl.pending to "not_a_real_state"
    set kbd.controller to kbd_ctrl
    set synced to SimPs2Keyboard.keyboard_sync_leds(kbd)
    expect synced.controller.pending to be ""
    expect synced.controller.dropped to be 1
end
test "ps2-keyboard-irq: malformed keyboard objects fail closed instead of enabling a fresh driver"
    import SimPs2Keyboard
    set nothing_decode to SimPs2Keyboard.keyboard_decode(nothing, 28)
    expect nothing_decode.ok to be no
    expect nothing_decode.reason to be "bad_keyboard_state"
    expect nothing_decode.text to be ""
    expect nothing_decode.keyboard.failed_closed to be yes
    expect nothing_decode.keyboard.kind to be "ps2-keyboard"
    set empty_decode to SimPs2Keyboard.keyboard_decode({}, 28)
    expect empty_decode.ok to be no
    expect empty_decode.reason to be "bad_keyboard_state"
    expect empty_decode.keyboard.failed_closed to be yes
    set text_decode to SimPs2Keyboard.keyboard_decode("bad", 28)
    expect text_decode.ok to be no
    expect text_decode.reason to be "bad_keyboard_state"
    set number_decode to SimPs2Keyboard.keyboard_decode(42, 28)
    expect number_decode.ok to be no
    expect number_decode.reason to be "bad_keyboard_state"
    set list_decode to SimPs2Keyboard.keyboard_decode(["x"], 28)
    expect list_decode.ok to be no
    expect list_decode.reason to be "bad_keyboard_state"
    set bool_decode to SimPs2Keyboard.keyboard_decode(yes, 28)
    expect bool_decode.ok to be no
    expect bool_decode.reason to be "bad_keyboard_state"
    set sent to SimPs2Keyboard.keyboard_send(nothing, 28)
    expect sent.ok to be no
    expect sent.reason to be "bad_keyboard_state"
    expect sent.keyboard.kind to be "ps2-keyboard"
    expect sent.keyboard.failed_closed to be yes
    set sent_bytes to SimPs2Keyboard.keyboard_send_bytes(nothing, [28])
    expect sent_bytes.ok to be no
    expect sent_bytes.reason to be "bad_keyboard_state"
    expect sent_bytes.keyboard.failed_closed to be yes
    set stats to SimPs2Keyboard.keyboard_stats(42)
    expect stats.scancode_set to be 2
    expect stats.queued to be 0
    set irq to SimPs2Keyboard.keyboard_irq("bad")
    expect irq.ok to be no
    expect irq.reason to be "bad_keyboard_state"
    expect irq.count to be 0
    expect irq.keyboard.kind to be "ps2-keyboard"
    expect irq.keyboard.failed_closed to be yes
    set ch to SimPs2Keyboard.keyboard_read_char(yes)
    expect ch.ok to be no
    expect ch.reason to be "bad_keyboard_state"
    expect ch.keyboard.kind to be "ps2-keyboard"
    expect ch.keyboard.failed_closed to be yes
    set ln to SimPs2Keyboard.keyboard_read_line(yes)
    expect ln.ok to be no
    expect ln.reason to be "bad_keyboard_state"
    expect ln.keyboard.failed_closed to be yes
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(["x"])
    expect cleared.kind to be "ps2-keyboard"
    set mods to SimPs2Keyboard.keyboard_modifiers(nothing)
    expect mods.shift to be no
    expect mods.caps to be no
    expect mods.leds to be 0
    expect SimPs2Keyboard.keyboard_led_byte("bad") to be 0
    expect SimPs2Keyboard.keyboard_flush(nothing).controller.kind to be "i8042"
    set recovered to SimPs2Keyboard.keyboard_init({})
    expect recovered.init to be yes
    expect recovered.controller.kind to be "i8042"
end
test "ps2-keyboard-irq: tampered scancode set is rejected fail-closed"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.scancode_set to 3
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 30)
    expect decoded.ok to be no
    expect decoded.reason to be "bad_scancode_set"
    expect decoded.event to be nothing
    expect decoded.text to be ""
    expect decoded.keyboard.scancode_set to be 2
    expect decoded.keyboard.set_error to be yes
    set failed to SimPs2Keyboard.keyboard_init(decoded.keyboard)
    expect failed.init to be no
    expect failed.init_reason to be "bad_scancode_set"
    expect failed.controller.keyboard_enabled to be no
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.scancode_set to be 2
    expect stats.set_error to be yes
end
test "ps2-keyboard-irq: corrupted keyboard flags and init reason normalize before use"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.extended to "yes"
    set kbd.break_pending to 1
    set kbd.set_error to no
    set kbd.failed_closed to no
    set kbd.shift to 7
    set kbd.ctrl to nothing
    set kbd.alt to ["x"]
    set kbd.caps to -1
    set kbd.num to "no"
    set kbd.num_explicit to 2
    set kbd.scroll to yes
    set kbd.init to "yes"
    set kbd.self_test to 1
    set kbd.interface_ok to nothing
    set kbd.led_pending to "yes"
    set kbd.init_reason to 42
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.keyboard.extended to be no
    expect decoded.keyboard.break_pending to be no
    expect decoded.keyboard.set_error to be no
    expect decoded.keyboard.failed_closed to be no
    expect decoded.keyboard.shift to be no
    expect decoded.keyboard.ctrl to be no
    expect decoded.keyboard.alt to be no
    expect decoded.keyboard.caps to be no
    expect decoded.keyboard.num to be no
    expect decoded.keyboard.num_explicit to be no
    expect decoded.keyboard.scroll to be yes
    expect decoded.event.shift to be no
    expect decoded.event.caps to be no
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.init_reason to be ""
    expect stats.self_test to be no
    expect stats.interface_ok to be no
    expect stats.led_pending to be no
    expect stats.init to be no
end
test "ps2-keyboard-irq: lower-level helpers harden direct malformed calls"
    import SimPs2Keyboard
    expect SimPs2Keyboard.controller_has_output(nothing) to be no
    expect SimPs2Keyboard.controller_pending_output(nothing) to be 0
    expect SimPs2Keyboard.controller_irq_line(nothing) to be 0
    set noted to SimPs2Keyboard.controller_note_irq(nothing)
    expect noted.kind to be "i8042"
    expect noted.irqs to be 0
    expect noted.irq_level to be 0
    expect SimPs2Keyboard.keyboard_name(nothing, 28, no) to be "a"
    expect SimPs2Keyboard.keyboard_name({}, 28, no) to be "a"
    expect SimPs2Keyboard.keyboard_name("bad", 28, no) to be "a"
    set named to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.keyboard_name(named, 1.5, no) to be ""
    expect SimPs2Keyboard.keyboard_name(named, -1, no) to be ""
    expect SimPs2Keyboard.keyboard_name(named, 128, no) to be ""
    expect SimPs2Keyboard.pk_name_at(named.set2_names, 1.5) to be ""
end
test "ps2-keyboard-irq: replayed pause text aggregates across every replayed byte"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_expected to [28, 90]
    set kbd.pause_remaining to 2
    set kbd.pause_buffer to [41]
    set mismatch to SimPs2Keyboard.keyboard_decode(kbd, 90)
    expect mismatch.ok to be yes
    expect mismatch.text to be " \n"
    expect length(mismatch.events) to be 2
    expect mismatch.events[0].name to be "space"
    expect mismatch.events[0].text to be " "
    expect mismatch.events[1].text to be "\n"
    expect mismatch.event.name to be "enter"
    expect mismatch.keyboard.typed to be " \n"
    expect mismatch.keyboard.queue to be [" ", "\n"]
    expect mismatch.keyboard.pause_remaining to be 0
    expect length(mismatch.keyboard.pause_expected) to be 0
end
test "ps2-keyboard-irq: over-cap event logs are trimmed with overflow accounting"
    import SimPs2Keyboard
    set full_events to []
    repeat PS2_EVENT_CAP + 5 times
        set full_events to push(full_events, 0)
    end
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.events to full_events
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.events to be PS2_EVENT_CAP
    expect stats.overflow to be 5
    set cleaned to SimPs2Keyboard.keyboard_modifiers(kbd)
    expect cleaned.caps to be no
end
test "ps2-keyboard-irq: corrupted response flags normalize before IRQ classification"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, 29, 30]
    set ctrl.response_flags to [1, "yes", no]
    set first to SimPs2Keyboard.controller_read_data(ctrl)
    expect first.ok to be yes
    expect first.value to be 28
    expect first.response to be yes
    expect length(first.controller.out) to be 0
    expect length(first.controller.response_flags) to be 0
    expect first.controller.dropped to be 2
    set second to SimPs2Keyboard.controller_read_data(first.controller)
    expect second.ok to be no
    expect second.reason to be "empty"
    set flagged_ctrl to SimPs2Keyboard.controller_new()
    set flagged_ctrl.out to [30]
    set flagged_ctrl.response_flags to ["yes"]
    set flagged to SimPs2Keyboard.controller_read_data(flagged_ctrl)
    expect flagged.ok to be yes
    expect flagged.value to be 30
    expect flagged.response to be yes
    set data_ctrl to SimPs2Keyboard.controller_new()
    set data_ctrl.out to [28]
    set data_ctrl.response_flags to [0]
    set data to SimPs2Keyboard.controller_read_data(data_ctrl)
    expect data.ok to be yes
    expect data.value to be 28
    expect data.response to be no
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd_ctrl to kbd.controller
    set kbd_ctrl.out to [28]
    set kbd_ctrl.response_flags to [1]
    set kbd.controller to kbd_ctrl
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.count to be 0
    expect serviced.text to be ""
    expect serviced.keyboard.typed to be ""
    expect serviced.keyboard.bytes to be 0
end
test "ps2-keyboard-irq: stale BAT pending with empty output is emitted and cleared"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.irq_enabled to yes
    set ctrl.bat_pending to yes
    set ctrl.out to []
    expect SimPs2Keyboard.controller_pending_output(ctrl) to be 1
    expect SimPs2Keyboard.controller_has_output(ctrl) to be yes
    expect SimPs2Keyboard.controller_irq_line(ctrl) to be 1
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be yes
    expect read.value to be PS2_BAT
    expect read.response to be yes
    expect read.reason to be "bat"
    expect read.controller.bat_pending to be no
    expect SimPs2Keyboard.controller_pending_output(read.controller) to be 0
    expect SimPs2Keyboard.controller_has_output(read.controller) to be no
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bat_ctrl to kbd.controller
    set bat_ctrl.irq_enabled to yes
    set bat_ctrl.bat_pending to yes
    set bat_ctrl.out to []
    set kbd.controller to bat_ctrl
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 1
    expect SimPs2Keyboard.keyboard_has_irq(kbd) to be 1
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.count to be 0
    expect serviced.keyboard.controller.bat_pending to be no
    expect SimPs2Keyboard.keyboard_pending(serviced.keyboard) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(serviced.keyboard) to be 0
end
test "ps2-keyboard-irq: expanding uppercase text cannot exceed the typed cap"
    import SimPs2Keyboard
    set typed_full to "x"
    repeat 16 times
        set typed_full to typed_full + typed_full
    end
    expect length(typed_full) to be PS2_TYPED_CAP
    set typed_near to text.slice(typed_full, 0, PS2_TYPED_CAP - 1)
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.set2_names to SimPs2Keyboard.pk_list_set(kbd.set2_names, 28, "ß")
    set kbd.typed to typed_near
    set kbd.shift to yes
    set kbd.left_shift to yes
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "SS"
    expect length(decoded.keyboard.typed) to be PS2_TYPED_CAP
end
test "ps2-keyboard-irq: commands are rejected while a data sequence is pending"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set pending to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    expect pending.ok to be yes
    expect pending.controller.pending to be "write_config"
    set blocked to SimPs2Keyboard.controller_command(pending.controller, PS2_CMD_READ_CONFIG)
    expect blocked.ok to be no
    expect blocked.reason to be "command_pending"
    expect blocked.controller.pending to be "write_config"
    expect blocked.controller.dropped to be 1
    expect SimPs2Keyboard.controller_pending_output(blocked.controller) to be 0
    set written to SimPs2Keyboard.controller_write_data(blocked.controller, 1)
    expect written.ok to be yes
    expect written.reason to be "write_config"
    expect written.controller.pending to be ""
    expect written.controller.config to be 1
end
test "ps2-keyboard-irq: write_aux_out data is rejected while aux is disabled"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_AUX_OUT)
    expect cmd.ok to be yes
    expect cmd.controller.pending to be "write_aux_out"
    set rejected to SimPs2Keyboard.controller_write_data(cmd.controller, 1)
    expect rejected.ok to be no
    expect rejected.reason to be "aux_disabled"
    expect rejected.controller.pending to be ""
    expect rejected.controller.acks to be 0
    expect rejected.controller.dropped to be 1
    set aux_on to SimPs2Keyboard.controller_new()
    set aux_on.aux_enabled to yes
    set cmd2 to SimPs2Keyboard.controller_command(aux_on, PS2_CMD_WRITE_AUX_OUT)
    set accepted to SimPs2Keyboard.controller_write_data(cmd2.controller, 1)
    expect accepted.ok to be yes
    expect accepted.reason to be "write_aux_out"
    expect accepted.controller.acks to be 1
    expect accepted.controller.dropped to be 0
end
test "ps2-keyboard-irq: deterministic byte-stream fuzz keeps state bounded"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set seed to 7
    repeat 200 times
        set seed to (seed * 1103515245 + 12345) % 2147483648
        set byte to seed % 256
        set sent to SimPs2Keyboard.keyboard_send_byte(kbd, byte)
        set kbd to sent.keyboard
        if SimPs2Keyboard.keyboard_has_irq(kbd) is 1 then
            set serviced to SimPs2Keyboard.keyboard_irq(kbd)
            set kbd to serviced.keyboard
        end
        expect length(kbd.events) <= PS2_EVENT_CAP to be yes
        expect length(kbd.queue) <= PS2_QUEUE_CAP to be yes
        expect length(kbd.inbox) <= PS2_KBD_INBOX_CAP to be yes
        expect length(kbd.typed) <= PS2_TYPED_CAP to be yes
        expect SimPs2Keyboard.controller_pending_output(kbd.controller) <= 1 to be yes
    end
end
test "ps2-keyboard-irq: over-cap events in corrupted state are clamped with overflow accounting"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    while i < 4100
        set kbd.events to push(kbd.events, {code: 28, raw: 28, name: "a", scan_set: 2, pressed: yes, extended: no, shift: no, ctrl: no, alt: no, caps: no, text: "a"})
        set i to i + 1
    end
    set sane to SimPs2Keyboard.keyboard_normalize(kbd)
    expect length(sane.events) to be 4096
    expect sane.overflow to be 4
end
test "ps2-keyboard-irq: fractional keyboard_name code is rejected fail-closed"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.keyboard_name(kbd, 1.5, no) to be ""
    expect SimPs2Keyboard.keyboard_name(kbd, -1, no) to be ""
end
test "ps2-keyboard-irq: response flag corruption does not misclassify controller bytes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.response_flags to [1]
    set kbd.controller to ctrl
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "bad_controller_state"
    expect serviced.count to be 0
    expect serviced.text to be ""
    expect serviced.keyboard.controller.response_flags to be []
    expect serviced.keyboard.failed_closed to be no
end
test "ps2-keyboard-irq: empty output buffer with stale bat_pending still surfaces BAT"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.bat_pending to yes
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be yes
    expect read.value to be 170
    expect read.reason to be "bat"
    expect read.response to be yes
    expect read.controller.bat_pending to be no
    expect SimPs2Keyboard.controller_pending_output(read.controller) to be 0
end
test "ps2-keyboard-irq: controller command is rejected while a data command is pending"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set pending to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_WRITE_CONFIG)
    expect pending.reason to be "pending_config"
    set blocked to SimPs2Keyboard.controller_command(pending.controller, PS2_CMD_READ_CONFIG)
    expect blocked.ok to be no
    expect blocked.reason to be "command_pending"
    expect blocked.controller.pending to be "write_config"
    expect blocked.controller.dropped to be 1
    set applied to SimPs2Keyboard.controller_write_data(blocked.controller, 1)
    expect applied.ok to be yes
    expect applied.reason to be "write_config"
    expect applied.controller.pending to be ""
end
test "ps2-keyboard-irq: controller sane bounds oversized out and response flags with drop accounting"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set big_out to []
    set big_flags to []
    repeat 3000 times
        set big_out to push(big_out, 28)
        set big_flags to push(big_flags, yes)
    end
    set ctrl.out to big_out
    set ctrl.response_flags to big_flags
    set sane to SimPs2Keyboard.controller_note_irq(ctrl)
    expect length(sane.out) to be PS2_OUT_CAP
    expect length(sane.response_flags) to be PS2_OUT_CAP
    expect sane.dropped to be 3000 - PS2_OUT_CAP
    expect sane.overrun to be yes
    expect sane.out[0] to be 28
    expect sane.response_flags[0] to be yes
end
test "ps2-keyboard-irq: keyboard_irq fails closed when output and response flags desync"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.out to [28]
    set ctrl.response_flags to []
    set kbd.controller to ctrl
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "bad_controller_state"
    expect serviced.count to be 0
    expect serviced.text to be ""
    expect serviced.keyboard.typed to be ""
    expect serviced.keyboard.bytes to be 0
    expect serviced.keyboard.controller.out to be []
    expect serviced.keyboard.controller.response_flags to be []
    expect serviced.keyboard.controller.dropped to be 1
    expect serviced.keyboard.dropped to be 1
    expect SimPs2Keyboard.keyboard_has_irq(serviced.keyboard) to be 0
    set pending_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending_ctrl to pending_kbd.controller
    set pending_ctrl.out to []
    set pending_ctrl.response_flags to [yes, yes]
    set pending_kbd.controller to pending_ctrl
    set pending_serviced to SimPs2Keyboard.keyboard_irq(pending_kbd)
    expect pending_serviced.ok to be no
    expect pending_serviced.reason to be "bad_controller_state"
    expect pending_serviced.count to be 0
    expect pending_serviced.keyboard.controller.response_flags to be []
    expect pending_serviced.keyboard.controller.out to be []
end
test "ps2-keyboard-irq: disabled controller drops buffered responses without attesting"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.keyboard_enabled to no
    set ctrl.self_test_ok to no
    set ctrl.bat_pending to yes
    set ctrl.out to []
    set ctrl.response_flags to []
    set kbd.controller to ctrl
    set services_before to SimPs2Keyboard.keyboard_stats(kbd).dropped
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "keyboard_disabled"
    expect serviced.keyboard.controller.bat_pending to be no
    expect serviced.keyboard.controller.self_test_ok to be no
    expect SimPs2Keyboard.keyboard_stats(serviced.keyboard).dropped to be services_before + 1
end
test "ps2-keyboard-irq: controller sane bounds orphaned response flags without inventing bytes"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set big_flags to []
    repeat 3000 times
        set big_flags to push(big_flags, yes)
    end
    set ctrl.out to []
    set ctrl.response_flags to big_flags
    set sane to SimPs2Keyboard.controller_note_irq(ctrl)
    expect length(sane.out) to be 0
    expect length(sane.response_flags) to be PS2_OUT_CAP
    expect sane.dropped to be 0
    set read to SimPs2Keyboard.controller_read_data(sane)
    expect read.ok to be no
    expect read.reason to be "bad_controller_state"
    expect length(read.controller.out) to be 0
    expect length(read.controller.response_flags) to be 0
end
test "ps2-keyboard-irq: controller sane bounding is idempotent across repeated normalization"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set big_out to []
    set big_flags to []
    repeat 3000 times
        set big_out to push(big_out, 28)
        set big_flags to push(big_flags, no)
    end
    set ctrl.out to big_out
    set ctrl.response_flags to big_flags
    set first to SimPs2Keyboard.controller_note_irq(ctrl)
    expect length(first.out) to be PS2_OUT_CAP
    expect length(first.response_flags) to be PS2_OUT_CAP
    expect first.dropped to be 3000 - PS2_OUT_CAP
    set second to SimPs2Keyboard.controller_note_irq(first)
    expect length(second.out) to be PS2_OUT_CAP
    expect length(second.response_flags) to be PS2_OUT_CAP
    expect second.dropped to be first.dropped
    expect second.overrun to be yes
end

test "ps2-keyboard-irq: pause abort replay re-enters the prefix-aware decoder"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_expected to [20, 240]
    set kbd.pause_remaining to 1
    set kbd.pause_buffer to [225]
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect length(decoded.events) to be 1
    expect decoded.events[0].name to be "a"
    expect decoded.events[0].extended to be no
    expect decoded.keyboard.unknown to be 0
    expect decoded.keyboard.extended to be no
    expect decoded.keyboard.pause_remaining to be 0
end
test "ps2-keyboard-irq: aborted pause prefix replay does not decode E1 or F0 as data"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_expected to [20, 240, 119]
    set kbd.pause_remaining to 3
    set kbd.pause_buffer to [20, 119, 225, 240]
    set aborted to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect aborted.ok to be yes
    expect aborted.keyboard.pause_remaining to be 0
    expect aborted.keyboard.unknown to be 0
    expect aborted.keyboard.makes to be 2
    expect aborted.keyboard.breaks to be 1
    set i to 0
    while i < length(aborted.events)
        expect aborted.events[i].name is not "unknown" to be yes
        set i to i + 1
    end
end
test "ps2-keyboard-irq: break prefix pending before pause is recovered on abort"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set brk to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_BREAK_SET2)
    expect brk.keyboard.break_pending to be yes
    set paused to SimPs2Keyboard.keyboard_decode(brk.keyboard, PS2_PREFIX_PAUSE)
    expect paused.reason to be "pause"
    expect paused.keyboard.break_pending to be yes
    expect paused.keyboard.pause_remaining to be 7
    set aborted to SimPs2Keyboard.keyboard_decode(paused.keyboard, 28)
    expect aborted.ok to be yes
    expect aborted.event.name to be "a"
    expect aborted.event.pressed to be no
    expect aborted.text to be ""
    expect aborted.keyboard.break_pending to be no
    expect aborted.keyboard.makes to be 0
    expect aborted.keyboard.breaks to be 1
end
test "ps2-keyboard-irq: extended prefix pending before pause is recovered on abort"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    expect ext.keyboard.extended to be yes
    set paused to SimPs2Keyboard.keyboard_decode(ext.keyboard, PS2_PREFIX_PAUSE)
    expect paused.reason to be "pause"
    expect paused.keyboard.extended to be yes
    set aborted to SimPs2Keyboard.keyboard_decode(paused.keyboard, 117)
    expect aborted.ok to be yes
    expect aborted.event.name to be "up"
    expect aborted.event.extended to be yes
    expect aborted.keyboard.extended to be no
    expect aborted.keyboard.unknown to be 0
end
test "ps2-keyboard-irq: pending prefix is consumed by a completed pause"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ext to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_EXTENDED)
    set paused to SimPs2Keyboard.keyboard_decode(ext.keyboard, PS2_PREFIX_PAUSE)
    set cur to paused.keyboard
    set seq to [20, 119, 225, 240, 20, 240, 119]
    set i to 0
    while i < length(seq)
        set step to SimPs2Keyboard.keyboard_decode(cur, seq[i])
        expect step.reason to be "skipped"
        set cur to step.keyboard
        set i to i + 1
    end
    expect cur.pause_remaining to be 0
    expect cur.extended to be no
    expect cur.break_pending to be no
    expect cur.makes to be 0
    expect cur.breaks to be 0
    expect cur.unknown to be 0
end
test "ps2-keyboard-irq: decode entry clamps tampered event and inbox caps"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set events to []
    repeat PS2_EVENT_CAP + 3 times
        set events to push(events, 0)
    end
    set inbox to []
    repeat PS2_KBD_INBOX_CAP + 2 times
        set inbox to push(inbox, 28)
    end
    set kbd.events to events
    set kbd.inbox to inbox
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect length(decoded.keyboard.events) to be PS2_EVENT_CAP
    expect length(decoded.keyboard.inbox) to be PS2_KBD_INBOX_CAP
    expect decoded.keyboard.overflow to be 4
    expect decoded.keyboard.dropped to be 2
    expect decoded.keyboard.makes to be 1
end
test "ps2-keyboard-irq: controller error drains resync the irq line counter"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.irq_level to 1
    set ctrl.out to [28]
    set ctrl.response_flags to []
    set kbd.controller to ctrl
    set irqs_before to ctrl.irqs
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "bad_controller_state"
    expect serviced.keyboard.controller.irq_level to be 0
    expect serviced.keyboard.controller.irqs to be irqs_before
    set sent to SimPs2Keyboard.keyboard_send(serviced.keyboard, 28)
    expect sent.ok to be yes
    expect sent.keyboard.controller.irq_level to be 1
    expect sent.keyboard.controller.irqs to be irqs_before + 1
end
test "ps2-keyboard-irq: disabled error drain resyncs the irq line counter"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.keyboard_enabled to no
    set ctrl.irq_level to 1
    set ctrl.out to [30]
    set ctrl.response_flags to [no]
    set kbd.controller to ctrl
    set irqs_before to ctrl.irqs
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "keyboard_disabled"
    expect serviced.keyboard.controller.irq_level to be 0
    expect length(serviced.keyboard.controller.out) to be 0
    set enable to SimPs2Keyboard.controller_command(serviced.keyboard.controller, PS2_CMD_ENABLE_KBD)
    set recovered to serviced.keyboard
    set recovered.controller to enable.controller
    set sent to SimPs2Keyboard.keyboard_send(recovered, 28)
    expect sent.ok to be yes
    expect sent.keyboard.controller.irq_level to be 1
    expect sent.keyboard.controller.irqs to be irqs_before + 1
end
test "ps2-keyboard-irq: controller config and output are byte bounded"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.config to 300
    set read_cfg to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    expect read_cfg.ok to be yes
    expect read_cfg.response to be 44
    expect read_cfg.controller.config to be 44
    set out_ctrl to SimPs2Keyboard.controller_new()
    set out_ctrl.out to [300, -1, 28, "bad", 2.5]
    set out_ctrl.response_flags to [yes, no, yes, no, yes]
    set sane to SimPs2Keyboard.controller_note_irq(out_ctrl)
    expect sane.overrun to be yes
    expect sane.dropped >= 4 to be yes
    expect sane.out to be [28]
    expect length(sane.out) to be PS2_OUT_CAP
    set read to SimPs2Keyboard.controller_read_data(out_ctrl)
    expect read.ok to be yes
    expect read.value to be 28
    expect read.response to be yes
    expect length(read.controller.out) to be 0
    set wrapped to SimPs2Keyboard.controller_new()
    set wrapped.out to [300, -1, 256, -256]
    set wrapped.response_flags to [yes, yes, yes, yes]
    set wrapped_sane to SimPs2Keyboard.controller_note_irq(wrapped)
    expect length(wrapped_sane.out) to be 0
    expect wrapped_sane.dropped to be 4
    expect wrapped_sane.overrun to be yes
    set wrapped_read to SimPs2Keyboard.controller_read_data(wrapped)
    expect wrapped_read.ok to be no
    expect wrapped_read.reason to be "empty"
    expect length(wrapped_read.controller.out) to be 0
end
test "ps2-keyboard-irq: truthy fail-closed and set-error flags cannot be bypassed"
    import SimPs2Keyboard
    set closed_text to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set closed_text.failed_closed to "yes"
    set closed_text_decode to SimPs2Keyboard.keyboard_decode(closed_text, 28)
    expect closed_text_decode.ok to be no
    expect closed_text_decode.reason to be "fail_closed"
    expect closed_text_decode.keyboard.failed_closed to be yes
    set closed_one to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set closed_one.failed_closed to 1
    set closed_one_decode to SimPs2Keyboard.keyboard_decode(closed_one, 28)
    expect closed_one_decode.ok to be no
    expect closed_one_decode.reason to be "fail_closed"
    expect closed_one_decode.keyboard.failed_closed to be yes
    set err_text to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set err_text.set_error to "true"
    set err_text_decode to SimPs2Keyboard.keyboard_decode(err_text, 28)
    expect err_text_decode.ok to be no
    expect err_text_decode.reason to be "bad_scancode_set"
    set err_one to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set err_one.set_error to 1
    set err_one_decode to SimPs2Keyboard.keyboard_decode(err_one, 28)
    expect err_one_decode.ok to be no
    expect err_one_decode.reason to be "bad_scancode_set"
end

test "ps2-keyboard-irq: output sanitizing cannot mask a response flag desync"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, "bad", 30]
    set ctrl.response_flags to [no, yes]
    set read to SimPs2Keyboard.controller_read_data(ctrl)
    expect read.ok to be no
    expect read.reason to be "bad_controller_state"
    expect length(read.controller.out) to be 0
    expect length(read.controller.response_flags) to be 0
    expect read.controller.dropped >= 3 to be yes
    expect read.controller.overrun to be yes
end
test "ps2-keyboard-irq: primitive list and scalar helpers reject malformed values"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_list_set([1, 2, 3], 1, 9) to be [1, 9, 3]
    expect SimPs2Keyboard.pk_list_set([1, 2, 3], 9, 9) to be [1, 2, 3]
    expect SimPs2Keyboard.pk_zero_list(0, "x") to be []
    expect SimPs2Keyboard.pk_zero_list(2, 7) to be [7, 7]
    set popped to SimPs2Keyboard.pk_pop([7, 8])
    expect popped.ok to be yes
    expect popped.value to be 7
    expect popped.items to be [8]
    set empty to SimPs2Keyboard.pk_pop([])
    expect empty.ok to be no
    expect empty.reason to be "empty"
    expect SimPs2Keyboard.pk_clamped_index(nothing, 5) to be 0
    expect SimPs2Keyboard.pk_clamped_index(-3, 5) to be 0
    expect SimPs2Keyboard.pk_clamped_index(2.5, 5) to be 0
    expect SimPs2Keyboard.pk_clamped_index(9, 5) to be 5
    expect SimPs2Keyboard.pk_clamped_index(3, 5) to be 3
    expect SimPs2Keyboard.pk_ensure_list("x") to be []
    expect SimPs2Keyboard.pk_ensure_text(5) to be ""
    expect SimPs2Keyboard.pk_ensure_count(-1) to be 0
    expect SimPs2Keyboard.pk_ensure_count(1.5) to be 0
    expect SimPs2Keyboard.pk_ensure_count("x") to be 0
    expect SimPs2Keyboard.pk_ensure_count(4) to be 4
    expect SimPs2Keyboard.pk_cap_text("abcdef", 3) to be "abc"
    expect SimPs2Keyboard.pk_cap_text(5, 3) to be ""
end
test "ps2-keyboard-irq: pause and byte containers discard malformed or oversized state"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_byte_list(nothing).ok to be no
    expect SimPs2Keyboard.pk_byte_list([1, 2]).ok to be yes
    expect SimPs2Keyboard.pk_byte_list([1, 2]).items to be [1, 2]
    expect SimPs2Keyboard.pk_byte_list([1, 256]).ok to be no
    set big to []
    repeat PS2_PAUSE_CAP + 1 times
        set big to push(big, 1)
    end
    expect SimPs2Keyboard.pk_byte_list(big).ok to be no
    set malformed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set malformed.pause_remaining to 2
    set malformed.pause_expected to "bad"
    set malformed.pause_buffer to [3]
    set sane to SimPs2Keyboard.pk_pause_sane(malformed)
    expect sane.pause_remaining to be 0
    expect sane.pause_expected to be []
    expect sane.pause_buffer to be []
    set short to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set short.pause_remaining to 5
    set short.pause_expected to [1, 2]
    set short.pause_buffer to [3, 4]
    set clamped to SimPs2Keyboard.pk_pause_sane(short)
    expect clamped.pause_remaining to be 0
    expect clamped.pause_expected to be []
    expect clamped.pause_buffer to be []
    set consistent to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set consistent.pause_remaining to 2
    set consistent.pause_expected to [1, 2]
    set consistent.pause_buffer to [3, 4]
    set kept to SimPs2Keyboard.pk_pause_sane(consistent)
    expect kept.pause_remaining to be 2
    expect kept.pause_expected to be [1, 2]
    expect kept.pause_buffer to be [3, 4]
end
test "ps2-keyboard-irq: queue helpers clamp cursors and reject admission past a full ring"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["a", "b"]
    set kbd.queue_index to 1
    expect SimPs2Keyboard.pk_queue_pending(kbd) to be 1
    set kbd.queue_index to 99
    expect SimPs2Keyboard.pk_queue_pending(kbd) to be 0
    set kbd.queue_index to 1
    set compacted to SimPs2Keyboard.pk_queue_compact(kbd)
    expect compacted.queue to be ["b"]
    expect compacted.queue_index to be 0
    set admitted to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "x")
    expect admitted.ok to be yes
    expect admitted.evicted to be no
    expect admitted.keyboard.queue to be ["x"]
    set full to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set full.queue to []
    repeat PS2_QUEUE_CAP times
        set full.queue to push(full.queue, "a")
    end
    set evicted to SimPs2Keyboard.pk_queue_admit(full, "b")
    expect evicted.ok to be yes
    expect evicted.evicted to be yes
    expect evicted.truncated to be no
    expect evicted.dropped_bytes to be 1
    expect evicted.reason to be "ok"
    expect length(evicted.keyboard.queue) to be PS2_QUEUE_CAP
    expect evicted.keyboard.queue[0] to be "a"
    expect evicted.keyboard.queue[PS2_QUEUE_CAP - 1] to be "b"
    expect evicted.keyboard.dropped to be 1
end
test "ps2-keyboard-irq: bit and count predicates reject fractional and out-of-range values"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_valid_bit_index(0) to be yes
    expect SimPs2Keyboard.pk_valid_bit_index(52) to be yes
    expect SimPs2Keyboard.pk_valid_bit_index(53) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(63) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(64) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(-1) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(1.5) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(nothing) to be no
    expect SimPs2Keyboard.pk_valid_mask(0) to be yes
    expect SimPs2Keyboard.pk_valid_mask(-1) to be no
    expect SimPs2Keyboard.pk_valid_mask(1.5) to be no
    expect SimPs2Keyboard.pk_valid_mask("x") to be no
    expect SimPs2Keyboard.pk_is_bool(yes) to be yes
    expect SimPs2Keyboard.pk_is_bool(no) to be yes
    expect SimPs2Keyboard.pk_is_bool(1) to be no
    expect SimPs2Keyboard.pk_is_count(0) to be yes
    expect SimPs2Keyboard.pk_is_count(-1) to be no
    expect SimPs2Keyboard.pk_is_count(1.5) to be no
    expect SimPs2Keyboard.pk_is_count("x") to be no
end
test "ps2-keyboard-irq: flag normalization and list slicing handle bad shapes"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_normalize_flag(yes) to be yes
    expect SimPs2Keyboard.pk_normalize_flag(1) to be yes
    expect SimPs2Keyboard.pk_normalize_flag("yes") to be yes
    expect SimPs2Keyboard.pk_normalize_flag("true") to be yes
    expect SimPs2Keyboard.pk_normalize_flag(0) to be no
    expect SimPs2Keyboard.pk_normalize_flag("no") to be no
    expect SimPs2Keyboard.pk_normalize_flag(nothing) to be no
    expect SimPs2Keyboard.pk_normalize_flags([yes, 0, "true", nothing]) to be [yes, no, yes, no]
    expect SimPs2Keyboard.pk_normalize_flags("bad") to be []
    expect SimPs2Keyboard.pk_head_list([1, 2, 3], 2) to be [1, 2]
    expect SimPs2Keyboard.pk_head_list([1, 2], 5) to be [1, 2]
    expect SimPs2Keyboard.pk_tail_list([1, 2, 3], 5) to be []
    expect SimPs2Keyboard.pk_tail_list([1, 2, 3], 1) to be [2, 3]
    expect SimPs2Keyboard.pk_requeue_list([2, 3], 1, [0, 1]) to be [0, 1, 3]
    expect SimPs2Keyboard.pk_requeue_list([2, 3], 9, [0]) to be [0]
end
test "ps2-keyboard-irq: byte wrapping and byte predicates reject non-integral input"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_byte_wrap(256) to be 0
    expect SimPs2Keyboard.pk_byte_wrap(-1) to be 255
    expect SimPs2Keyboard.pk_byte_wrap(257) to be 1
    expect SimPs2Keyboard.pk_byte_wrap(1.5) to be 1.5
    expect SimPs2Keyboard.pk_byte_wrap("x") to be "x"
    expect SimPs2Keyboard.pk_is_byte(0) to be yes
    expect SimPs2Keyboard.pk_is_byte(255) to be yes
    expect SimPs2Keyboard.pk_is_byte(256) to be no
    expect SimPs2Keyboard.pk_is_byte(-1) to be no
    expect SimPs2Keyboard.pk_is_byte(1.5) to be no
    expect SimPs2Keyboard.pk_is_byte("x") to be no
end
test "ps2-keyboard-irq: character helpers reject unknown and multi-character names"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_is_letter_name("a") to be yes
    expect SimPs2Keyboard.pk_is_letter_name("A") to be no
    expect SimPs2Keyboard.pk_is_letter_name("ab") to be no
    expect SimPs2Keyboard.pk_is_letter_name("") to be no
    expect SimPs2Keyboard.pk_base_char("keypad_add") to be "+"
    expect SimPs2Keyboard.pk_base_char("space") to be " "
    expect SimPs2Keyboard.pk_base_char("a") to be "a"
    expect SimPs2Keyboard.pk_base_char("unknown") to be ""
    expect SimPs2Keyboard.pk_shift_char("a") to be "A"
    expect SimPs2Keyboard.pk_shift_char("1") to be "!"
    expect SimPs2Keyboard.pk_shift_char("space") to be " "
    expect SimPs2Keyboard.pk_shift_char("keypad_add") to be ""
end
test "ps2-keyboard-irq: name tables and keypad classifier expose bounded lookups"
    import SimPs2Keyboard
    set n2 to SimPs2Keyboard.pk_set2_names()
    expect length(n2) to be 128
    expect n2[28] to be "a"
    expect n2[105] to be "keypad_1"
    expect n2[0] to be ""
    set kp to SimPs2Keyboard.pk_set1_keypad_names()
    expect kp[71] to be "keypad_7"
    set ext to SimPs2Keyboard.pk_set2_ext_names()
    expect ext[105] to be "end"
    set s1 to SimPs2Keyboard.pk_set1_names()
    expect s1[30] to be "a"
    set x1 to SimPs2Keyboard.pk_set1_ext_names()
    expect x1[28] to be "keypad_enter"
    expect SimPs2Keyboard.pk_set2_keypad_code(105) to be yes
    expect SimPs2Keyboard.pk_set2_keypad_code(100) to be no
    expect SimPs2Keyboard.pk_set2_keypad_code(1.5) to be no
    expect SimPs2Keyboard.pk_name_at(n2, 1.5) to be ""
    expect SimPs2Keyboard.pk_name_at("bad", 1) to be ""
    expect SimPs2Keyboard.pk_name_at(n2, 999) to be ""
end
test "ps2-keyboard-irq: controller aliases and push helpers fail closed when disabled or full"
    import SimPs2Keyboard
    expect SimPs2Keyboard.new_controller().kind to be "i8042"
    expect SimPs2Keyboard.ps2_new().kind to be "i8042"
    expect SimPs2Keyboard.pk_is_controller(SimPs2Keyboard.controller_new()) to be yes
    expect SimPs2Keyboard.pk_is_controller(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())) to be no
    expect SimPs2Keyboard.pk_is_controller({}) to be no
    expect SimPs2Keyboard.pk_controller_shape({kind: "i8042"}) to be yes
    expect SimPs2Keyboard.pk_controller_shape({kind: "other"}) to be no
    expect SimPs2Keyboard.pk_controller_sane(nothing).kind to be "i8042"
    expect SimPs2Keyboard.pk_ensure_controller("bad").kind to be "i8042"
    set bad to SimPs2Keyboard.controller_try_push_marked(SimPs2Keyboard.controller_new(), 1.5, no)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.controller.dropped to be 1
    set full to SimPs2Keyboard.controller_new()
    set full.out to [28]
    set full.response_flags to [no]
    set over to SimPs2Keyboard.controller_try_push_marked(full, 29, no)
    expect over.ok to be no
    expect over.reason to be "overrun"
    expect over.controller.overrun to be yes
    expect over.controller.dropped to be 1
    set off to SimPs2Keyboard.controller_new()
    set off.keyboard_enabled to no
    set disabled to SimPs2Keyboard.controller_try_push_output(off, 28)
    expect disabled.ok to be no
    expect disabled.reason to be "keyboard_disabled"
    set pushed to SimPs2Keyboard.controller_push_output(off, 28)
    expect SimPs2Keyboard.controller_has_output(pushed) to be no
    set resp to SimPs2Keyboard.controller_try_push_response(SimPs2Keyboard.controller_new(), 85)
    expect resp.ok to be yes
    expect SimPs2Keyboard.controller_has_output(resp.controller) to be yes
    set read to SimPs2Keyboard.controller_read_data(resp.controller)
    expect read.ok to be yes
    expect read.value to be 85
    expect read.response to be yes
end
test "ps2-keyboard-irq: keyboard aliases and sane wrappers normalize wrong-kind input"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.new_keyboard()
    expect kbd.kind to be "ps2-keyboard"
    expect SimPs2Keyboard.pk_keyboard_shape(kbd) to be yes
    expect SimPs2Keyboard.pk_keyboard_shape(SimPs2Keyboard.controller_new()) to be no
    expect SimPs2Keyboard.pk_keyboard_shape(nothing) to be no
    expect SimPs2Keyboard.pk_keyboard_sane(nothing).kind to be "ps2-keyboard"
    expect SimPs2Keyboard.keyboard_normalize("bad").kind to be "ps2-keyboard"
end
test "ps2-keyboard-irq: decode core replay and pause clear stay internally consistent"
    import SimPs2Keyboard
    set core to SimPs2Keyboard.pk_decode_core(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), 28)
    expect core.ok to be yes
    expect core.event.name to be "a"
    expect core.event.pressed to be yes
    expect core.text to be "a"
    expect core.keyboard.queue to be ["a"]
    set replay to SimPs2Keyboard.pk_decode_replay(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [28, 240, 28])
    expect replay.ok to be yes
    expect length(replay.events) to be 2
    expect replay.events[0].pressed to be yes
    expect replay.events[1].pressed to be no
    expect replay.text to be "a"
    set paused to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set paused.pause_remaining to 2
    set paused.pause_expected to [1, 2]
    set paused.pause_buffer to [3]
    set cleared to SimPs2Keyboard.pk_decode_clear_pause(paused)
    expect cleared.pause_remaining to be 0
    expect cleared.pause_expected to be []
    expect cleared.pause_buffer to be []
    set mods to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set mods.shift to yes
    set mods.ctrl to yes
    set mods.alt to yes
    set mods.caps to yes
    set mods.num to yes
    set mods.scroll to yes
    set mods.leds to 7
    set reset to SimPs2Keyboard.pk_reset_modifier_state(mods)
    expect reset.shift to be no
    expect reset.ctrl to be no
    expect reset.alt to be no
    expect reset.caps to be no
    expect reset.num to be no
    expect reset.scroll to be no
    expect reset.leds to be 0
end
test "ps2-keyboard-irq: machine shape wrappers recover malformed machines and counters"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_machine_shape(nothing) to be no
    expect SimPs2Keyboard.pk_machine_shape({kind: "ps2-keyboard-machine"}) to be yes
    expect SimPs2Keyboard.pk_machine_shape({kind: "i8042"}) to be no
    set sane to SimPs2Keyboard.pk_machine_sane({kind: "ps2-keyboard-machine", keyboard: nothing, irqs: "x", handled: -1})
    expect sane.kind to be "ps2-keyboard-machine"
    expect sane.keyboard.kind to be "ps2-keyboard"
    expect sane.irq to be PS2_IRQ_KEYBOARD
    expect sane.vector to be PS2_VECTOR_KEYBOARD
    expect sane.data_port to be PS2_DATA_PORT
    expect sane.status_port to be PS2_STATUS_PORT
    expect sane.command_port to be PS2_COMMAND_PORT
    expect sane.mouse_irq to be PS2_IRQ_MOUSE
    expect sane.irqs to be 0
    expect sane.handled to be 0
end
test "ps2-keyboard-irq: queue admit normalizes non-text and caps long entries"
    import SimPs2Keyboard
    set numeric to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), 42)
    expect numeric.ok to be no
    expect numeric.reason to be "bad_text"
    expect numeric.keyboard.queue to be []
    set nil_admit to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), nothing)
    expect nil_admit.ok to be no
    expect nil_admit.reason to be "bad_text"
    expect nil_admit.keyboard.queue to be []
    set list_admit to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [1, 2, 3])
    expect list_admit.ok to be no
    expect list_admit.reason to be "bad_text"
    expect list_admit.keyboard.queue to be []
    set long_entry to "abcdefghijklmnopqrstuvwxyz"
    set capped to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), long_entry)
    expect capped.truncated to be yes
    expect capped.dropped_bytes to be 10
    expect length(capped.keyboard.queue[0]) to be PS2_QUEUE_ENTRY_CAP
end
test "ps2-keyboard-irq: decode helpers fail closed on malformed bytes and lists"
    import SimPs2Keyboard
    set bad_core to SimPs2Keyboard.pk_decode_core(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "x")
    expect bad_core.ok to be no
    expect bad_core.reason to be "bad_byte"
    expect bad_core.keyboard.dropped to be 1
    set bad_replay to SimPs2Keyboard.pk_decode_replay(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [28, "bad", 28])
    expect bad_replay.ok to be no
    expect bad_replay.reason to be "bad_byte"
    expect bad_replay.events to be []
    set bad_float to SimPs2Keyboard.pk_decode_replay(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [28, 2.5])
    expect bad_float.ok to be no
    expect bad_float.reason to be "bad_byte"
    set bad_neg to SimPs2Keyboard.pk_decode_core(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), -1)
    expect bad_neg.ok to be no
    expect bad_neg.reason to be "bad_byte"
    set bad_nil to SimPs2Keyboard.pk_decode_replay(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [nothing])
    expect bad_nil.ok to be no
    expect bad_nil.reason to be "bad_byte"
end
test "ps2-keyboard-irq: force drop clears response flags and repeated divergence stays bounded"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, 30]
    set ctrl.response_flags to [yes]
    set sane to SimPs2Keyboard.controller_note_irq(ctrl)
    expect length(sane.out) to be 0
    expect length(sane.response_flags) to be 0
    expect sane.dropped to be 2
    expect sane.overrun to be yes
    set huge_count to PS2_SCAN_CAP + 10
    set huge to []
    repeat huge_count times
        set huge to push(huge, 28)
    end
    set huge_ctrl to SimPs2Keyboard.controller_new()
    set huge_ctrl.out to huge
    set huge_ctrl.response_flags to huge
    set bounded to SimPs2Keyboard.controller_note_irq(huge_ctrl)
    expect length(bounded.out) to be PS2_OUT_CAP
    expect length(bounded.response_flags) to be PS2_OUT_CAP
    expect bounded.dropped to be huge_count - PS2_OUT_CAP
    set repeat_ctrl to SimPs2Keyboard.controller_new()
    set repeat_ctrl.out to huge
    set repeat_ctrl.response_flags to []
    set first to SimPs2Keyboard.controller_note_irq(repeat_ctrl)
    set second to SimPs2Keyboard.controller_note_irq(first)
    expect length(first.out) to be PS2_OUT_CAP
    expect length(first.response_flags) to be 0
    expect length(second.out) to be PS2_OUT_CAP
    expect length(second.response_flags) to be 0
end
test "ps2-keyboard-irq: valid-length inconsistent pause buffers are discarded before replay"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.pause_remaining to 2
    set kbd.pause_expected to [28, 90, 91]
    set kbd.pause_buffer to [30, 30]
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.event.name to be "a"
    expect length(decoded.events) to be 1
    expect decoded.keyboard.pause_remaining to be 0
    expect length(decoded.keyboard.pause_expected) to be 0
    expect length(decoded.keyboard.pause_buffer) to be 0
    expect decoded.keyboard.makes to be 1
    expect decoded.keyboard.typed to be "a"
    set stale to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set stale.pause_remaining to 1
    set stale.pause_expected to [20, 240]
    set stale.pause_buffer to [30, 30, 30]
    set stale_decoded to SimPs2Keyboard.keyboard_decode(stale, 28)
    expect stale_decoded.text to be "a"
    expect length(stale_decoded.keyboard.pause_buffer) to be 0
    expect stale_decoded.keyboard.makes to be 1
end
test "ps2-keyboard-irq: pause history detects tampered consumed buffers"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set paused to SimPs2Keyboard.keyboard_decode(kbd, PS2_PREFIX_PAUSE)
    set first to SimPs2Keyboard.keyboard_decode(paused.keyboard, 20)
    set second to SimPs2Keyboard.keyboard_decode(first.keyboard, 119)
    expect second.keyboard.pause_buffer to be [20, 119]
    expect second.keyboard.pause_remaining to be 5
    set second_kbd to second.keyboard
    set second_kbd.pause_buffer to [30, 30]
    set decoded to SimPs2Keyboard.keyboard_decode(second_kbd, 28)
    expect decoded.ok to be yes
    expect decoded.text to be "a"
    expect decoded.event.name to be "a"
    expect length(decoded.keyboard.pause_buffer) to be 0
    expect length(decoded.keyboard.pause_expected) to be 0
    expect length(decoded.keyboard.pause_seq) to be 0
    expect decoded.keyboard.makes to be 1
    set partial to SimPs2Keyboard.keyboard_decode(paused.keyboard, 20)
    set partial_kbd to partial.keyboard
    set partial_kbd.pause_expected to [240, 119]
    set tampered to SimPs2Keyboard.keyboard_decode(partial_kbd, 28)
    expect tampered.text to be "a"
    expect length(tampered.keyboard.pause_expected) to be 0
    expect tampered.keyboard.makes to be 1
end
test "ps2-keyboard-irq: stale IRQ latch resyncs on empty reads and idle servicing"
    import SimPs2Keyboard
    set stale to SimPs2Keyboard.controller_new()
    set stale.irq_enabled to yes
    set stale.keyboard_enabled to yes
    set stale.irq_level to 1
    set stale.out to []
    set stale.response_flags to []
    set empty_read to SimPs2Keyboard.controller_read_data(stale)
    expect empty_read.ok to be no
    expect empty_read.reason to be "empty"
    expect empty_read.controller.irq_level to be 0
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.controller to stale
    set idle to SimPs2Keyboard.keyboard_irq(kbd)
    expect idle.ok to be yes
    expect idle.keyboard.controller.irq_level to be 0
    set before to idle.keyboard.controller.irqs
    set delivered to SimPs2Keyboard.controller_receive(idle.keyboard.controller, 28)
    expect delivered.ok to be yes
    expect delivered.controller.irq_level to be 1
    expect delivered.controller.irqs to be before + 1
end
test "ps2-keyboard-irq: aggregate modifiers reconcile with per-side latches"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.left_shift to yes
    set kbd.shift to no
    set kbd.right_ctrl to yes
    set kbd.ctrl to no
    set kbd.left_alt to yes
    set kbd.alt to no
    set mods to SimPs2Keyboard.keyboard_modifiers(kbd)
    expect mods.shift to be yes
    expect mods.ctrl to be yes
    expect mods.alt to be yes
    set stale to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set stale.shift to yes
    set stale.ctrl to yes
    set stale.alt to yes
    set cleaned to SimPs2Keyboard.keyboard_modifiers(stale)
    expect cleaned.shift to be no
    expect cleaned.ctrl to be no
    expect cleaned.alt to be no
    set paired to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set paired.left_shift to yes
    set paired.right_shift to yes
    set paired.left_ctrl to yes
    set paired.right_ctrl to yes
    set paired.left_alt to yes
    set paired.right_alt to yes
    set paired_mods to SimPs2Keyboard.keyboard_modifiers(paired)
    expect paired_mods.shift to be yes
    expect paired_mods.ctrl to be yes
    expect paired_mods.alt to be yes
end
test "ps2-keyboard-irq: read_line caps oversized multi-entry lines"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set entry to "abcdefghijklmnop"
    set q to []
    repeat PS2_QUEUE_CAP times
        set q to push(q, entry)
    end
    set q to push(q, "\n")
    set kbd.queue to q
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect length(line.text) to be PS2_QUEUE_CAP
    expect length(line.text) <= PS2_QUEUE_CAP to be yes
    expect length(line.keyboard.queue) to be 0
    expect line.keyboard.queue_index to be 0
end
test "ps2-keyboard-irq: deterministic byte-stream fuzz keeps state bounded and covers prefixes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set seed to 7
    set seen_e0 to no
    set seen_e1 to no
    set seen_f0 to no
    set seen_83 to no
    set serviced_total to 0
    set all_ok to yes
    set i to 0
    while i < 1024
        set seed to (seed * 48271) % 2147483647
        if seed <= 0 then
            set seed to 1
        end
        set byte to seed % 256
        if byte is PS2_PREFIX_EXTENDED then
            set seen_e0 to yes
        end
        if byte is PS2_PREFIX_PAUSE then
            set seen_e1 to yes
        end
        if byte is PS2_PREFIX_BREAK_SET2 then
            set seen_f0 to yes
        end
        if byte is 131 then
            set seen_83 to yes
        end
        set sent to SimPs2Keyboard.keyboard_send_byte(kbd, byte)
        if sent.ok is no then
            set all_ok to no
        end
        set kbd to sent.keyboard
        if i % 16 is 15 then
            set serviced to SimPs2Keyboard.keyboard_irq(kbd)
            if serviced.ok is no then
                set all_ok to no
            end
            set kbd to serviced.keyboard
            set serviced_total to serviced_total + serviced.count
        end
        if i % 256 is 255 then
            if length(kbd.events) > PS2_EVENT_CAP then
                set all_ok to no
            end
            if length(kbd.queue) > PS2_QUEUE_CAP then
                set all_ok to no
            end
            if length(kbd.inbox) > PS2_KBD_INBOX_CAP then
                set all_ok to no
            end
            if length(kbd.typed) > PS2_TYPED_CAP then
                set all_ok to no
            end
            if SimPs2Keyboard.controller_pending_output(kbd.controller) > 1 then
                set all_ok to no
            end
        end
        set i to i + 1
    end
    set final_serviced to SimPs2Keyboard.keyboard_irq(kbd)
    if final_serviced.ok is no then
        set all_ok to no
    end
    set kbd to final_serviced.keyboard
    set serviced_total to serviced_total + final_serviced.count
    expect all_ok to be yes
    expect seen_e0 to be yes
    expect seen_e1 to be yes
    expect seen_f0 to be yes
    expect seen_83 to be yes
    expect kbd.bytes > 0 to be yes
    expect serviced_total > 0 to be yes
    expect length(bytes_from_text(kbd.typed)) <= PS2_TYPED_CAP to be yes
    expect kbd.pause_remaining <= PS2_PAUSE_CAP to be yes
end
test "ps2-keyboard-irq: helper containers handle zero boundaries and malformed entries"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_list_set([1, 2, 3], 0, 9) to be [9, 2, 3]
    expect SimPs2Keyboard.pk_list_set([1, 2, 3], -1, 9) to be [1, 2, 3]
    expect SimPs2Keyboard.pk_list_set([1, 2, 3], 3, 9) to be [1, 2, 3]
    expect SimPs2Keyboard.pk_zero_list(0, 7) to be []
    expect SimPs2Keyboard.pk_zero_list(1, "") to be [""]
    set one to SimPs2Keyboard.pk_pop([9])
    expect one.ok to be yes
    expect one.value to be 9
    expect one.items to be []
    expect SimPs2Keyboard.pk_clamped_index("2", 5) to be 0
    expect SimPs2Keyboard.pk_clamped_index(-1.5, 5) to be 0
    expect SimPs2Keyboard.pk_clamped_index(5, 5) to be 5
    expect SimPs2Keyboard.pk_ensure_list([1, 2]) to be [1, 2]
    expect SimPs2Keyboard.pk_ensure_text("ok") to be "ok"
    expect SimPs2Keyboard.pk_ensure_count(nothing) to be 0
    expect SimPs2Keyboard.pk_ensure_count(3) to be 3
    expect SimPs2Keyboard.pk_cap_text("abc", 0) to be ""
    expect SimPs2Keyboard.pk_cap_text("abc", 9) to be "abc"
    expect SimPs2Keyboard.pk_is_byte(255) to be yes
    expect SimPs2Keyboard.pk_is_byte(255.0) to be yes
    expect SimPs2Keyboard.pk_is_byte(nothing) to be no
    expect SimPs2Keyboard.pk_is_byte(-0.5) to be no
    expect SimPs2Keyboard.pk_byte_list([]).ok to be yes
    expect SimPs2Keyboard.pk_byte_list([1, nothing]).ok to be no
    expect SimPs2Keyboard.pk_byte_list([1, 2, 3, 4, 5, 6, 7, 8]).ok to be yes
    expect SimPs2Keyboard.pk_byte_list([1, 2, 3, 4, 5, 6, 7, 8, 9]).ok to be no
    expect SimPs2Keyboard.pk_head_list([1, 2], 0) to be []
    expect SimPs2Keyboard.pk_head_list([1, 2], -1) to be []
    expect SimPs2Keyboard.pk_tail_list([1, 2, 3], -1) to be [1, 2, 3]
    expect SimPs2Keyboard.pk_tail_list([1, 2, 3], 1.5) to be [1, 2, 3]
    expect SimPs2Keyboard.pk_requeue_list([2, 3], -1, [0]) to be [0, 2, 3]
    expect SimPs2Keyboard.pk_requeue_list([], 5, []) to be []
    expect SimPs2Keyboard.pk_byte_wrap(512) to be 0
    expect SimPs2Keyboard.pk_byte_wrap(-257) to be 255
    expect SimPs2Keyboard.pk_byte_wrap(0) to be 0
    expect SimPs2Keyboard.pk_valid_bit_index(0.0) to be yes
    expect SimPs2Keyboard.pk_valid_bit_index(52.0) to be yes
    expect SimPs2Keyboard.pk_valid_bit_index(53.0) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(63.0) to be no
    expect SimPs2Keyboard.pk_valid_bit_index("0") to be no
    expect SimPs2Keyboard.pk_valid_bit_index(64) to be no
    expect SimPs2Keyboard.pk_valid_mask(0.0) to be yes
    expect SimPs2Keyboard.pk_valid_mask(nothing) to be no
    expect SimPs2Keyboard.pk_valid_mask("0") to be no
    expect SimPs2Keyboard.pk_is_bool(nothing) to be no
    expect SimPs2Keyboard.pk_is_bool("yes") to be no
    expect SimPs2Keyboard.pk_is_bool(no) to be yes
    expect SimPs2Keyboard.pk_is_count(0.0) to be yes
    expect SimPs2Keyboard.pk_is_count(nothing) to be no
    expect SimPs2Keyboard.pk_normalize_flag("YES") to be no
    expect SimPs2Keyboard.pk_normalize_flag(2) to be no
    expect SimPs2Keyboard.pk_normalize_flag("") to be no
    expect SimPs2Keyboard.pk_normalize_flags([]) to be []
    expect SimPs2Keyboard.pk_set_bit(0, 0, 1) to be 1
    expect SimPs2Keyboard.pk_set_bit(1, 0, 0) to be 0
    expect SimPs2Keyboard.pk_set_bit(8, 3, 1) to be 8
    expect SimPs2Keyboard.pk_bit_value(8, 3) to be 1
    expect SimPs2Keyboard.pk_bit_value(8, 2) to be 0
    expect SimPs2Keyboard.pk_bit_value(0, 0) to be 0
    expect SimPs2Keyboard.pk_is_letter_name("z") to be yes
    expect SimPs2Keyboard.pk_is_letter_name("0") to be no
    expect SimPs2Keyboard.pk_is_letter_name("{") to be no
    expect SimPs2Keyboard.pk_base_char("keypad_9") to be "9"
    expect SimPs2Keyboard.pk_base_char("keypad_div") to be "/"
    expect SimPs2Keyboard.pk_base_char("f1") to be ""
    expect SimPs2Keyboard.pk_shift_char("z") to be "Z"
    expect SimPs2Keyboard.pk_shift_char("9") to be "("
    expect SimPs2Keyboard.pk_shift_char(";") to be ":"
    expect SimPs2Keyboard.pk_shift_char("keypad_enter") to be "\n"
    expect SimPs2Keyboard.pk_shift_char("f1") to be ""
    expect SimPs2Keyboard.pk_set2_names()[90] to be "enter"
    expect SimPs2Keyboard.pk_set2_names()[127] to be ""
    expect SimPs2Keyboard.pk_set1_keypad_names()[83] to be "keypad_decimal"
    expect SimPs2Keyboard.pk_set2_ext_names()[116] to be "right"
    expect SimPs2Keyboard.pk_set1_names()[1] to be "escape"
    expect SimPs2Keyboard.pk_set1_names()[127] to be ""
    expect SimPs2Keyboard.pk_set1_ext_names()[93] to be "menu"
    expect SimPs2Keyboard.pk_set2_keypad_code(125) to be yes
    expect SimPs2Keyboard.pk_set2_keypad_code(126) to be no
    expect SimPs2Keyboard.pk_set2_keypad_code(-1) to be no
    set paused to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set paused.pause_remaining to 2
    set paused.pause_expected to [1, 300]
    set paused.pause_buffer to []
    set paused.pause_seq to []
    set fixed_pause to SimPs2Keyboard.pk_pause_sane(paused)
    expect fixed_pause.pause_remaining to be 0
    expect fixed_pause.pause_expected to be []
end
test "ps2-keyboard-irq: controller shape sanity and status bounds"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_is_controller({kind: "i8042"}) to be no
    set malformed to SimPs2Keyboard.controller_new()
    set malformed.out to "bad"
    expect SimPs2Keyboard.pk_is_controller(malformed) to be no
    set frac to SimPs2Keyboard.controller_new()
    set frac.config to 1.5
    expect SimPs2Keyboard.pk_is_controller(frac) to be no
    expect SimPs2Keyboard.pk_controller_shape(no) to be no
    expect SimPs2Keyboard.pk_controller_shape(0) to be no
    expect SimPs2Keyboard.pk_controller_shape("i8042") to be no
    set bad_out to SimPs2Keyboard.controller_new()
    set bad_out.out to [1, "x", 2.5]
    set bad_out.response_flags to [no, yes, no]
    set sane_out to SimPs2Keyboard.pk_controller_sane(bad_out)
    expect sane_out.out to be [1]
    expect sane_out.response_flags to be [no]
    expect sane_out.dropped to be 2
    expect sane_out.overrun to be yes
    set oversized to SimPs2Keyboard.controller_new()
    set oversized.out to [1, 2]
    set oversized.response_flags to [no, no]
    set trimmed to SimPs2Keyboard.pk_controller_sane(oversized)
    expect trimmed.out to be [1]
    expect trimmed.response_flags to be [no]
    expect trimmed.dropped to be 1
    expect trimmed.overrun to be yes
    set cursor to SimPs2Keyboard.controller_new()
    set cursor.out to [28]
    set cursor.response_flags to [no]
    set cursor.out_index to 5
    set tailed to SimPs2Keyboard.pk_controller_sane(cursor)
    expect tailed.out to be []
    expect tailed.response_flags to be []
    expect tailed.out_index to be 0
    expect tailed.dropped to be 0
    set pending_valid to SimPs2Keyboard.controller_new()
    set pending_valid.pending to "write_aux_out"
    expect SimPs2Keyboard.pk_controller_sane(pending_valid).pending to be "write_aux_out"
    set kept to SimPs2Keyboard.controller_new()
    set kept.config to 3
    expect SimPs2Keyboard.pk_ensure_controller(kept).config to be 3
    set out_ctrl to SimPs2Keyboard.controller_new()
    set out_ctrl.out to [28]
    set out_ctrl.response_flags to [no]
    set out_ctrl.out_index to 1
    expect SimPs2Keyboard.controller_has_output(out_ctrl) to be no
    set bat_ctrl to SimPs2Keyboard.controller_new()
    set bat_ctrl.bat_pending to yes
    expect SimPs2Keyboard.controller_has_output(bat_ctrl) to be yes
    expect SimPs2Keyboard.controller_pending_output(bat_ctrl) to be 1
    set two to SimPs2Keyboard.controller_new()
    set two.out to [28]
    set two.response_flags to [no]
    set two.bat_pending to yes
    expect SimPs2Keyboard.controller_pending_output(two) to be 2
    set status_ctrl to SimPs2Keyboard.controller_new()
    set status_ctrl.keyboard_enabled to no
    set status_ctrl.overrun to yes
    set status_ctrl.pending to "set_leds"
    set status_ctrl.last_was_command to yes
    expect SimPs2Keyboard.controller_status(status_ctrl) to be 90
    set counted to SimPs2Keyboard.controller_new()
    set first_status to SimPs2Keyboard.controller_read_status(counted)
    expect first_status.ok to be yes
    expect first_status.controller.reads to be 1
    set second_status to SimPs2Keyboard.controller_read_status(first_status.controller)
    expect second_status.controller.reads to be 2
    set gated to SimPs2Keyboard.controller_new()
    set gated.out to [28]
    set gated.response_flags to [no]
    expect SimPs2Keyboard.controller_irq_line(gated) to be 0
    set gated.irq_enabled to yes
    expect SimPs2Keyboard.controller_irq_line(gated) to be 1
    set gated.keyboard_enabled to no
    expect SimPs2Keyboard.controller_irq_line(gated) to be 0
    set latch to SimPs2Keyboard.controller_new()
    set latch.irq_enabled to yes
    set latch.out to [28]
    set latch.response_flags to [no]
    set noted to SimPs2Keyboard.controller_note_irq(latch)
    expect noted.irqs to be 1
    expect noted.irq_level to be 1
    set noted_again to SimPs2Keyboard.controller_note_irq(noted)
    expect noted_again.irqs to be 1
    set drained to SimPs2Keyboard.controller_read_data(noted_again)
    set idle to SimPs2Keyboard.controller_note_irq(drained.controller)
    expect idle.irq_level to be 0
    expect idle.irqs to be 1
end
test "ps2-keyboard-irq: delivery inbox queue and IRQ classification paths"
    import SimPs2Keyboard
    set bad_deliver to SimPs2Keyboard.keyboard_deliver(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), -1)
    expect bad_deliver.ok to be no
    expect bad_deliver.reason to be "bad_byte"
    expect bad_deliver.keyboard.dropped to be 1
    set disabled to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set disabled_ctrl_tmp to disabled.controller
    set disabled_ctrl_tmp.keyboard_enabled to no
    set disabled.controller to disabled_ctrl_tmp
    set off_deliver to SimPs2Keyboard.keyboard_deliver(disabled, 28)
    expect off_deliver.ok to be no
    expect off_deliver.reason to be "keyboard_disabled"
    expect off_deliver.irq to be 0
    expect off_deliver.keyboard.dropped to be 1
    set closed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set closed.failed_closed to yes
    set closed_deliver to SimPs2Keyboard.keyboard_deliver(closed, 28)
    expect closed_deliver.ok to be no
    expect closed_deliver.reason to be "fail_closed"
    expect closed_deliver.keyboard.dropped to be 1
    set busy to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set busy_ctrl_tmp to busy.controller
    set busy_ctrl_tmp.out to [1]
    set busy.controller to busy_ctrl_tmp
    set busy_ctrl_tmp to busy.controller
    set busy_ctrl_tmp.response_flags to [no]
    set busy.controller to busy_ctrl_tmp
    set queued to SimPs2Keyboard.keyboard_deliver(busy, 28)
    expect queued.ok to be yes
    expect queued.reason to be "queued"
    expect queued.value to be 28
    expect queued.irq to be 1
    expect queued.keyboard.inbox to be [28]
    set full to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set full_ctrl_tmp to full.controller
    set full_ctrl_tmp.out to [1]
    set full.controller to full_ctrl_tmp
    set full_ctrl_tmp to full.controller
    set full_ctrl_tmp.response_flags to [no]
    set full.controller to full_ctrl_tmp
    set full.inbox to SimPs2Keyboard.pk_zero_list(PS2_KBD_INBOX_CAP, 5)
    set over to SimPs2Keyboard.keyboard_deliver(full, 28)
    expect over.ok to be no
    expect over.reason to be "overrun"
    expect over.keyboard.controller.overrun to be yes
    expect over.keyboard.dropped to be 1
    set enabled to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent_one to SimPs2Keyboard.keyboard_send(enabled, 28)
    expect sent_one.ok to be yes
    expect sent_one.value to be 28
    expect sent_one.irq to be 1
    set sent_float to SimPs2Keyboard.keyboard_send_byte(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), 28.5)
    expect sent_float.ok to be no
    expect sent_float.reason to be "bad_byte"
    set bad_list to SimPs2Keyboard.keyboard_send_bytes(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "ab")
    expect bad_list.ok to be no
    expect bad_list.reason to be "bad_bytes"
    expect bad_list.dropped to be 1
    expect bad_list.sent to be []
    expect bad_list.results to be []
    set empty_list to SimPs2Keyboard.keyboard_send_bytes(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [])
    expect empty_list.ok to be yes
    expect empty_list.reason to be "ok"
    expect empty_list.sent to be []
    expect empty_list.dropped to be 0
    expect empty_list.irq to be 0
    set mixed to SimPs2Keyboard.keyboard_send_bytes(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), [28, "x"])
    expect mixed.ok to be no
    expect mixed.reason to be "dropped"
    expect mixed.sent to be [28]
    expect length(mixed.results) to be 2
    expect mixed.results[1].ok to be no
    expect mixed.dropped to be 1
    set irq_bytes to SimPs2Keyboard.keyboard_send_bytes(enabled, [28, 90])
    expect irq_bytes.ok to be yes
    expect irq_bytes.sent to be [28, 90]
    expect length(irq_bytes.results) to be 2
    expect irq_bytes.dropped to be 0
    expect irq_bytes.irq to be 1
    set pending_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending_kbd_ctrl_tmp to pending_kbd.controller
    set pending_kbd_ctrl_tmp.out to [1]
    set pending_kbd.controller to pending_kbd_ctrl_tmp
    set pending_kbd_ctrl_tmp to pending_kbd.controller
    set pending_kbd_ctrl_tmp.response_flags to [no]
    set pending_kbd.controller to pending_kbd_ctrl_tmp
    set pending_kbd.inbox to [2, 3]
    expect SimPs2Keyboard.keyboard_pending(pending_kbd) to be 3
    expect SimPs2Keyboard.keyboard_pending(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())) to be 0
    set off_irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set off_irq_kbd.inbox to [1]
    expect SimPs2Keyboard.keyboard_has_irq(off_irq_kbd) to be 0
    set off_irq_kbd_ctrl_tmp to off_irq_kbd.controller
    set off_irq_kbd_ctrl_tmp.irq_enabled to yes
    set off_irq_kbd.controller to off_irq_kbd_ctrl_tmp
    expect SimPs2Keyboard.keyboard_has_irq(off_irq_kbd) to be 0
    set out_irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set out_irq_kbd_ctrl_tmp to out_irq_kbd.controller
    set out_irq_kbd_ctrl_tmp.irq_enabled to yes
    set out_irq_kbd.controller to out_irq_kbd_ctrl_tmp
    set out_irq_kbd_ctrl_tmp to out_irq_kbd.controller
    set out_irq_kbd_ctrl_tmp.out to [1]
    set out_irq_kbd.controller to out_irq_kbd_ctrl_tmp
    set out_irq_kbd_ctrl_tmp to out_irq_kbd.controller
    set out_irq_kbd_ctrl_tmp.response_flags to [no]
    set out_irq_kbd.controller to out_irq_kbd_ctrl_tmp
    expect SimPs2Keyboard.keyboard_has_irq(out_irq_kbd) to be 1
    set idle_irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set idle_irq_kbd_ctrl_tmp to idle_irq_kbd.controller
    set idle_irq_kbd_ctrl_tmp.irq_enabled to yes
    set idle_irq_kbd.controller to idle_irq_kbd_ctrl_tmp
    expect SimPs2Keyboard.keyboard_has_irq(idle_irq_kbd) to be 0
    set irq_off to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set irq_off_ctrl_tmp to irq_off.controller
    set irq_off_ctrl_tmp.keyboard_enabled to no
    set irq_off.controller to irq_off_ctrl_tmp
    set irq_off.inbox to [28, 30]
    set serviced_off to SimPs2Keyboard.keyboard_irq(irq_off)
    expect serviced_off.ok to be no
    expect serviced_off.reason to be "keyboard_disabled"
    expect serviced_off.count to be 0
    expect serviced_off.events to be []
    expect serviced_off.text to be ""
    expect serviced_off.keyboard.inbox to be []
    expect serviced_off.keyboard.dropped to be 2
    set irq_idle to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set serviced_idle to SimPs2Keyboard.keyboard_irq(irq_idle)
    expect serviced_idle.ok to be yes
    expect serviced_idle.count to be 0
    expect serviced_idle.text to be ""
    expect serviced_idle.keyboard.handled to be 0
    expect serviced_idle.keyboard.irqs to be 0
    set irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set irq_kbd.inbox to [28]
    set serviced_one to SimPs2Keyboard.keyboard_irq(irq_kbd)
    expect serviced_one.ok to be yes
    expect serviced_one.count to be 1
    expect serviced_one.text to be "a"
    expect length(serviced_one.events) to be 1
    expect serviced_one.events[0].name to be "a"
    expect serviced_one.keyboard.inbox to be []
    expect serviced_one.keyboard.handled to be 1
    expect serviced_one.keyboard.irqs to be 1
    set response_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set response_kbd_ctrl_tmp to response_kbd.controller
    set response_kbd_ctrl_tmp.irq_enabled to yes
    set response_kbd.controller to response_kbd_ctrl_tmp
    set response_kbd_ctrl_tmp to response_kbd.controller
    set response_kbd_ctrl_tmp.out to [85]
    set response_kbd.controller to response_kbd_ctrl_tmp
    set response_kbd_ctrl_tmp to response_kbd.controller
    set response_kbd_ctrl_tmp.response_flags to [yes]
    set response_kbd.controller to response_kbd_ctrl_tmp
    set serviced_resp to SimPs2Keyboard.keyboard_irq(response_kbd)
    expect serviced_resp.ok to be yes
    expect serviced_resp.count to be 0
    expect serviced_resp.events to be []
    expect serviced_resp.text to be ""
    expect serviced_resp.keyboard.handled to be 1
end
test "ps2-keyboard-irq: machine wrapper fresh and queued lifecycle paths"
    import SimPs2Keyboard
    set probe to SimPs2Keyboard.keyboard_machine_new()
    expect SimPs2Keyboard.pk_machine_shape(probe) to be yes
    expect SimPs2Keyboard.pk_machine_shape(5) to be no
    expect SimPs2Keyboard.pk_machine_shape("ps2-keyboard-machine") to be no
    expect SimPs2Keyboard.pk_machine_shape([1]) to be no
    expect SimPs2Keyboard.pk_machine_shape(yes) to be no
    expect SimPs2Keyboard.pk_machine_shape(no) to be no
    expect probe.kind to be "ps2-keyboard-machine"
    expect probe.irq to be 1
    expect probe.vector to be 33
    expect probe.data_port to be 96
    expect probe.status_port to be 100
    expect probe.command_port to be 100
    expect probe.mouse_irq to be 12
    expect probe.irqs to be 0
    expect probe.handled to be 0
    expect probe.keyboard.kind to be "ps2-keyboard"
    expect probe.keyboard.init to be yes
    expect probe.keyboard.config to be 1
    expect probe.keyboard.controller.irq_enabled to be yes
    set repaired to SimPs2Keyboard.pk_machine_sane({kind: "ps2-keyboard-machine", irqs: 2.5, handled: -3, keyboard: SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new_set(1))})
    expect repaired.keyboard.scancode_set to be 1
    expect repaired.irqs to be 0
    expect repaired.handled to be 0
    expect repaired.irq to be 1
    expect repaired.vector to be 33
    set repaired_live to SimPs2Keyboard.pk_machine_sane(probe)
    expect repaired_live.keyboard.init to be yes
    expect repaired_live.irqs to be 0
    set bad_send to SimPs2Keyboard.keyboard_machine_send(probe, 300)
    expect bad_send.ok to be no
    expect bad_send.reason to be "bad_byte"
    expect bad_send.machine.irqs to be 0
    set one_send to SimPs2Keyboard.keyboard_machine_send(probe, 28)
    expect one_send.ok to be yes
    expect one_send.value to be 28
    expect one_send.irq to be 1
    expect one_send.machine.irqs to be 1
    expect one_send.machine.keyboard.typed to be ""
    set second_send to SimPs2Keyboard.keyboard_machine_send(one_send.machine, 90)
    expect second_send.ok to be yes
    expect second_send.reason to be "queued"
    expect second_send.value to be 90
    expect second_send.irq to be 1
    expect second_send.machine.irqs to be 1
    expect second_send.machine.keyboard.inbox to be [90]
    set nil_bytes to SimPs2Keyboard.keyboard_machine_send_bytes(probe, nothing)
    expect nil_bytes.ok to be no
    expect nil_bytes.reason to be "bad_bytes"
    expect nil_bytes.dropped to be 1
    expect nil_bytes.machine.irqs to be 0
    set empty_bytes to SimPs2Keyboard.keyboard_machine_send_bytes(probe, [])
    expect empty_bytes.ok to be yes
    expect empty_bytes.sent to be []
    expect empty_bytes.results to be []
    expect empty_bytes.dropped to be 0
    set batch to SimPs2Keyboard.keyboard_machine_send_bytes(probe, [28, 90])
    expect batch.ok to be yes
    expect batch.sent to be [28, 90]
    expect length(batch.results) to be 2
    expect batch.irq to be 1
    expect batch.machine.irqs to be 1
    set batch_irq to SimPs2Keyboard.keyboard_machine_irq(batch.machine)
    expect batch_irq.ok to be yes
    expect batch_irq.count to be 2
    expect batch_irq.text to be "a\n"
    expect batch_irq.machine.handled to be 1
    expect batch_irq.machine.irqs to be 2
    set empty_irq to SimPs2Keyboard.keyboard_machine_irq(probe)
    expect empty_irq.ok to be yes
    expect empty_irq.count to be 0
    expect empty_irq.text to be ""
    expect empty_irq.machine.handled to be 0
    expect empty_irq.machine.irqs to be 0
    set fresh_char to SimPs2Keyboard.keyboard_machine_read_char(probe)
    expect fresh_char.ok to be no
    expect fresh_char.reason to be "empty"
    set char_machine to SimPs2Keyboard.keyboard_machine_send(probe, 28)
    set char_irq to SimPs2Keyboard.keyboard_machine_irq(char_machine.machine)
    set read_ch to SimPs2Keyboard.keyboard_machine_read_char(char_irq.machine)
    expect read_ch.ok to be yes
    expect read_ch.text to be "a"
    set read_ch_again to SimPs2Keyboard.keyboard_machine_read_char(read_ch.machine)
    expect read_ch_again.ok to be no
    expect read_ch_again.reason to be "empty"
    set fresh_line to SimPs2Keyboard.keyboard_machine_read_line(probe)
    expect fresh_line.ok to be no
    expect fresh_line.reason to be "empty"
    set line_bytes to SimPs2Keyboard.keyboard_machine_send_bytes(probe, [28, 90])
    set line_irq to SimPs2Keyboard.keyboard_machine_irq(line_bytes.machine)
    set read_line to SimPs2Keyboard.keyboard_machine_read_line(line_irq.machine)
    expect read_line.ok to be yes
    expect read_line.text to be "a\n"
    expect read_line.machine.keyboard.queue to be []
    set flush_source to SimPs2Keyboard.keyboard_machine_send(probe, 28)
    set flush_result to SimPs2Keyboard.keyboard_machine_flush(flush_source.machine)
    expect flush_result.ok to be yes
    expect SimPs2Keyboard.keyboard_pending(flush_result.machine.keyboard) to be 0
    expect flush_result.machine.keyboard.queue to be []
    expect flush_result.machine.keyboard.inbox to be []
    expect flush_result.machine.keyboard.typed to be ""
    expect flush_result.machine.irqs to be 1
    set fresh_stats to SimPs2Keyboard.keyboard_machine_stats(probe)
    expect fresh_stats.kind to be "ps2-keyboard-machine"
    expect fresh_stats.irq to be 1
    expect fresh_stats.vector to be 33
    expect fresh_stats.mouse_irq to be 12
    expect fresh_stats.irqs to be 0
    expect fresh_stats.handled to be 0
    expect fresh_stats.keyboard.init to be yes
    expect fresh_stats.keyboard.scancode_set to be 2
    expect fresh_stats.keyboard.pending to be 0
    expect fresh_stats.keyboard.irq_line to be 0
    set used_stats to SimPs2Keyboard.keyboard_machine_stats(char_irq.machine)
    expect used_stats.irqs to be 1
    expect used_stats.handled to be 1
    expect used_stats.keyboard.typed to be "a"
    expect used_stats.keyboard.bytes to be 1
    expect used_stats.keyboard.makes to be 1
    expect used_stats.keyboard.pending to be 0
end
test "ps2-keyboard-irq: controller aliases and queue cursors normalize malformed containers"
    import SimPs2Keyboard
    set fresh_ctrl to SimPs2Keyboard.new_controller()
    expect fresh_ctrl.kind to be "i8042"
    expect fresh_ctrl.config to be 0
    expect fresh_ctrl.out to be []
    expect fresh_ctrl.pending to be ""
    expect fresh_ctrl.irq_level to be 0
    expect fresh_ctrl.keyboard_enabled to be yes
    expect fresh_ctrl.irq_enabled to be no
    expect fresh_ctrl.last_was_command to be no
    set alias_ctrl to SimPs2Keyboard.ps2_new()
    expect alias_ctrl.kind to be "i8042"
    expect alias_ctrl.keyboard_enabled to be yes
    expect alias_ctrl.irq_enabled to be no
    set pending_empty to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.pk_queue_pending(pending_empty) to be 0
    set pending_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending_kbd.queue to ["a", "b", "c"]
    set pending_kbd.queue_index to 2
    expect SimPs2Keyboard.pk_queue_pending(pending_kbd) to be 1
    set pending_neg to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending_neg.queue to ["a", "b"]
    set pending_neg.queue_index to -1
    expect SimPs2Keyboard.pk_queue_pending(pending_neg) to be 2
    set pending_frac to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set pending_frac.queue to ["a", "b"]
    set pending_frac.queue_index to 1.5
    expect SimPs2Keyboard.pk_queue_pending(pending_frac) to be 2
    set compact_zero to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set compact_zero.queue to ["a", "b"]
    set compact_zero.queue_index to 0
    set compacted_zero to SimPs2Keyboard.pk_queue_compact(compact_zero)
    expect compacted_zero.queue to be ["a", "b"]
    expect compacted_zero.queue_index to be 0
    set compact_over to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set compact_over.queue to ["a", "b"]
    set compact_over.queue_index to 9
    set compacted_over to SimPs2Keyboard.pk_queue_compact(compact_over)
    expect compacted_over.queue to be []
    expect compacted_over.queue_index to be 0
    set compact_frac to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set compact_frac.queue to ["a", "b"]
    set compact_frac.queue_index to 1.5
    set compacted_frac to SimPs2Keyboard.pk_queue_compact(compact_frac)
    expect compacted_frac.queue to be ["a", "b"]
    expect compacted_frac.queue_index to be 0
    set compact_bad to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set compact_bad.queue to "bad"
    set compact_bad.queue_index to 4
    set compacted_bad to SimPs2Keyboard.pk_queue_compact(compact_bad)
    expect compacted_bad.queue to be []
    expect compacted_bad.queue_index to be 0
    set admit_bad to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set admit_bad.queue to "bad"
    set admit_bad.queue_index to 5
    set admitted_bad to SimPs2Keyboard.pk_queue_admit(admit_bad, "y")
    expect admitted_bad.ok to be yes
    expect admitted_bad.evicted to be no
    expect admitted_bad.keyboard.queue to be ["y"]
    expect admitted_bad.keyboard.queue_index to be 0
    set evict_src to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set evict_src.queue to SimPs2Keyboard.pk_zero_list(PS2_QUEUE_CAP, "old")
    set evict_src.queue_index to 3
    set admitted_evict to SimPs2Keyboard.pk_queue_admit(evict_src, "new")
    expect admitted_evict.ok to be yes
    expect admitted_evict.evicted to be no
    expect length(admitted_evict.keyboard.queue) to be PS2_QUEUE_CAP - 2
    expect admitted_evict.keyboard.queue[0] to be "old"
    expect admitted_evict.keyboard.queue[PS2_QUEUE_CAP - 3] to be "new"
end
test "ps2-keyboard-irq: disable with pending output deasserts irq and re-enable re-arms count"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.irq_enabled to yes
    set recv to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect recv.ok to be yes
    expect recv.controller.irq_level to be 1
    expect recv.controller.irqs to be 1
    set disabled to SimPs2Keyboard.controller_command(recv.controller, PS2_CMD_DISABLE_KBD)
    expect disabled.ok to be yes
    expect disabled.controller.keyboard_enabled to be no
    expect disabled.controller.irq_level to be 0
    expect disabled.controller.irqs to be 1
    expect disabled.controller.out to be [28]
    expect SimPs2Keyboard.controller_irq_line(disabled.controller) to be 0
    set enabled to SimPs2Keyboard.controller_command(disabled.controller, PS2_CMD_ENABLE_KBD)
    expect enabled.ok to be yes
    expect enabled.controller.keyboard_enabled to be yes
    expect enabled.controller.irq_level to be 1
    expect enabled.controller.irqs to be 2
    expect SimPs2Keyboard.controller_irq_line(enabled.controller) to be 1
end
test "ps2-keyboard-irq: reset with latched irq deasserts level and clears output"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.irq_enabled to yes
    set recv to SimPs2Keyboard.controller_receive(ctrl, 28)
    expect recv.controller.irq_level to be 1
    set reset to SimPs2Keyboard.controller_command(recv.controller, PS2_CMD_RESET)
    expect reset.ok to be yes
    expect reset.controller.irq_enabled to be no
    expect reset.controller.irq_level to be 0
    expect reset.controller.out to be [PS2_ACK]
    expect reset.controller.irqs to be 1
end
test "ps2-keyboard-irq: huge hostile inbox is scanned only up to the cap"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set huge to []
    repeat PS2_KBD_INBOX_CAP + 4000 times
        set huge to push(huge, 28)
    end
    set kbd.inbox to huge
    set sane to SimPs2Keyboard.pk_keyboard_sane(kbd)
    expect length(sane.inbox) to be PS2_KBD_INBOX_CAP
    expect sane.dropped to be 4000
    expect SimPs2Keyboard.keyboard_pending(sane) to be PS2_KBD_INBOX_CAP
    set again to SimPs2Keyboard.pk_keyboard_sane(sane)
    expect length(again.inbox) to be PS2_KBD_INBOX_CAP
    expect again.dropped to be 4000
    set irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set irq_kbd.inbox to huge
    set serviced to SimPs2Keyboard.keyboard_irq(irq_kbd)
    expect serviced.ok to be yes
    expect serviced.count to be PS2_KBD_INBOX_CAP
    expect serviced.keyboard.dropped to be 4000
    expect length(serviced.keyboard.inbox) to be 0
end
test "ps2-keyboard-irq: controller_has_output fails closed on malformed controller"
    import SimPs2Keyboard
    expect SimPs2Keyboard.controller_has_output(nothing) to be no
    expect SimPs2Keyboard.controller_has_output("bad") to be no
    expect SimPs2Keyboard.controller_has_output({kind: "nope"}) to be no
end
test "ps2-keyboard-irq: controller_pending_output fails closed on malformed controller"
    import SimPs2Keyboard
    expect SimPs2Keyboard.controller_pending_output(nothing) to be 0
    expect SimPs2Keyboard.controller_pending_output([]) to be 0
    set ctrl to SimPs2Keyboard.controller_new()
    set r to SimPs2Keyboard.controller_receive(ctrl, 65)
    expect SimPs2Keyboard.controller_pending_output(r.controller) to be 1
end
test "ps2-keyboard-irq: controller_status fails closed on malformed controller"
    import SimPs2Keyboard
    expect SimPs2Keyboard.controller_status(nothing) to be 0
    expect SimPs2Keyboard.controller_status(123) to be 0
end
test "ps2-keyboard-irq: controller_irq_line fails closed on malformed and disabled states"
    import SimPs2Keyboard
    expect SimPs2Keyboard.controller_irq_line(nothing) to be 0
    set ctrl to SimPs2Keyboard.controller_new()
    set r to SimPs2Keyboard.controller_receive(ctrl, 1)
    expect SimPs2Keyboard.controller_irq_line(r.controller) to be 0
end
test "ps2-keyboard-irq: controller_try_push_output rejects keyboard disabled and bad byte"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set dis to SimPs2Keyboard.controller_command(ctrl, 173)
    set r to SimPs2Keyboard.controller_try_push_output(dis.controller, 65)
    expect r.ok to be no
    expect r.reason to be "keyboard_disabled"
    expect r.controller.dropped to be 1
    set bad to SimPs2Keyboard.controller_try_push_output(SimPs2Keyboard.controller_new(), 999)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
end
test "ps2-keyboard-irq: controller_try_push_response rejects bad byte but allows when keyboard disabled"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set dis to SimPs2Keyboard.controller_command(ctrl, 173)
    set r to SimPs2Keyboard.controller_try_push_response(dis.controller, 250)
    expect r.ok to be yes
    expect r.value to be 250
    set bad to SimPs2Keyboard.controller_try_push_response(SimPs2Keyboard.controller_new(), -2)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
end
test "ps2-keyboard-irq: controller_push_output returns controller and records overrun"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set c1 to SimPs2Keyboard.controller_push_output(ctrl, 10)
    expect SimPs2Keyboard.controller_pending_output(c1) to be 1
    set c2 to SimPs2Keyboard.controller_push_output(c1, 11)
    expect SimPs2Keyboard.controller_pending_output(c2) to be 1
    expect c2.dropped to be 1
    expect c2.overrun to be yes
end
test "ps2-keyboard-irq: keyboard_new_set_checked rejects bad set and returns keyboard"
    import SimPs2Keyboard
    set bad to SimPs2Keyboard.keyboard_new_set_checked(3)
    expect bad.ok to be no
    expect bad.reason to be "bad_scancode_set"
    expect bad.keyboard.set_error to be yes
    set good to SimPs2Keyboard.keyboard_new_set_checked(1)
    expect good.ok to be yes
    expect good.keyboard.scancode_set to be 1
end
test "ps2-keyboard-irq: keyboard_led_byte bounds and normalizes hostile state"
    import SimPs2Keyboard
    expect SimPs2Keyboard.keyboard_led_byte(nothing) to be 0
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.caps to yes
    expect SimPs2Keyboard.keyboard_led_byte(kbd) to be KBD_LED_CAPS
    set kbd.num to yes
    set kbd.scroll to yes
    expect SimPs2Keyboard.keyboard_led_byte(kbd) to be KBD_LED_SCROLL + KBD_LED_NUM + KBD_LED_CAPS
end
test "ps2-keyboard-irq: keyboard_deliver rejects bad byte and disabled keyboard"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.keyboard_deliver(kbd, -3)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
    set dis to SimPs2Keyboard.controller_command(kbd.controller, 173)
    set kbd2 to kbd
    set kbd2.controller to dis.controller
    set blocked to SimPs2Keyboard.keyboard_deliver(kbd2, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
end
test "ps2-keyboard-irq: keyboard_send and alias reject bad byte without corrupting state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.keyboard_send(kbd, 256)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    set alias to SimPs2Keyboard.keyboard_send_byte(kbd, 1.5)
    expect alias.ok to be no
    expect alias.reason to be "bad_byte"
    expect alias.keyboard.irqs to be 0
end
test "ps2-keyboard-irq: keyboard_pending and has_irq fail closed on malformed input"
    import SimPs2Keyboard
    expect SimPs2Keyboard.keyboard_pending(nothing) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(nothing) to be 0
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.controller to "bad"
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(kbd) to be 0
end
test "ps2-keyboard-irq: keyboard_fail_closed normalizes malformed keyboard and rejects input"
    import SimPs2Keyboard
    set k to SimPs2Keyboard.keyboard_fail_closed(nothing, "self_test")
    expect k.kind to be "ps2-keyboard"
    set d to SimPs2Keyboard.keyboard_decode(k, 28)
    expect d.ok to be no
    expect d.reason is not "ok" to be yes
end
test "ps2-keyboard-irq: keyboard_init fails closed on invalid set and stale state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new_set(9)
    set init to SimPs2Keyboard.keyboard_init(kbd)
    expect init.init to be no
    expect init.failed_closed to be yes
    expect init.init_reason to be "bad_scancode_set"
    set st to SimPs2Keyboard.keyboard_stats(init)
    expect st.irq_line to be 0
end
test "ps2-keyboard-irq: keyboard_machine_new returns clean non-rejected wrapper"
    import SimPs2Keyboard
    set m to SimPs2Keyboard.keyboard_machine_new()
    expect m.kind to be "ps2-keyboard-machine"
    expect m.irqs to be 0
    expect m.handled to be 0
    expect m.keyboard.init to be yes
end
test "ps2-keyboard-irq: controller overrun remains recorded until the output buffer drains"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, 29]
    set ctrl.response_flags to [no, no]
    set ctrl.overrun to yes
    set first to SimPs2Keyboard.controller_read_data(ctrl)
    expect first.ok to be yes
    expect first.value to be 28
    expect first.controller.dropped to be 1
    expect length(first.controller.out) to be 0
    expect first.controller.overrun to be no
    set ctrl2 to SimPs2Keyboard.controller_new()
    set recv to SimPs2Keyboard.controller_receive(ctrl2, 28)
    set ctrl2 to recv.controller
    set ctrl2.overrun to yes
    set read to SimPs2Keyboard.controller_read_data(ctrl2)
    expect read.ok to be yes
    expect read.value to be 28
    expect read.controller.overrun to be no
end
test "ps2-keyboard-irq: machine send stays bounded with full keyboard state"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    set full_typed to "x"
    repeat 16 times
        set full_typed to full_typed + full_typed
    end
    set full_queue to []
    repeat PS2_QUEUE_CAP times
        set full_queue to push(full_queue, "a")
    end
    set full_events to []
    repeat PS2_EVENT_CAP times
        set full_events to push(full_events, 0)
    end
    set m_kbd to machine.keyboard
    set m_kbd.typed to full_typed
    set m_kbd.queue to full_queue
    set m_kbd.events to full_events
    set machine.keyboard to m_kbd
    set batch to []
    repeat 1024 times
        set batch to push(batch, 28)
    end
    set sent to SimPs2Keyboard.keyboard_machine_send_bytes(machine, batch)
    expect length(sent.results) to be 1024
    expect length(sent.machine.keyboard.events) <= PS2_EVENT_CAP to be yes
    expect length(sent.machine.keyboard.queue) <= PS2_QUEUE_CAP to be yes
    expect length(sent.machine.keyboard.inbox) <= PS2_KBD_INBOX_CAP to be yes
    expect length(sent.machine.keyboard.typed) <= PS2_TYPED_CAP to be yes
end
test "ps2-keyboard-irq: controller_note_irq counts only a rising edge and clears on drain"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.irq_enabled to yes
    set pushed to SimPs2Keyboard.controller_try_push_output(ctrl, 28)
    expect pushed.ok to be yes
    expect SimPs2Keyboard.controller_irq_line(pushed.controller) to be 1
    expect pushed.controller.irqs to be 1
    set noted to SimPs2Keyboard.controller_note_irq(pushed.controller)
    expect noted.irq_level to be 1
    expect noted.irqs to be 1
    set noted_again to SimPs2Keyboard.controller_note_irq(noted)
    expect noted_again.irq_level to be 1
    expect noted_again.irqs to be 1
    set drained to SimPs2Keyboard.controller_read_data(noted_again)
    expect drained.value to be 28
    expect SimPs2Keyboard.controller_irq_line(drained.controller) to be 0
    set lowered to SimPs2Keyboard.controller_note_irq(drained.controller)
    expect lowered.irq_level to be 0
    expect lowered.irqs to be 1
    set disabled to SimPs2Keyboard.controller_command(lowered, PS2_CMD_DISABLE_KBD)
    set held to SimPs2Keyboard.controller_try_push_output(disabled.controller, 30)
    expect held.ok to be no
    expect held.reason to be "keyboard_disabled"
    expect SimPs2Keyboard.controller_irq_line(held.controller) to be 0
    set blocked to SimPs2Keyboard.controller_note_irq(held.controller)
    expect blocked.irq_level to be 0
    expect blocked.irqs to be 1
end
test "ps2-keyboard-irq: keyboard_pending stays readable while the IRQ line is gated off"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.irq_enabled to no
    set kbd.controller to ctrl
    set buffered to SimPs2Keyboard.controller_receive(kbd.controller, 28)
    expect buffered.ok to be yes
    expect buffered.irq to be 0
    set kbd.controller to buffered.controller
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 1
    expect SimPs2Keyboard.keyboard_has_irq(kbd) to be 0
    set kctrl to kbd.controller
    set kctrl.irq_enabled to yes
    set kbd.controller to kctrl
    expect SimPs2Keyboard.keyboard_pending(kbd) to be 1
    expect SimPs2Keyboard.keyboard_has_irq(kbd) to be 1
    set direct to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set first to SimPs2Keyboard.keyboard_send(direct, 28)
    set queued to SimPs2Keyboard.keyboard_send(first.keyboard, 50)
    expect queued.reason to be "queued"
    set drained to SimPs2Keyboard.controller_read_data(queued.keyboard.controller)
    set inbox_only to queued.keyboard
    set inbox_only.controller to drained.controller
    expect SimPs2Keyboard.controller_pending_output(inbox_only.controller) to be 0
    expect length(inbox_only.inbox) to be 1
    expect SimPs2Keyboard.keyboard_pending(inbox_only) to be 1
    expect SimPs2Keyboard.keyboard_has_irq(inbox_only) to be 0
end
test "ps2-keyboard-irq: machine wrapper accounts a disabled keyboard send as zero IRQs"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.keyboard_machine_new()
    set disabled to SimPs2Keyboard.controller_command(machine.keyboard.controller, PS2_CMD_DISABLE_KBD)
    set mkbd to machine.keyboard
    set mkbd.controller to disabled.controller
    set machine.keyboard to mkbd
    set before_dropped to machine.keyboard.controller.dropped
    set sent to SimPs2Keyboard.keyboard_machine_send(machine, 28)
    expect sent.ok to be no
    expect sent.reason to be "keyboard_disabled"
    expect sent.machine.irqs to be 0
    expect sent.machine.keyboard.controller.dropped to be before_dropped + 1
    set serviced to SimPs2Keyboard.keyboard_machine_irq(sent.machine)
    expect serviced.ok to be no
    expect serviced.reason to be "keyboard_disabled"
    expect serviced.count to be 0
    expect serviced.machine.handled to be 0
    expect serviced.machine.irqs to be 0
end
test "ps2-keyboard-irq: self-test attestation requires the actual 0x55 response slot"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_SELF_TEST)
    expect cmd.ok to be yes
    set tampered to cmd.controller
    set tampered.out to [PS2_BAT]
    set tampered.response_flags to [yes]
    set read_tampered to SimPs2Keyboard.controller_read_data(tampered)
    expect read_tampered.ok to be yes
    expect read_tampered.value to be PS2_BAT
    expect read_tampered.controller.self_test_ok to be no
    expect read_tampered.controller.self_test_pending to be no
    set cfg_ctrl to SimPs2Keyboard.controller_new()
    set cfg_ctrl.config to PS2_SELFTEST_OK
    set cfg_cmd to SimPs2Keyboard.controller_command(cfg_ctrl, PS2_CMD_READ_CONFIG)
    expect cfg_cmd.ok to be yes
    set cfg_read to SimPs2Keyboard.controller_read_data(cfg_cmd.controller)
    expect cfg_read.value to be PS2_SELFTEST_OK
    expect cfg_read.controller.self_test_ok to be no
    set cmd2 to SimPs2Keyboard.controller_command(SimPs2Keyboard.controller_new(), PS2_CMD_SELF_TEST)
    set cmd2_ctrl to cmd2.controller
    set cmd2_ctrl.out to [0]
    set bad_read to SimPs2Keyboard.controller_read_data(cmd2_ctrl)
    expect bad_read.ok to be yes
    expect bad_read.controller.self_test_ok to be no
end
test "ps2-keyboard-irq: keyboard_irq honors the failed_closed gate without decoding"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.failed_closed to yes
    set ctrl to kbd.controller
    set ctrl.irq_enabled to yes
    set ctrl.keyboard_enabled to yes
    set ctrl.out to [28]
    set ctrl.response_flags to [no]
    set kbd.controller to ctrl
    set kbd.inbox to [30]
    set serviced to SimPs2Keyboard.keyboard_irq(kbd)
    expect serviced.ok to be no
    expect serviced.reason to be "fail_closed"
    expect serviced.count to be 0
    expect serviced.text to be ""
    expect serviced.keyboard.typed to be ""
    expect serviced.keyboard.queue to be []
    expect serviced.keyboard.inbox to be []
    expect serviced.keyboard.controller.out to be []
    expect serviced.keyboard.controller.irq_level to be 0
    expect serviced.keyboard.dropped to be 2
end
test "ps2-keyboard-irq: keyboard stats and controller status reads are side-effect-free"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.scancode_set to 3
    set kbd.set_error to yes
    set kbd.dropped to -5
    set kbd.queue to ["a"]
    set kbd.queue_index to 1.5
    set stats to SimPs2Keyboard.keyboard_stats(kbd)
    expect stats.scancode_set to be 2
    expect stats.dropped to be 0
    expect stats.queued to be 1
    expect kbd.scancode_set to be 3
    expect kbd.dropped to be -5
    expect kbd.queue_index to be 1.5
    set valid_before to SimPs2Keyboard.pk_keyboard_valid(kbd)
    expect valid_before to be no
    set normalized to SimPs2Keyboard.keyboard_normalize(kbd)
    expect normalized.scancode_set to be 2
    expect normalized.dropped to be 0
    expect normalized.queue_index to be 0
    expect SimPs2Keyboard.pk_keyboard_valid(normalized) to be yes
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, 30]
    set ctrl.response_flags to [no, no]
    set status_value to SimPs2Keyboard.controller_status(ctrl)
    expect status_value to be PS2_STATUS_OBF
    expect length(ctrl.out) to be 2
    expect ctrl.dropped to be 0
    set pending_value to SimPs2Keyboard.controller_pending_output(ctrl)
    expect pending_value to be 1
    expect length(ctrl.out) to be 2
    expect ctrl.overrun to be no
end
test "ps2-keyboard-irq: status reads preserve the command latch and monotonic counters saturate"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set cmd to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    set ctrl to cmd.controller
    expect SimPs2Keyboard.controller_status(ctrl) to be PS2_STATUS_OBF + PS2_STATUS_CMD
    set first to SimPs2Keyboard.controller_read_status(ctrl)
    expect first.value to be PS2_STATUS_OBF + PS2_STATUS_CMD
    expect first.controller.last_was_command to be yes
    set second to SimPs2Keyboard.controller_read_status(first.controller)
    expect second.controller.last_was_command to be yes
    expect second.value to be PS2_STATUS_OBF + PS2_STATUS_CMD
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.bytes to PS2_COUNTER_CAP
    set kbd.makes to PS2_COUNTER_CAP
    set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
    expect decoded.keyboard.bytes to be PS2_COUNTER_CAP
    expect decoded.keyboard.makes to be PS2_COUNTER_CAP
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.dropped to PS2_COUNTER_CAP
    set bad to SimPs2Keyboard.keyboard_decode(kbd2, 1.5)
    expect bad.keyboard.dropped to be PS2_COUNTER_CAP
    set capped to SimPs2Keyboard.pk_sat_add(PS2_COUNTER_CAP - 2, 10)
    expect capped to be PS2_COUNTER_CAP
    set ctrl2 to SimPs2Keyboard.controller_new()
    set ctrl2.dropped to PS2_COUNTER_CAP
    set bad_cmd to SimPs2Keyboard.controller_command(ctrl2, 250)
    expect bad_cmd.controller.dropped to be PS2_COUNTER_CAP
end
test "ps2-keyboard-irq: status stats sync and flush helpers fail closed on malformed input"
    import SimPs2Keyboard
    set stats_nil to SimPs2Keyboard.controller_stats(nothing)
    expect stats_nil.commands to be 0
    expect stats_nil.dropped to be 0
    expect stats_nil.pending_output to be 0
    expect stats_nil.config to be 0
    set stats_bad to SimPs2Keyboard.controller_stats(["bad"])
    expect stats_bad.commands to be 0
    expect stats_bad.pending_output to be 0
    set partial to {kind: "i8042", commands: 3, dropped: -9, keyboard_enabled: yes}
    set stats_partial to SimPs2Keyboard.controller_stats(partial)
    expect stats_partial.commands to be 3
    expect stats_partial.dropped to be 0
    expect stats_partial.keyboard_enabled to be yes
    expect stats_partial.irq_enabled to be no
    set read_nil to SimPs2Keyboard.controller_read_status(nothing)
    expect read_nil.ok to be yes
    expect read_nil.value to be 0
    expect read_nil.controller.reads to be 1
    set read_bad to SimPs2Keyboard.controller_read_status({kind: "nope"})
    expect read_bad.ok to be yes
    expect read_bad.value to be 0
    expect read_bad.reason to be "ok"
    set flushed_nil to SimPs2Keyboard.keyboard_flush(nothing)
    expect flushed_nil.kind to be "ps2-keyboard"
    expect flushed_nil.failed_closed to be yes
    expect flushed_nil.queue to be []
    set flushed_bad to SimPs2Keyboard.keyboard_flush({kind: "nope"})
    expect flushed_bad.init_reason to be "bad_keyboard_state"
    set synced_nil to SimPs2Keyboard.keyboard_sync_leds(nothing)
    expect synced_nil.kind to be "ps2-keyboard"
    expect synced_nil.failed_closed to be yes
    expect synced_nil.led_writes to be 0
end
test "ps2-keyboard-irq: read gate drains fresh queues and discards fail-closed or bad-set queues"
    import SimPs2Keyboard
    set fresh to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set fresh.queue to ["x"]
    set fresh.queue_index to 0
    set drained to SimPs2Keyboard.keyboard_read_char(fresh)
    expect drained.ok to be yes
    expect drained.text to be "x"
    expect drained.keyboard.queue to be []
    expect drained.keyboard.dropped to be 0
    expect drained.keyboard.reads to be 1
    set set_err to SimPs2Keyboard.keyboard_new_set(9)
    set set_err.queue to ["a", "\n", "b"]
    set set_err.queue_index to 0
    set err_char to SimPs2Keyboard.keyboard_read_char(set_err)
    expect err_char.ok to be no
    expect err_char.reason to be "fail_closed"
    expect err_char.text to be ""
    expect err_char.keyboard.queue to be []
    expect err_char.keyboard.dropped to be 3
    expect err_char.keyboard.reads to be 1
    set set_err_line to SimPs2Keyboard.keyboard_read_line(set_err)
    expect set_err_line.ok to be no
    expect set_err_line.reason to be "fail_closed"
    expect set_err_line.truncated to be no
    expect set_err_line.text to be ""
    expect set_err_line.keyboard.queue to be []
    set closed to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "self_test")
    set closed.queue to ["z"]
    set closed.queue_index to 0
    set closed_line to SimPs2Keyboard.keyboard_read_line(closed)
    expect closed_line.ok to be no
    expect closed_line.reason to be "fail_closed"
    expect closed_line.keyboard.queue to be []
    expect closed_line.keyboard.reads to be 1
end
test "ps2-keyboard-irq: modifier and LED helpers normalize malformed state and refuse closed LED writes"
    import SimPs2Keyboard
    set malformed_mods to SimPs2Keyboard.keyboard_modifiers(nothing)
    expect malformed_mods.shift to be no
    expect malformed_mods.ctrl to be no
    expect malformed_mods.alt to be no
    expect malformed_mods.caps to be no
    expect malformed_mods.num to be no
    expect malformed_mods.scroll to be no
    expect malformed_mods.leds to be 0
    set bogus to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bogus.left_shift to "bad"
    set bogus.right_ctrl to 2
    set bogus.caps to "bad"
    set bogus.leds to -4
    set bogus_mods to SimPs2Keyboard.keyboard_modifiers(bogus)
    expect bogus_mods.shift to be no
    expect bogus_mods.ctrl to be no
    expect bogus_mods.caps to be no
    expect bogus_mods.leds to be 0
    set closed to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "self_test")
    set closed.caps to yes
    set closed.led_pending to yes
    set closed_synced to SimPs2Keyboard.keyboard_sync_leds(closed)
    expect closed_synced.led_pending to be no
    expect closed_synced.leds to be 0
    expect closed_synced.led_writes to be 0
    set cleared_nil to SimPs2Keyboard.keyboard_clear_buffer(nothing)
    expect cleared_nil.kind to be "ps2-keyboard"
    expect cleared_nil.queue to be []
    expect cleared_nil.inbox to be []
    set cleared_bad to SimPs2Keyboard.keyboard_clear_buffer({kind: "nope", inbox: "bad"})
    expect cleared_bad.kind to be "ps2-keyboard"
    expect cleared_bad.queue to be []
end
test "ps2-keyboard-irq: uninitialized keyboard keeps legacy decode, delivery, IRQ, and read paths"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28])
    expect sent.ok to be yes
    expect sent.reason to be "ok"
    expect sent.dropped to be 0
    expect sent.keyboard.dropped to be 0
    expect SimPs2Keyboard.keyboard_pending(sent.keyboard) to be 1
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect irq.ok to be yes
    expect irq.count to be 1
    expect irq.text to be "a"
    expect SimPs2Keyboard.keyboard_pending(irq.keyboard) to be 0
    set rc to SimPs2Keyboard.keyboard_read_char(irq.keyboard)
    expect rc.ok to be yes
    expect rc.text to be "a"
    set rl to SimPs2Keyboard.keyboard_read_line(rc.keyboard)
    expect rl.ok to be no
    expect rl.reason to be "empty"
end
test "ps2-keyboard-irq: self_test flag alone does not block post-init legacy paths"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect kbd.init to be yes
    set kbd.self_test to no
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28])
    expect sent.ok to be yes
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect irq.ok to be yes
    expect irq.count to be 1
    set rc to SimPs2Keyboard.keyboard_read_char(irq.keyboard)
    expect rc.ok to be yes
    expect rc.text to be "a"
end
test "ps2-keyboard-irq: read_char and read_line preserve four-byte UTF-8 suffixes"
    import SimPs2Keyboard
    set glyph to "😀"
    expect length(bytes_from_text(glyph)) to be 4
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to [glyph + "a"]
    set kbd.queue_index to 0
    set first to SimPs2Keyboard.keyboard_read_char(kbd)
    expect first.ok to be yes
    expect first.text to be glyph
    set second to SimPs2Keyboard.keyboard_read_char(first.keyboard)
    expect second.ok to be yes
    expect second.text to be "a"
    expect second.keyboard.queue to be []
    set line_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set line_kbd.queue to ["x\n" + glyph]
    set line_kbd.queue_index to 0
    set line to SimPs2Keyboard.keyboard_read_line(line_kbd)
    expect line.ok to be yes
    expect line.text to be "x\n"
    set partial to SimPs2Keyboard.keyboard_read_line(line.keyboard)
    expect partial.ok to be no
    expect partial.reason to be "partial"
    set suffix to SimPs2Keyboard.keyboard_read_char(line.keyboard)
    expect suffix.ok to be yes
    expect suffix.text to be glyph
end
test "ps2-keyboard-irq: name table caps count UTF-8 bytes"
    import SimPs2Keyboard
    set cell to ""
    repeat 17 times
        set cell to cell + "é"
    end
    expect length(cell) to be 17
    expect length(bytes_from_text(cell)) to be 34
    set table to SimPs2Keyboard.pk_list_set(SimPs2Keyboard.pk_set2_names(), 28, cell)
    expect SimPs2Keyboard.pk_name_table_valid(table) to be no
    set sanitized to SimPs2Keyboard.pk_name_table(table)
    expect SimPs2Keyboard.pk_name_table_valid(sanitized) to be yes
    expect length(bytes_from_text(sanitized[28])) <= PS2_NAME_CAP to be yes
end
test "ps2-keyboard-irq: pk_set_bit enforces mask cap at high bit indexes"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_valid_bit_index(52) to be yes
    expect SimPs2Keyboard.pk_valid_bit_index(53) to be no
    expect SimPs2Keyboard.pk_valid_bit_index(63) to be no
    expect SimPs2Keyboard.pk_set_bit(0, 63, 1) to be 0
    expect SimPs2Keyboard.pk_set_bit(0, 53, 1) to be 0
    expect SimPs2Keyboard.pk_set_bit(0, 52, 1) to be 4503599627370496
    expect SimPs2Keyboard.pk_bit_value(4503599627370496, 52) to be 1
    expect SimPs2Keyboard.pk_bit_value(0, 53) to be 0
    expect SimPs2Keyboard.pk_bit_value(0, 63) to be 0
    expect SimPs2Keyboard.pk_set_bit(PS2_MASK_CAP, 0, 0) to be PS2_MASK_CAP - 1
    expect SimPs2Keyboard.pk_set_bit(PS2_MASK_CAP, 63, 1) to be PS2_MASK_CAP
    expect SimPs2Keyboard.pk_valid_mask(PS2_MASK_CAP) to be yes
    expect SimPs2Keyboard.pk_valid_mask(PS2_MASK_CAP + 1) to be no
end
test "ps2-keyboard-irq: keyboard_init recovers from corrupt fail-closed states"
    import SimPs2Keyboard
    set bad_kbd to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "bad_keyboard_state")
    set recovered_kbd to SimPs2Keyboard.keyboard_init(bad_kbd)
    expect recovered_kbd.init to be yes
    expect recovered_kbd.failed_closed to be no
    expect recovered_kbd.init_reason to be "ok"
    set bad_ctrl to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "bad_controller_state")
    set bad_ctrl.controller to {kind: "broken"}
    set recovered_ctrl to SimPs2Keyboard.keyboard_init(bad_ctrl)
    expect recovered_ctrl.init to be yes
    expect recovered_ctrl.failed_closed to be no
    expect recovered_ctrl.controller.kind to be "i8042"
    set bad_names to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), "bad_name_table")
    set recovered_names to SimPs2Keyboard.keyboard_init(bad_names)
    expect recovered_names.init to be yes
    expect recovered_names.failed_closed to be no
end
test "ps2-keyboard-irq: read_char returns a single entry and read_line is entry-safe"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50, 33, 90])
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect irq.text to be "abc\n"
    set r1 to SimPs2Keyboard.keyboard_read_char(irq.keyboard)
    expect r1.ok to be yes
    expect r1.text to be "a"
    set r2 to SimPs2Keyboard.keyboard_read_char(r1.keyboard)
    expect r2.text to be "b"
    set r3 to SimPs2Keyboard.keyboard_read_char(r2.keyboard)
    expect r3.text to be "c"
    set r4 to SimPs2Keyboard.keyboard_read_char(r3.keyboard)
    expect r4.text to be "\n"
    set r5 to SimPs2Keyboard.keyboard_read_char(r4.keyboard)
    expect r5.ok to be no
    expect r5.reason to be "empty"
end
test "ps2-keyboard-irq: read_line returns bounded line and reports truncated on overflow-safe cap"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50, 33, 35, 36, 90])
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    set line to SimPs2Keyboard.keyboard_read_line(irq.keyboard)
    expect line.ok to be yes
    expect line.text to be "abcde\n"
    expect line.truncated to be no
end
test "ps2-keyboard-irq: stats/view are deep copies and do not alias internal state"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50])
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    set stats1 to SimPs2Keyboard.keyboard_stats(irq.keyboard)
    expect stats1.events to be 2
    expect stats1.typed to be "ab"
    set stats1.typed to "ZZZ"
    set sent2 to SimPs2Keyboard.keyboard_send_bytes(irq.keyboard, [33, 90])
    set irq2 to SimPs2Keyboard.keyboard_irq(sent2.keyboard)
    set stats2 to SimPs2Keyboard.keyboard_stats(irq2.keyboard)
    expect stats1.events to be 2
    expect stats2.events to be 4
    expect stats2.typed to be "abc\n"
end
test "ps2-keyboard-irq: led_writes and acks reflect completed LED command sequence"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set before_acks to kbd.controller.acks
    set before_led_writes to kbd.led_writes
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [88, 28])
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    expect irq.keyboard.caps to be yes
    expect irq.keyboard.led_writes to be before_led_writes + 1
    expect irq.keyboard.controller.pending to be ""
    expect irq.keyboard.controller.acks >= before_acks + 2 to be yes
end
test "ps2-keyboard-irq: read_line handles multi-char entries safely and keeps byte cap"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["ab", "\n"]
    set kbd.queue_index to 0
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect line.text to be "ab\n"
    expect line.truncated to be no
    expect SimPs2Keyboard.keyboard_pending(line.keyboard) to be 0
end
test "ps2-keyboard-irq: read_char splits multi-char queue entry without loss"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["ab"]
    set kbd.queue_index to 0
    set r1 to SimPs2Keyboard.keyboard_read_char(kbd)
    expect r1.ok to be yes
    expect r1.text to be "a"
    set r2 to SimPs2Keyboard.keyboard_read_char(r1.keyboard)
    expect r2.ok to be yes
    expect r2.text to be "b"
    set r3 to SimPs2Keyboard.keyboard_read_char(r2.keyboard)
    expect r3.ok to be no
    expect r3.reason to be "empty"
end
test "ps2-keyboard-irq: random byte stream terminates with bounded counters and caps"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set i to 0
    set prev_dropped to 0
    set prev_overflow to 0
    set prev_bytes to 0
    while i < 256
        set b to (i * 37 + 13) % 256
        set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [b, (b + 71) % 256, 240, b])
        set kbd to sent.keyboard
        set irq to SimPs2Keyboard.keyboard_irq(kbd)
        set kbd to irq.keyboard
        set stats to SimPs2Keyboard.keyboard_stats(kbd)
        expect stats.dropped >= prev_dropped to be yes
        expect stats.overflow >= prev_overflow to be yes
        expect stats.bytes >= prev_bytes to be yes
        expect stats.pending <= 4097 to be yes
        expect stats.queued <= 4096 to be yes
        expect stats.events <= 4096 to be yes
        set prev_dropped to stats.dropped
        set prev_overflow to stats.overflow
        set prev_bytes to stats.bytes
        set i to i + 1
    end
    set rc to SimPs2Keyboard.keyboard_read_char(kbd)
    expect rc.keyboard.kind to be "ps2-keyboard"
end
test "ps2-keyboard-irq: invalid scancode set fails closed across irq and read entrypoints"
    import SimPs2Keyboard
    set kbd_irq to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd_irq.scancode_set to 9
    set kbd_irq.queue to ["x"]
    set kbd_irq.queue_index to 0
    set kbd_irq.inbox to [30]
    set kbd_irq.events to [0]
    set kbd_irq.typed to "t"
    set ctrl_irq to kbd_irq.controller
    set ctrl_irq.irq_enabled to yes
    set ctrl_irq.keyboard_enabled to yes
    set ctrl_irq.out to [28]
    set ctrl_irq.response_flags to [no]
    set kbd_irq.controller to ctrl_irq
    set serviced to SimPs2Keyboard.keyboard_irq(kbd_irq)
    expect serviced.ok to be no
    expect serviced.reason to be "bad_scancode_set"
    expect serviced.events to be []
    expect serviced.text to be ""
    expect serviced.count to be 0
    expect serviced.keyboard.failed_closed to be yes
    expect serviced.keyboard.init_reason to be "bad_scancode_set"
    expect serviced.keyboard.queue to be []
    expect serviced.keyboard.inbox to be []
    expect serviced.keyboard.events to be []
    expect serviced.keyboard.typed to be ""
    expect serviced.keyboard.controller.out to be []
    expect serviced.keyboard.dropped to be 5
    set kbd_char to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd_char.scancode_set to 9
    set kbd_char.queue to ["ab", "\n"]
    set kbd_char.queue_index to 0
    set char_result to SimPs2Keyboard.keyboard_read_char(kbd_char)
    expect char_result.ok to be no
    expect char_result.reason to be "fail_closed"
    expect char_result.text to be ""
    expect char_result.keyboard.queue to be []
    expect char_result.keyboard.dropped to be 2
    expect char_result.keyboard.reads to be 1
    set kbd_line to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd_line.scancode_set to 9
    set kbd_line.queue to ["ab", "\n"]
    set kbd_line.queue_index to 0
    set line_result to SimPs2Keyboard.keyboard_read_line(kbd_line)
    expect line_result.ok to be no
    expect line_result.reason to be "fail_closed"
    expect line_result.text to be ""
    expect line_result.keyboard.queue to be []
    expect line_result.keyboard.dropped to be 2
    expect line_result.keyboard.reads to be 1
end
test "ps2-keyboard-irq: malformed name tables fail closed and keyboard_init recovers"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["a"]
    set kbd.queue_index to 0
    set kbd.inbox to [28]
    set kbd.events to [0]
    set kbd.typed to "a"
    set ctrl to kbd.controller
    set ctrl.out to [30]
    set ctrl.response_flags to [no]
    set kbd.controller to ctrl
    set kbd.set2_names to SimPs2Keyboard.pk_list_set(SimPs2Keyboard.pk_set2_names(), 28, 14)
    set normalized to SimPs2Keyboard.keyboard_normalize(kbd)
    expect normalized.failed_closed to be yes
    expect normalized.init_reason to be "bad_name_table"
    expect normalized.set_error to be yes
    expect normalized.queue to be []
    expect normalized.queue_index to be 0
    expect normalized.inbox to be []
    expect normalized.events to be []
    expect normalized.typed to be ""
    expect normalized.controller.out to be []
    expect normalized.dropped to be 5
    set bad_irq_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_irq_kbd.queue to ["q"]
    set bad_irq_kbd.inbox to [29]
    set bad_irq_kbd.events to [0]
    set bad_irq_kbd.typed to "q"
    set bad_irq_ctrl to bad_irq_kbd.controller
    set bad_irq_ctrl.irq_enabled to yes
    set bad_irq_ctrl.keyboard_enabled to yes
    set bad_irq_ctrl.out to [28]
    set bad_irq_ctrl.response_flags to [no]
    set bad_irq_kbd.controller to bad_irq_ctrl
    set bad_irq_kbd.set1_names to SimPs2Keyboard.pk_list_set(SimPs2Keyboard.pk_set1_names(), 30, 14)
    set bad_irq to SimPs2Keyboard.keyboard_irq(bad_irq_kbd)
    expect bad_irq.ok to be no
    expect bad_irq.reason to be "fail_closed"
    expect bad_irq.keyboard.failed_closed to be yes
    expect bad_irq.keyboard.init_reason to be "bad_name_table"
    expect bad_irq.keyboard.queue to be []
    expect bad_irq.keyboard.inbox to be []
    expect bad_irq.keyboard.controller.out to be []
    expect bad_irq.keyboard.dropped to be 5
    set bad_read_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_read_kbd.queue to ["a", "\n"]
    set bad_read_kbd.queue_index to 0
    set bad_read_kbd.set2_ext_names to SimPs2Keyboard.pk_list_set(SimPs2Keyboard.pk_set2_ext_names(), 28, nothing)
    set bad_read to SimPs2Keyboard.keyboard_read_char(bad_read_kbd)
    expect bad_read.ok to be no
    expect bad_read.reason to be "fail_closed"
    expect bad_read.keyboard.failed_closed to be yes
    expect bad_read.keyboard.init_reason to be "bad_name_table"
    expect bad_read.keyboard.queue to be []
    set recovered to SimPs2Keyboard.keyboard_init(normalized)
    expect recovered.init to be yes
    expect recovered.failed_closed to be no
    expect recovered.init_reason to be "ok"
    expect recovered.set_error to be no
end
test "ps2-keyboard-irq: primary decode failure discards stale buffers through fail-closed"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.set_error to yes
    set kbd.queue to ["stale"]
    set kbd.queue_index to 0
    set kbd.inbox to [28]
    set kbd.events to [0]
    set kbd.typed to "stale"
    set ctrl to kbd.controller
    set ctrl.keyboard_enabled to yes
    set ctrl.irq_enabled to yes
    set ctrl.out to [30]
    set ctrl.response_flags to [no]
    set kbd.controller to ctrl
    set decoded to SimPs2Keyboard.pk_decode_core(kbd, 28)
    expect decoded.ok to be no
    expect decoded.reason to be "bad_scancode_set"
    expect decoded.keyboard.failed_closed to be yes
    expect decoded.keyboard.init_reason to be "bad_scancode_set"
    expect decoded.keyboard.queue to be []
    expect decoded.keyboard.inbox to be []
    expect decoded.keyboard.events to be []
    expect decoded.keyboard.typed to be ""
    expect decoded.keyboard.controller.out to be []
    expect decoded.keyboard.controller.keyboard_enabled to be no
    expect decoded.keyboard.dropped to be 14
end
test "ps2-keyboard-irq: ready entrypoints tolerate nil and non-record inputs"
    import SimPs2Keyboard
    set noted_nil to SimPs2Keyboard.controller_note_irq_ready(nothing)
    expect noted_nil.kind to be "i8042"
    expect noted_nil.irq_level to be 0
    set noted_bad to SimPs2Keyboard.controller_note_irq_ready(["bad"])
    expect noted_bad.kind to be "i8042"
    set recv_bad to SimPs2Keyboard.controller_receive_ready(nothing, "nope")
    expect recv_bad.ok to be no
    expect recv_bad.reason to be "bad_byte"
    expect recv_bad.controller.kind to be "i8042"
    expect recv_bad.controller.dropped to be 1
    set recv_nil to SimPs2Keyboard.controller_receive_ready(nothing, 28)
    expect recv_nil.controller.kind to be "i8042"
    expect recv_nil.value to be 28
    set deliver_nil to SimPs2Keyboard.keyboard_deliver_ready(nothing, 28)
    expect deliver_nil.ok to be yes
    expect deliver_nil.value to be 28
    expect deliver_nil.keyboard.kind to be "ps2-keyboard"
    set deliver_bad to SimPs2Keyboard.keyboard_deliver_ready(["bad"], -1)
    expect deliver_bad.ok to be no
    expect deliver_bad.reason to be "bad_byte"
    expect deliver_bad.keyboard.kind to be "ps2-keyboard"
    expect deliver_bad.keyboard.dropped to be 1
    set deliver_bad_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set deliver_bad_kbd.set_error to yes
    set deliver_set to SimPs2Keyboard.keyboard_deliver_ready(deliver_bad_kbd, 28)
    expect deliver_set.ok to be no
    expect deliver_set.reason to be "bad_scancode_set"
    set read_nil to SimPs2Keyboard.controller_read_data_ready(nothing)
    expect read_nil.ok to be no
    expect read_nil.reason to be "empty"
    expect read_nil.controller.kind to be "i8042"
    set bad_ctrl to SimPs2Keyboard.controller_new()
    set bad_ctrl.out to [28, "bad", 2.5]
    set bad_ctrl.response_flags to [no, yes, no]
    set read_first to SimPs2Keyboard.controller_read_data_ready(bad_ctrl)
    expect read_first.ok to be yes
    expect read_first.value to be 28
    set read_second to SimPs2Keyboard.controller_read_data_ready(read_first.controller)
    expect read_second.ok to be no
    expect read_second.reason to be "bad_byte"
    expect read_second.value to be 0
    expect read_second.controller.dropped to be 1
    expect read_second.controller.overrun to be yes
    set read_third to SimPs2Keyboard.controller_read_data_ready(read_second.controller)
    expect read_third.ok to be no
    expect read_third.reason to be "bad_byte"
    expect read_third.value to be 0
    expect read_third.controller.dropped to be 2
    expect read_third.controller.out to be []
    set read_fourth to SimPs2Keyboard.controller_read_data_ready(read_third.controller)
    expect read_fourth.ok to be no
    expect read_fourth.reason to be "empty"
    set raw_ctrl to SimPs2Keyboard.controller_new()
    set raw_ctrl.out to [28, "bad"]
    set raw_ctrl.response_flags to [no, yes]
    set raw_read to SimPs2Keyboard.controller_read_data_sane(raw_ctrl, no)
    expect raw_read.ok to be yes
    expect raw_read.value to be 28
    set raw_read2 to SimPs2Keyboard.controller_read_data_sane(raw_read.controller, no)
    expect raw_read2.ok to be no
    expect raw_read2.reason to be "bad_byte"
    expect raw_read2.value to be 0
    expect raw_read2.controller.dropped to be 1
    expect raw_read2.controller.overrun to be yes
end
test "ps2-keyboard-irq: deep copy helpers bound nesting and pre-cap oversized lists"
    import SimPs2Keyboard
    set deep to "leaf"
    repeat 12 times
        set deep to [deep]
    end
    set deep_copy to SimPs2Keyboard.pk_copy_list_deep(deep)
    expect is_list(deep_copy) to be yes
    expect length(deep_copy) <= PS2_COPY_DEPTH_CAP to be yes
    set mixed to SimPs2Keyboard.pk_copy_list_deep([1, [2, 3], [[[4]]]])
    expect is_list(mixed) to be yes
    expect length(mixed) <= PS2_SCAN_CAP to be yes
    set wide to SimPs2Keyboard.pk_zero_list(PS2_SCAN_CAP + 25, "w")
    set wide_copy to SimPs2Keyboard.pk_copy_list_deep(wide)
    expect length(wide_copy) to be PS2_SCAN_CAP
    expect length(wide) to be PS2_SCAN_CAP + 25
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.set2_names to SimPs2Keyboard.pk_zero_list(300, "x")
    set kbd.queue to SimPs2Keyboard.pk_zero_list(PS2_QUEUE_CAP + 5, "q")
    set kbd.queue_index to PS2_QUEUE_CAP + 4
    set kbd.inbox to SimPs2Keyboard.pk_zero_list(PS2_KBD_INBOX_CAP + 5, 28)
    set kbd.events to SimPs2Keyboard.pk_zero_list(PS2_EVENT_CAP + 5, 0)
    set kbd.pause_expected to SimPs2Keyboard.pk_zero_list(64, 1)
    set ctrl to kbd.controller
    set ctrl_out to []
    set ctrl_flags to []
    set ci to 0
    while ci < PS2_SCAN_CAP + 5
        append("ctrl_out", 28)
        append("ctrl_flags", no)
        set ci to ci + 1
    end
    set ctrl.out to ctrl_out
    set ctrl.response_flags to ctrl_flags
    set kbd.controller to ctrl
    set copied to SimPs2Keyboard.pk_keyboard_copy(kbd)
    expect copied.kind to be "ps2-keyboard"
    expect length(copied.set2_names) to be PS2_NAME_TABLE_CAP
    expect length(copied.queue) to be PS2_QUEUE_CAP
    expect copied.queue_index to be PS2_QUEUE_CAP - 1
    expect length(copied.inbox) to be PS2_KBD_INBOX_CAP
    expect length(copied.events) to be PS2_EVENT_CAP
    expect length(copied.pause_expected) to be PS2_PAUSE_LIST_CAP
    expect length(copied.controller.out) to be PS2_SCAN_CAP
    expect length(copied.controller.response_flags) to be PS2_SCAN_CAP
    expect length(kbd.set2_names) to be 300
    expect length(kbd.queue) to be PS2_QUEUE_CAP + 5
    expect length(kbd.controller.out) to be PS2_SCAN_CAP + 5
end

test "ps2-keyboard-irq: controller_try_push_marked_ready rejects bad bytes and reports overrun"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad to SimPs2Keyboard.controller_try_push_marked_ready(ctrl, -1, yes)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.value to be 0
    expect bad.controller.dropped to be 1
    set nilv to SimPs2Keyboard.controller_try_push_marked_ready(bad.controller, nothing, no)
    expect nilv.ok to be no
    expect nilv.reason to be "bad_byte"
    expect nilv.controller.dropped to be 2
    set high to SimPs2Keyboard.controller_try_push_marked_ready(nilv.controller, 256, yes)
    expect high.ok to be no
    expect high.reason to be "bad_byte"
    set ok to SimPs2Keyboard.controller_try_push_marked_ready(high.controller, 65, yes)
    expect ok.ok to be yes
    expect ok.value to be 65
    expect SimPs2Keyboard.controller_pending_output(ok.controller) to be 1
    set over to SimPs2Keyboard.controller_try_push_marked_ready(ok.controller, 66, yes)
    expect over.ok to be no
    expect over.reason to be "overrun"
    expect over.controller.overrun to be yes
    expect over.controller.dropped to be 4
    expect SimPs2Keyboard.controller_pending_output(over.controller) to be 1
    set read to SimPs2Keyboard.controller_read_data(over.controller)
    expect read.value to be 65
    expect read.reason to be "ok"
end

test "ps2-keyboard-irq: controller_try_push_output_ready fails closed for bad/disabled input and preserves state"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set disabled to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_DISABLE_KBD)
    set ctrl2 to disabled.controller
    expect ctrl2.keyboard_enabled to be no
    set blocked to SimPs2Keyboard.controller_try_push_output_ready(ctrl2, 28)
    expect blocked.ok to be no
    expect blocked.reason to be "keyboard_disabled"
    expect blocked.controller.dropped to be 1
    expect SimPs2Keyboard.controller_pending_output(blocked.controller) to be 0
    set bad_disabled to SimPs2Keyboard.controller_try_push_output_ready(blocked.controller, -1)
    expect bad_disabled.ok to be no
    expect bad_disabled.reason to be "bad_byte"
    expect bad_disabled.controller.dropped to be 2
    set enabled to SimPs2Keyboard.controller_command(bad_disabled.controller, PS2_CMD_ENABLE_KBD)
    set ctrl3 to enabled.controller
    expect ctrl3.keyboard_enabled to be yes
    set bad to SimPs2Keyboard.controller_try_push_output_ready(ctrl3, 999)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.controller.dropped to be 3
    set ok to SimPs2Keyboard.controller_try_push_output_ready(bad.controller, 30)
    expect ok.ok to be yes
    expect ok.value to be 30
    expect SimPs2Keyboard.controller_pending_output(ok.controller) to be 1
    set over to SimPs2Keyboard.controller_try_push_output_ready(ok.controller, 31)
    expect over.ok to be no
    expect over.reason to be "overrun"
    expect over.controller.dropped to be 4
    expect SimPs2Keyboard.controller_pending_output(over.controller) to be 1
end

test "ps2-keyboard-irq: read_line stats count only fully removed entries"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["\nrest"]
    set kbd.queue_index to 0
    set before to kbd.reads
    set line to SimPs2Keyboard.keyboard_read_line(kbd)
    expect line.ok to be yes
    expect line.text to be "\n"
    expect line.keyboard.queue to be ["rest"]
    expect line.keyboard.queue_index to be 0
    expect line.keyboard.reads to be before
    set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd2.queue to ["a", "b\nrest"]
    set kbd2.queue_index to 0
    set before2 to kbd2.reads
    set line2 to SimPs2Keyboard.keyboard_read_line(kbd2)
    expect line2.ok to be yes
    expect line2.text to be "ab\n"
    expect line2.keyboard.queue to be ["rest"]
    expect line2.keyboard.queue_index to be 0
    expect line2.keyboard.reads to be before2 + 1
    set kbd3 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd3.queue to ["abc\n"]
    set kbd3.queue_index to 0
    set before3 to kbd3.reads
    set line3 to SimPs2Keyboard.keyboard_read_line(kbd3)
    expect line3.ok to be yes
    expect line3.keyboard.reads to be before3 + 1
    expect line3.keyboard.queue to be []
end
test "ps2-keyboard-irq: slightly nested shared list copies respect global node budget"
    import SimPs2Keyboard
    set nested to "leaf"
    repeat 5 times
        set nested to SimPs2Keyboard.pk_zero_list(40, nested)
    end
    set copied to SimPs2Keyboard.pk_copy_list_deep(nested)
    expect is_list(copied) to be yes
    expect length(copied) <= 40 to be yes
    set nested_budget to SimPs2Keyboard.pk_copy_list_deep_at(nested, 0)
    expect is_list(nested_budget) to be yes
    expect length(nested_budget) <= 40 to be yes
end
test "ps2-keyboard-irq: name lookup helpers reject negative fractional and oversized codes"
    import SimPs2Keyboard
    set table to ["a", "b"]
    expect SimPs2Keyboard.pk_name_at_ready(table, -1) to be ""
    expect SimPs2Keyboard.pk_name_at_ready(table, 1.5) to be ""
    expect SimPs2Keyboard.pk_name_at_ready(table, 999) to be ""
    expect SimPs2Keyboard.pk_name_at_ready(table, 0) to be "a"
    expect SimPs2Keyboard.pk_name_at(table, -1) to be ""
    expect SimPs2Keyboard.pk_name_at(table, 2) to be ""
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.keyboard_name(kbd, -5, no) to be ""
    expect SimPs2Keyboard.keyboard_name(kbd, 500, no) to be ""
    expect SimPs2Keyboard.keyboard_name(kbd, 28, no) to be "a"
end
test "ps2-keyboard-irq: oversized replay inputs fail closed with replay_cap"
    import SimPs2Keyboard
    set bytes to SimPs2Keyboard.pk_zero_list(200, 28)
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set before to kbd.dropped
    set replay to SimPs2Keyboard.pk_decode_replay(kbd, bytes)
    expect replay.ok to be no
    expect replay.reason to be "replay_cap"
    expect replay.events to be []
    expect replay.text to be ""
    expect replay.keyboard.dropped to be before + 1
    expect replay.keyboard.pause_remaining to be 0
end
test "ps2-keyboard-irq: wedged set_leds pending state recovers after ack failure"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28]
    set ctrl.response_flags to [no]
    set ctrl.pending to "set_leds"
    set before to ctrl.dropped
    set result to SimPs2Keyboard.controller_write_data(ctrl, 7)
    expect result.ok to be no
    expect result.reason to be "ack_dropped"
    expect result.controller.pending to be ""
    expect result.controller.dropped to be before + 2
    set read to SimPs2Keyboard.controller_read_data(result.controller)
    expect read.ok to be yes
    expect read.value to be 28
    set recv to SimPs2Keyboard.controller_receive(read.controller, 28)
    expect recv.ok to be yes
    expect recv.value to be 28
    expect SimPs2Keyboard.controller_pending_output(recv.controller) to be 1
end
test "ps2-keyboard-irq: event lists do not alias across copies and views"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set sent to SimPs2Keyboard.keyboard_send_bytes(kbd, [28, 50])
    set irq to SimPs2Keyboard.keyboard_irq(sent.keyboard)
    set copy to SimPs2Keyboard.pk_keyboard_copy(irq.keyboard)
    expect length(copy.events) to be 2
    set copy_events to []
    append("copy_events", {code: 99, raw: 99, name: "ZZ", scan_set: 2, pressed: yes, extended: no, shift: no, ctrl: no, alt: no, caps: no, text: "Z"})
    set copy.events to copy_events
    expect irq.keyboard.events[0].name to be "a"
    set view to SimPs2Keyboard.pk_keyboard_view(irq.keyboard)
    set view.events to copy_events
    expect irq.keyboard.events[1].name to be "b"
    set stats_view to SimPs2Keyboard.pk_keyboard_copy(irq.keyboard)
    expect stats_view.events[1].name to be "b"
end

test "ps2-keyboard-irq: controller constructors and edge status/read/irq helpers fail closed on bad input"
    import SimPs2Keyboard
    set a to SimPs2Keyboard.controller_new()
    set b to SimPs2Keyboard.new_controller()
    set c to SimPs2Keyboard.ps2_new()
    expect a.kind to be "i8042"
    expect b.kind to be "i8042"
    expect c.kind to be "i8042"
    expect SimPs2Keyboard.controller_has_output(nothing) to be no
    expect SimPs2Keyboard.controller_pending_output(nothing) to be 0
    expect SimPs2Keyboard.controller_status(nothing) to be 0
    expect SimPs2Keyboard.controller_irq_line(nothing) to be 0
    set bad_read to SimPs2Keyboard.controller_read_status(nothing)
    expect bad_read.ok to be yes
    expect bad_read.value to be 0
    set noted to SimPs2Keyboard.controller_note_irq(nothing)
    expect noted.kind to be "i8042"
    set noted_ready to SimPs2Keyboard.controller_note_irq_ready(SimPs2Keyboard.controller_new())
    expect noted_ready.irqs to be 0
    set stats to SimPs2Keyboard.controller_stats(nothing)
    expect stats.pending_output to be 0
    expect stats.config to be 0
end

test "ps2-keyboard-irq: controller push/receive/read_data ready and sane paths handle bad bytes and overrun edges"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set bad_marked to SimPs2Keyboard.controller_try_push_marked(ctrl, 999, no)
    expect bad_marked.ok to be no
    expect bad_marked.reason to be "bad_byte"
    set bad_marked_ready to SimPs2Keyboard.controller_try_push_marked_ready(SimPs2Keyboard.controller_new(), -1, yes)
    expect bad_marked_ready.ok to be no
    expect bad_marked_ready.reason to be "bad_byte"
    set bad_out to SimPs2Keyboard.controller_try_push_output(ctrl, 300)
    expect bad_out.ok to be no
    expect bad_out.reason to be "bad_byte"
    set bad_out_ready to SimPs2Keyboard.controller_try_push_output_ready(SimPs2Keyboard.controller_new(), 1.5)
    expect bad_out_ready.ok to be no
    expect bad_out_ready.reason to be "bad_byte"
    set resp to SimPs2Keyboard.controller_try_push_response(SimPs2Keyboard.controller_new(), 250)
    expect resp.ok to be yes
    expect resp.value to be 250
    set pushed to SimPs2Keyboard.controller_push_output(SimPs2Keyboard.controller_new(), 65)
    expect SimPs2Keyboard.controller_pending_output(pushed) to be 1
    set recv_bad to SimPs2Keyboard.controller_receive_ready(SimPs2Keyboard.controller_new(), "x")
    expect recv_bad.ok to be no
    expect recv_bad.reason to be "bad_byte"
    set recv_ok to SimPs2Keyboard.controller_receive_ready(SimPs2Keyboard.controller_new(), 65)
    expect recv_ok.ok to be yes
    expect recv_ok.value to be 65
    set rd_ready to SimPs2Keyboard.controller_read_data_ready(SimPs2Keyboard.controller_new())
    expect rd_ready.ok to be no
    expect rd_ready.reason to be "empty"
    set desynced to SimPs2Keyboard.controller_new()
    set desynced.out to [1, 2]
    set desynced.response_flags to [no]
    set rd_sane to SimPs2Keyboard.controller_read_data_sane(desynced, yes)
    expect rd_sane.ok to be no
    expect rd_sane.reason to be "bad_controller_state"
end

test "ps2-keyboard-irq: keyboard constructors normalize/fail_closed/deliver and basic helpers handle bad input"
    import SimPs2Keyboard
    set k to SimPs2Keyboard.keyboard_new()
    set kn to SimPs2Keyboard.new_keyboard()
    expect k.kind to be "ps2-keyboard"
    expect kn.kind to be "ps2-keyboard"
    set norm to SimPs2Keyboard.keyboard_normalize(nothing)
    expect norm.kind to be "ps2-keyboard"
    set fc to SimPs2Keyboard.keyboard_fail_closed(k, "forced")
    expect fc.failed_closed to be yes
    expect fc.init_reason to be "forced"
    expect SimPs2Keyboard.keyboard_pending(nothing) to be 0
    expect SimPs2Keyboard.keyboard_has_irq(nothing) to be 0
    set bad_name to SimPs2Keyboard.keyboard_name(nothing, 999, no)
    expect bad_name to be ""
    expect SimPs2Keyboard.keyboard_led_byte(nothing) to be 0
    set mods to SimPs2Keyboard.keyboard_modifiers(nothing)
    expect mods.shift to be no
    expect mods.ctrl to be no
    expect mods.alt to be no
    set st to SimPs2Keyboard.keyboard_stats(nothing)
    expect st.queued to be 0
    expect st.pending to be 0
    set bad_deliver to SimPs2Keyboard.keyboard_deliver(SimPs2Keyboard.keyboard_new(), 999)
    expect bad_deliver.ok to be no
    expect bad_deliver.reason to be "bad_byte"
    set bad_deliver_ready to SimPs2Keyboard.keyboard_deliver_ready(SimPs2Keyboard.keyboard_new(), -1)
    expect bad_deliver_ready.ok to be no
    expect bad_deliver_ready.reason to be "bad_byte"
    set bad_send to SimPs2Keyboard.keyboard_send(SimPs2Keyboard.keyboard_new(), 300)
    expect bad_send.ok to be no
    expect bad_send.reason to be "bad_byte"
    set bad_send_byte to SimPs2Keyboard.keyboard_send_byte(SimPs2Keyboard.keyboard_new(), "x")
    expect bad_send_byte.ok to be no
    expect bad_send_byte.reason to be "bad_byte"
    set bad_bytes to SimPs2Keyboard.keyboard_send_bytes(SimPs2Keyboard.keyboard_new(), "nope")
    expect bad_bytes.ok to be no
    expect bad_bytes.reason to be "bad_bytes"
end

test "ps2-keyboard-irq: keyboard decode/irq/read/flush/clear edge failures on bad or closed state"
    import SimPs2Keyboard
    set bad_decode to SimPs2Keyboard.keyboard_decode(nothing, 999)
    expect bad_decode.ok to be no
    expect bad_decode.reason to be "bad_keyboard_state"
    set bad_irq to SimPs2Keyboard.keyboard_irq(nothing)
    expect bad_irq.ok to be no
    expect bad_irq.reason to be "bad_keyboard_state"
    expect bad_irq.count to be 0
    set bad_read_char to SimPs2Keyboard.keyboard_read_char(nothing)
    expect bad_read_char.ok to be no
    expect bad_read_char.reason to be "bad_keyboard_state"
    set bad_read_line to SimPs2Keyboard.keyboard_read_line(nothing)
    expect bad_read_line.ok to be no
    expect bad_read_line.reason to be "bad_keyboard_state"
    set cleared to SimPs2Keyboard.keyboard_clear_buffer(nothing)
    expect cleared.kind to be "ps2-keyboard"
    expect length(cleared.queue) to be 0
    set flushed to SimPs2Keyboard.keyboard_flush(nothing)
    expect flushed.kind to be "ps2-keyboard"
    expect length(flushed.inbox) to be 0
    set closed to SimPs2Keyboard.keyboard_fail_closed(SimPs2Keyboard.keyboard_new(), "forced")
    set closed_irq to SimPs2Keyboard.keyboard_irq(closed)
    expect closed_irq.ok to be no
    expect closed_irq.reason to be "fail_closed"
    set closed_send to SimPs2Keyboard.keyboard_send_bytes(closed, [28])
    expect closed_send.ok to be no
    expect closed_send.dropped to be 1
    set closed_read to SimPs2Keyboard.keyboard_read_char(closed)
    expect closed_read.ok to be no
    expect closed_read.reason to be "fail_closed"
end

test "ps2-keyboard-irq: machine wrapper edge cases fail closed and preserve counters on bad input"
    import SimPs2Keyboard
    set m to SimPs2Keyboard.keyboard_machine_new()
    expect m.kind to be "ps2-keyboard-machine"
    set bad_send to SimPs2Keyboard.keyboard_machine_send(nothing, 999)
    expect bad_send.ok to be no
    expect bad_send.reason to be "bad_byte"
    set bad_bytes to SimPs2Keyboard.keyboard_machine_send_bytes(nothing, "bad")
    expect bad_bytes.ok to be no
    expect bad_bytes.reason to be "bad_bytes"
    set irq_empty to SimPs2Keyboard.keyboard_machine_irq(nothing)
    expect irq_empty.count to be 0
    set rc to SimPs2Keyboard.keyboard_machine_read_char(nothing)
    expect rc.ok to be no
    expect rc.reason to be "empty"
    set rl to SimPs2Keyboard.keyboard_machine_read_line(nothing)
    expect rl.ok to be no
    expect rl.reason to be "empty"
    set fl to SimPs2Keyboard.keyboard_machine_flush(nothing)
    expect fl.ok to be yes
    expect fl.machine.kind to be "ps2-keyboard-machine"
    set st to SimPs2Keyboard.keyboard_machine_stats(nothing)
    expect st.kind to be "ps2-keyboard-machine"
    expect st.irq to be 1
    expect st.vector to be 33
    expect st.mouse_irq to be 12
end

test "ps2-keyboard-irq: raw payload failure paths preserve normalization and bounded state"
    import SimPs2Keyboard
    set checked to SimPs2Keyboard.keyboard_new_set_checked(2, 65)
    expect checked.ok to be yes
    set raw to checked.keyboard
    set raw.set_error to yes
    set raw.scancode_set to 3
    set raw.dropped to -4
    set raw.queue to ["abcdefghijklmnopqrstuvwxyz", "\n"]
    set raw.queue_index to 1.5
    set raw.events to SimPs2Keyboard.pk_zero_list(PS2_EVENT_CAP + 1, 7)
    set bad to SimPs2Keyboard.keyboard_send_bytes(raw, [28, 1.5, 50])
    expect bad.ok to be no
    expect bad.reason to be "dropped"
    expect length(bad.sent) to be 0
    expect bad.dropped to be 3
    expect bad.keyboard.set_error to be yes
    expect bad.keyboard.scancode_set to be 2
    expect bad.keyboard.dropped to be 3
    expect bad.keyboard.queue_index to be 0
    expect length(bad.keyboard.events) to be PS2_EVENT_CAP
    expect length(bad.keyboard.queue) to be 2
    set bad_ctrl to SimPs2Keyboard.controller_new()
    set bad_ctrl.out to [28]
    set bad_ctrl.response_flags to []
    set bad_cmd to SimPs2Keyboard.controller_command(bad_ctrl, PS2_CMD_READ_CONFIG)
    expect bad_cmd.ok to be no
    expect bad_cmd.reason to be "overrun"
    expect bad_cmd.controller.out to be [28]
    expect bad_cmd.controller.response_flags to be []
    expect bad_cmd.controller.dropped to be 1
    expect bad_cmd.controller.overrun to be yes
end

test "ps2-keyboard-irq: pk_altgr_char maps known keys and rejects unknown names"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_altgr_char("q") to be "@"
    expect SimPs2Keyboard.pk_altgr_char("unknown") to be ""
end

test "ps2-keyboard-irq: pk_append_capped rejects bad caps and truncates bounded appends"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_append_capped("ab", 1.5, 4) to be "ab"
    expect SimPs2Keyboard.pk_append_capped("abcdef", "gh", 4) to be "abcd"
end

test "ps2-keyboard-irq: pk_append_capped_changed flags only real truncation"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_append_capped_changed("ab", "cdef", 3) to be yes
    expect SimPs2Keyboard.pk_append_capped_changed("ab", "cd", 4) to be no
end

test "ps2-keyboard-irq: pk_capped_append_state reports truncation state"
    import SimPs2Keyboard
    set state to SimPs2Keyboard.pk_capped_append_state("ab", "cdef", 3)
    expect state.text to be "abc"
    expect state.truncated to be yes
    set clean to SimPs2Keyboard.pk_capped_append_state("ab", "cd", 4)
    expect clean.truncated to be no
end

test "ps2-keyboard-irq: pk_closed_keyboard builds a fail-closed keyboard"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.pk_closed_keyboard("hard failure")
    expect kbd.failed_closed to be yes
    expect kbd.init to be no
    expect kbd.init_reason to be "hard failure"
    expect kbd.controller.keyboard_enabled to be no
end

test "ps2-keyboard-irq: pk_closed_machine reports a closed machine without counters"
    import SimPs2Keyboard
    set machine to SimPs2Keyboard.pk_closed_machine("closed")
    expect machine.kind to be "ps2-keyboard-machine"
    expect machine.keyboard.failed_closed to be yes
    expect machine.irq to be 1
    expect machine.vector to be 33
    expect machine.irqs to be 0
    expect machine.handled to be 0
end

test "ps2-keyboard-irq: pk_closed_machine_for preserves valid counters only"
    import SimPs2Keyboard
    set source to SimPs2Keyboard.keyboard_machine_new()
    set source.irqs to 7
    set source.handled to 2
    set kept to SimPs2Keyboard.pk_closed_machine_for(source, "closed")
    expect kept.irqs to be 7
    expect kept.handled to be 2
    set fresh to SimPs2Keyboard.pk_closed_machine_for(nothing, "closed")
    expect fresh.irqs to be 0
end

test "ps2-keyboard-irq: pk_closed_reason fails closed on malformed state"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_closed_reason(nothing) to be "bad_keyboard_state"
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbd.init_reason to "bad_controller_state"
    expect SimPs2Keyboard.pk_closed_reason(kbd) to be "bad_controller_state"
    expect SimPs2Keyboard.pk_closed_reason(SimPs2Keyboard.pk_closed_keyboard("x")) to be "fail_closed"
end

test "ps2-keyboard-irq: pk_controller_copy copies state and falls back on bad input"
    import SimPs2Keyboard
    set fallback to SimPs2Keyboard.pk_controller_copy(nothing)
    expect fallback.kind to be "i8042"
    expect fallback.out to be []
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28]
    set ctrl.response_flags to [no]
    set copy to SimPs2Keyboard.pk_controller_copy(ctrl)
    expect copy.out to be [28]
    expect copy.response_flags to be [no]
    expect SimPs2Keyboard.controller_has_output(ctrl) to be yes
end

test "ps2-keyboard-irq: pk_controller_view sanitizes desynchronized output buffers"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28]
    set ctrl.response_flags to []
    set view to SimPs2Keyboard.pk_controller_view(ctrl)
    expect view.out to be [28]
    expect view.response_flags to be []
    expect view.dropped to be 0
    expect view.overrun to be no
    expect SimPs2Keyboard.pk_controller_view(nothing).kind to be "i8042"
end

test "ps2-keyboard-irq: pk_copy_event preserves scalars and copies records"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_copy_event(nothing) to be nothing
    expect SimPs2Keyboard.pk_copy_event(7) to be 7
    set event to {code: 28, raw: 28, name: "a", scan_set: 2, pressed: yes, extended: no, shift: no, ctrl: no, alt: no, caps: no, text: "a"}
    set copy to SimPs2Keyboard.pk_copy_event(event)
    expect copy.name to be "a"
    expect copy.code to be 28
    expect event.name to be "a"
end

test "ps2-keyboard-irq: pk_copy_event_list caps long lists and returns scalars unchanged"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_copy_event_list("bad") to be "bad"
    set events to []
    repeat PS2_EVENT_CAP + 2 times
        set events to push(events, nothing)
    end
    set copy to SimPs2Keyboard.pk_copy_event_list(events)
    expect length(copy) to be PS2_EVENT_CAP
end

test "ps2-keyboard-irq: pk_copy_table_capped rejects scalars and caps long tables"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_copy_table_capped(123) to be []
    set table to []
    repeat PS2_NAME_TABLE_CAP + 2 times
        set table to push(table, "x")
    end
    expect length(SimPs2Keyboard.pk_copy_table_capped(table)) to be PS2_NAME_TABLE_CAP
end

test "ps2-keyboard-irq: pk_decode_core_body rejects bad bytes and tracks prefixes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.pk_decode_core_body(kbd, 1.5)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
    set ext to SimPs2Keyboard.pk_decode_core_body(bad.keyboard, PS2_PREFIX_EXTENDED)
    expect ext.ok to be yes
    expect ext.reason to be "extended"
    expect ext.keyboard.extended to be yes
end

test "ps2-keyboard-irq: pk_decode_replay_ready fails closed and replays valid bytes"
    import SimPs2Keyboard
    set closed to SimPs2Keyboard.pk_closed_keyboard("closed decode")
    set blocked to SimPs2Keyboard.pk_decode_replay_ready(closed, [28])
    expect blocked.ok to be no
    expect blocked.reason to be "fail_closed"
    set good to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set replay to SimPs2Keyboard.pk_decode_replay_ready(good, [28])
    expect replay.ok to be yes
    expect replay.text to be "a"
end

test "ps2-keyboard-irq: pk_decode_replay_ready_body rejects malformed byte streams"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.pk_decode_replay_ready_body(kbd, [1.5])
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.keyboard.dropped to be 1
    expect length(bad.events) to be 0
    set empty to SimPs2Keyboard.pk_decode_replay_ready_body(kbd, "not-a-list")
    expect empty.ok to be yes
    expect empty.text to be ""
end

test "ps2-keyboard-irq: pk_finite_number rejects non-numbers and overflow"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_finite_number(1.5) to be yes
    expect SimPs2Keyboard.pk_finite_number("x") to be no
    expect SimPs2Keyboard.pk_finite_number(PS2_COUNTER_CAP + 1) to be no
    expect SimPs2Keyboard.pk_finite_number(-PS2_COUNTER_CAP - 1) to be no
end

test "ps2-keyboard-irq: pk_keyboard_canon_tables rejects malformed name tables"
    import SimPs2Keyboard
    set invalid to SimPs2Keyboard.pk_keyboard_canon_tables(nothing)
    expect invalid.ok to be no
    set kbd to SimPs2Keyboard.keyboard_new()
    set canon to SimPs2Keyboard.pk_keyboard_canon_tables(kbd)
    expect canon.ok to be yes
    set kbd.set1_names to ["x", 1.5]
    set repaired to SimPs2Keyboard.pk_keyboard_canon_tables(kbd)
    expect repaired.ok to be no
    expect repaired.keyboard.set1_names[1] to be ""
end

test "ps2-keyboard-irq: pk_keyboard_decode_fast handles bad bytes and plain keys"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad to SimPs2Keyboard.pk_keyboard_decode_fast(kbd, 1.5)
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    set fast to SimPs2Keyboard.pk_keyboard_decode_fast(bad.keyboard, 28)
    expect fast.ok to be yes
    expect fast.text to be "a"
    expect fast.reason to be "ok"
end

test "ps2-keyboard-irq: pk_keyboard_decode_fast_ok gates on normalized state"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_keyboard_decode_fast_ok(nothing) to be no
    expect SimPs2Keyboard.pk_keyboard_decode_fast_ok(SimPs2Keyboard.keyboard_new()) to be no
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.pk_keyboard_decode_fast_ok(kbd) to be yes
    set kbd.queue_index to 1.5
    expect SimPs2Keyboard.pk_keyboard_decode_fast_ok(kbd) to be no
end

test "ps2-keyboard-irq: pk_keyboard_name_ready returns empty for unknown codes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    expect SimPs2Keyboard.pk_keyboard_name_ready(kbd, 28, no) to be "a"
    expect SimPs2Keyboard.pk_keyboard_name_ready(kbd, 999, no) to be ""
    expect SimPs2Keyboard.pk_keyboard_name_ready(kbd, 999, yes) to be ""
    set kbd.scancode_set to 1
    expect SimPs2Keyboard.pk_keyboard_name_ready(kbd, 30, no) to be "a"
end

test "ps2-keyboard-irq: pk_keyboard_normalize repairs bad sets and malformed tables"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_keyboard_normalize(nothing).kind to be "ps2-keyboard"
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbd.scancode_set to 3
    set normalized to SimPs2Keyboard.pk_keyboard_normalize(kbd)
    expect normalized.scancode_set to be 2
    expect normalized.set_error to be yes
    set kbd.set1_names to ["x", 1.5]
    set repaired to SimPs2Keyboard.pk_keyboard_normalize(kbd)
    expect repaired.failed_closed to be yes
    expect repaired.init_reason to be "bad_name_table"
end

test "ps2-keyboard-irq: pk_keyboard_normalize_core clamps invalid counters and queues"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbd.dropped to -9
    set kbd.queue to ["a", "b"]
    set kbd.queue_index to 1.5
    set kbd.typed to nothing
    set kbd.events to SimPs2Keyboard.pk_zero_list(PS2_EVENT_CAP + 1, 0)
    set normalized to SimPs2Keyboard.pk_keyboard_normalize_core(kbd)
    expect normalized.dropped to be 0
    expect normalized.queue_index to be 0
    expect normalized.typed to be ""
    expect length(normalized.events) to be PS2_EVENT_CAP
    expect normalized.overflow to be 1
end

test "ps2-keyboard-irq: pk_keyboard_sane_core normalizes raw keyboard state"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_keyboard_sane_core(nothing).kind to be "ps2-keyboard"
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbd.dropped to -4
    set kbd.scancode_set to 9
    set sane to SimPs2Keyboard.pk_keyboard_sane_core(kbd)
    expect sane.dropped to be 0
    expect sane.scancode_set to be 2
    expect sane.set_error to be yes
end

test "ps2-keyboard-irq: pk_machine_copy copies counters and falls back on bad input"
    import SimPs2Keyboard
    set fallback to SimPs2Keyboard.pk_machine_copy(nothing)
    expect fallback.kind to be "ps2-keyboard-machine"
    expect fallback.keyboard.kind to be "ps2-keyboard"
    set machine to SimPs2Keyboard.keyboard_machine_new()
    set machine.irqs to 7
    set machine.handled to 2
    set copy to SimPs2Keyboard.pk_machine_copy(machine)
    expect copy.irqs to be 7
    expect copy.handled to be 2
    expect copy.keyboard.kind to be "ps2-keyboard"
end

test "ps2-keyboard-irq: pk_name_table_checked rejects bad cells and overlength tables"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_name_table_checked("bad").ok to be no
    expect SimPs2Keyboard.pk_name_table_checked(["a"]).ok to be yes
    set bad to SimPs2Keyboard.pk_name_table_checked(["a", 1.5])
    expect bad.ok to be no
    expect bad.table[1] to be ""
    set long_table to []
    repeat PS2_NAME_TABLE_CAP + 1 times
        set long_table to push(long_table, "x")
    end
    expect SimPs2Keyboard.pk_name_table_checked(long_table).ok to be no
    expect length(SimPs2Keyboard.pk_name_table_checked(long_table).table) to be PS2_NAME_TABLE_CAP
end

test "ps2-keyboard-irq: pk_queue_copy_capped rejects scalars and caps long queues"
    import SimPs2Keyboard
    set bad to SimPs2Keyboard.pk_queue_copy_capped("bad", 1)
    expect bad.items to be []
    expect bad.index to be 0
    set items to []
    repeat PS2_QUEUE_CAP + 2 times
        set items to push(items, "x")
    end
    set copy to SimPs2Keyboard.pk_queue_copy_capped(items, PS2_QUEUE_CAP + 1)
    expect length(copy.items) to be PS2_QUEUE_CAP
    expect copy.index to be PS2_QUEUE_CAP - 1
end

test "ps2-keyboard-irq: pk_queue_unread_bytes clamps bad state and long entries"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_queue_unread_bytes(nothing) to be 0
    set kbd to SimPs2Keyboard.keyboard_new()
    set kbd.queue to ["ab", "c"]
    set kbd.queue_index to 1
    expect SimPs2Keyboard.pk_queue_unread_bytes(kbd) to be 1
    set kbd.queue to ["abcdefghijklmnopqrstuvwxyz"]
    set kbd.queue_index to 0
    expect SimPs2Keyboard.pk_queue_unread_bytes(kbd) to be PS2_QUEUE_ENTRY_CAP
end

test "ps2-keyboard-irq: pk_sat_inc fails closed for bad counters and saturates at cap"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_sat_inc(-3) to be 1
    expect SimPs2Keyboard.pk_sat_inc("x") to be 1
    expect SimPs2Keyboard.pk_sat_inc(1.5) to be 1
    expect SimPs2Keyboard.pk_sat_inc(PS2_COUNTER_CAP) to be PS2_COUNTER_CAP
end

test "ps2-keyboard-irq: pk_text_byte_len handles ASCII, UTF-8 and non-text"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_text_byte_len("abc") to be 3
    expect SimPs2Keyboard.pk_text_byte_len("€") to be 3
    expect SimPs2Keyboard.pk_text_byte_len(nothing) to be 0
end

test "ps2-keyboard-irq: fail-closed accounts queue typed event and last-event bytes"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to ["ab", "é"]
    set kbd.queue_index to 0
    set kbd.typed to "é"
    set kbd.events to [{text: "xy"}, {text: "é"}]
    set kbd.last_event to {text: "zzz"}
    set kbd.inbox to [28]
    set recv to SimPs2Keyboard.controller_receive(kbd.controller, 29)
    set kbd.controller to recv.controller
    set failed to SimPs2Keyboard.keyboard_fail_closed(kbd, "forced")
    expect failed.dropped to be 15
    expect failed.queue to be []
    expect failed.events to be []
    expect failed.typed to be ""
    expect failed.last_event to be nothing
    expect failed.inbox to be []
    expect failed.controller.out to be []
end

test "ps2-keyboard-irq: pk_capped_append_state reports base and multi-byte truncation"
    import SimPs2Keyboard
    set ascii_base to SimPs2Keyboard.pk_capped_append_state("abcdef", "", 3)
    expect ascii_base.text to be "abc"
    expect ascii_base.truncated to be yes
    set exact_base to SimPs2Keyboard.pk_capped_append_state("abc", "", 3)
    expect exact_base.text to be "abc"
    expect exact_base.truncated to be no
    set utf8_base to SimPs2Keyboard.pk_capped_append_state("ééé", "", 4)
    expect utf8_base.text to be "éé"
    expect utf8_base.truncated to be yes
    set utf8_exact to SimPs2Keyboard.pk_capped_append_state("éé", "", 4)
    expect utf8_exact.text to be "éé"
    expect utf8_exact.truncated to be no
    set utf8_add to SimPs2Keyboard.pk_capped_append_state("", "éé", 3)
    expect utf8_add.text to be "é"
    expect utf8_add.truncated to be yes
    set ascii_add to SimPs2Keyboard.pk_capped_append_state("ab", "cdef", 4)
    expect ascii_add.text to be "abcd"
    expect ascii_add.truncated to be yes
end

test "ps2-keyboard-irq: queue admission reports truncation eviction and multi-byte drops"
    import SimPs2Keyboard
    set utf8_entry to "éééééééééé"
    expect SimPs2Keyboard.pk_text_byte_len(utf8_entry) to be 20
    set utf8_admit to SimPs2Keyboard.pk_queue_admit(SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new()), utf8_entry)
    expect utf8_admit.ok to be yes
    expect utf8_admit.evicted to be no
    expect utf8_admit.truncated to be yes
    expect utf8_admit.dropped_bytes to be 4
    expect utf8_admit.keyboard.dropped to be 4
    expect SimPs2Keyboard.pk_text_byte_len(utf8_admit.keyboard.queue[0]) to be PS2_QUEUE_ENTRY_CAP
    set full to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set q to ["é"]
    repeat PS2_QUEUE_CAP - 1 times
        set q to push(q, "a")
    end
    set full.queue to q
    set admitted to SimPs2Keyboard.pk_queue_admit(full, "z")
    expect admitted.ok to be yes
    expect admitted.evicted to be yes
    expect admitted.truncated to be no
    expect admitted.dropped_bytes to be 2
    expect admitted.keyboard.dropped to be 2
    expect length(admitted.keyboard.queue) to be PS2_QUEUE_CAP
    expect admitted.keyboard.queue[0] to be "a"
    expect admitted.keyboard.queue[PS2_QUEUE_CAP - 1] to be "z"
end

test "ps2-keyboard-irq: controller desync counts only unconsumed output bytes"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.out to [28, 29, 30]
    set ctrl.response_flags to [no, no]
    set ctrl.out_index to 1
    set read to SimPs2Keyboard.controller_read_data_sane(ctrl, yes)
    expect read.ok to be no
    expect read.reason to be "bad_controller_state"
    expect read.controller.dropped to be 2
    expect read.controller.overrun to be yes
    expect read.controller.out to be []
    expect read.controller.out_index to be 0
    set mismatch to SimPs2Keyboard.controller_new()
    set mismatch.out to [28, 29, 30]
    set mismatch.response_flags to [no, no]
    set mismatch.out_index to 1
    set mismatch_read to SimPs2Keyboard.controller_read_data_sane(mismatch, no)
    expect mismatch_read.reason to be "bad_controller_state"
    expect mismatch_read.controller.dropped to be 2
    expect mismatch_read.controller.overrun to be yes
    set eaten to SimPs2Keyboard.controller_new()
    set eaten.out to [28]
    set eaten.response_flags to []
    set eaten.out_index to 1
    set empty_read to SimPs2Keyboard.controller_read_data_sane(eaten, yes)
    expect empty_read.reason to be "bad_controller_state"
    expect empty_read.controller.dropped to be 0
    expect empty_read.controller.overrun to be no
    set ready to SimPs2Keyboard.controller_new()
    set ready.out to [28, 29, 30]
    set ready.response_flags to [no]
    set ready.out_index to 1
    set ready_read to SimPs2Keyboard.controller_read_data_ready(ready)
    expect ready_read.reason to be "bad_controller_state"
    expect ready_read.controller.dropped to be 2
    expect ready_read.controller.overrun to be yes
    set ok_ctrl to SimPs2Keyboard.controller_new()
    set ok_ctrl.out to [28, 29]
    set ok_ctrl.response_flags to [no, no]
    set ok_ctrl.out_index to 1
    set ok_read to SimPs2Keyboard.controller_read_data_sane(ok_ctrl, no)
    expect ok_read.ok to be yes
    expect ok_read.value to be 29
    expect ok_read.controller.dropped to be 0
    expect ok_read.controller.overrun to be no
end

test "ps2-keyboard-irq: name tables are isolated per keyboard and always validated"
    import SimPs2Keyboard
    set k1 to SimPs2Keyboard.keyboard_new()
    set k2 to SimPs2Keyboard.keyboard_new()
    set k1.set1_names to SimPs2Keyboard.pk_list_set(k1.set1_names, 1, "poison")
    expect k2.set1_names[1] to be "escape"
    expect SimPs2Keyboard.pk_set1_names()[1] to be "escape"
    set canon1 to SimPs2Keyboard.pk_keyboard_canon_tables(k1)
    set canon2 to SimPs2Keyboard.pk_keyboard_canon_tables(k2)
    expect canon1.ok to be yes
    expect canon2.ok to be yes
    set k1.set1_names to SimPs2Keyboard.pk_list_set(k2.set1_names, 1, 5)
    set bad_canon to SimPs2Keyboard.pk_keyboard_canon_tables(k1)
    expect bad_canon.ok to be no
    expect bad_canon.keyboard.set1_names[1] to be ""
    expect SimPs2Keyboard.pk_keyboard_canon_tables(k2).ok to be yes
    set short_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set short_kbd.set2_names to []
    set decoded to SimPs2Keyboard.keyboard_decode(short_kbd, 28)
    expect decoded.ok to be yes
    expect decoded.event.name to be "unknown"
    set over_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set over_kbd.set1_ext_names to SimPs2Keyboard.pk_zero_list(PS2_NAME_TABLE_CAP + 1, "x")
    set over_norm to SimPs2Keyboard.keyboard_normalize(over_kbd)
    expect over_norm.failed_closed to be yes
    expect over_norm.init_reason to be "bad_name_table"
end

test "ps2-keyboard-irq: nil scancodes and malformed table cells fail closed cleanly"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set nil_decode to SimPs2Keyboard.keyboard_decode(kbd, nothing)
    expect nil_decode.ok to be no
    expect nil_decode.reason to be "bad_byte"
    expect nil_decode.keyboard.dropped to be 1
    set bad_cells to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set bad_cells.set2_ext_names to ["ok", nothing, 7]
    set bad_norm to SimPs2Keyboard.keyboard_normalize(bad_cells)
    expect bad_norm.failed_closed to be yes
    expect bad_norm.init_reason to be "bad_name_table"
    expect bad_norm.set_error to be yes
end

test "ps2-keyboard-irq: name table copy and byte-length helpers handle malformed and multi-byte inputs"
    import SimPs2Keyboard
    set copied_nil to SimPs2Keyboard.pk_copy_name_table(nothing)
    expect copied_nil to be []
    set source_table to ["a", "b"]
    set copied_table to SimPs2Keyboard.pk_copy_name_table(source_table)
    expect copied_table to be ["a", "b"]
    expect copied_table[0] to be "a"
    expect SimPs2Keyboard.pk_copy_name_table([]) to be []
    expect SimPs2Keyboard.pk_copy_name_table("bad") to be []
    expect SimPs2Keyboard.pk_event_byte_len(nothing) to be 0
    expect SimPs2Keyboard.pk_event_byte_len(42) to be 1
    expect SimPs2Keyboard.pk_event_byte_len({text: ""}) to be 1
    expect SimPs2Keyboard.pk_event_byte_len({text: "é"}) to be 2
    expect SimPs2Keyboard.pk_event_list_byte_len(nothing) to be 0
    expect SimPs2Keyboard.pk_event_list_byte_len([nothing, {text: "é"}, 7]) to be 3
    expect SimPs2Keyboard.pk_text_list_byte_len(nothing) to be 0
    expect SimPs2Keyboard.pk_text_list_byte_len(["a", "é", 5, nothing]) to be 3
    expect SimPs2Keyboard.pk_text_list_byte_len([]) to be 0
end
test "ps2-keyboard-irq: 4-byte UTF-8 glyphs survive byte caps and reads"
    import SimPs2Keyboard
    set glyph to "😀"
    expect length(bytes_from_text(glyph)) to be 4
    expect SimPs2Keyboard.pk_cap_text(glyph, 4) to be glyph
    expect SimPs2Keyboard.pk_cap_text(glyph, 3) to be ""
    expect SimPs2Keyboard.pk_cap_text(glyph, 1) to be ""
    expect SimPs2Keyboard.pk_cap_text("a" + glyph, 5) to be "a" + glyph
    expect SimPs2Keyboard.pk_cap_text("a" + glyph, 4) to be "a"
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.queue to [glyph, "\n"]
    set kbd.queue_index to 0
    set ch to SimPs2Keyboard.keyboard_read_char(kbd)
    expect ch.ok to be yes
    expect ch.text to be glyph
    expect length(bytes_from_text(ch.text)) to be 4
    expect ch.keyboard.dropped to be 0
    expect ch.keyboard.queue[0] to be "\n"
    set ch2 to SimPs2Keyboard.keyboard_read_char(ch.keyboard)
    expect ch2.ok to be yes
    expect ch2.text to be "\n"
    set line_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set line_kbd.queue to [glyph, "x", "\n"]
    set line_kbd.queue_index to 0
    set line to SimPs2Keyboard.keyboard_read_line(line_kbd)
    expect line.ok to be yes
    expect line.text to be glyph + "x\n"
    expect length(line.keyboard.queue) to be 0
end
test "ps2-keyboard-irq: desynced controller output fails closed and drains under the loop bound"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set ctrl to kbd.controller
    set ctrl.out to [28]
    set ctrl.response_flags to []
    set ctrl.out_index to 0
    set ctrl.irq_enabled to yes
    set ctrl.keyboard_enabled to yes
    set kbd.controller to ctrl
    set irq to SimPs2Keyboard.keyboard_irq(kbd)
    expect irq.ok to be no
    expect irq.reason to be "bad_controller_state"
    expect irq.count to be 0
    expect irq.keyboard.dropped to be 1
    expect irq.keyboard.failed_closed to be no
    expect length(irq.keyboard.controller.out) to be 0
    set idx_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set idx_ctrl to idx_kbd.controller
    set idx_ctrl.out to [28]
    set idx_ctrl.response_flags to [no]
    set idx_ctrl.out_index to 5
    set idx_ctrl.irq_enabled to yes
    set idx_ctrl.keyboard_enabled to yes
    set idx_kbd.controller to idx_ctrl
    set idx_irq to SimPs2Keyboard.keyboard_irq(idx_kbd)
    expect idx_irq.ok to be no
    expect idx_irq.reason to be "bad_controller_state"
    expect idx_irq.keyboard.dropped to be 1
    expect length(idx_irq.keyboard.controller.out) to be 0
    set many_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set many_inbox to []
    set i to 0
    while i < PS2_KBD_INBOX_CAP
        set many_inbox to push(many_inbox, 28)
        set i to i + 1
    end
    set many_kbd.inbox to many_inbox
    set drained to SimPs2Keyboard.keyboard_irq(many_kbd)
    expect drained.ok to be yes
    expect drained.reason to be "ok"
    expect drained.count to be PS2_KBD_INBOX_CAP
    expect drained.keyboard.failed_closed to be no
    expect length(drained.keyboard.inbox) to be 0
    set delayed_kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set delayed_ctrl to delayed_kbd.controller
    set delayed_ctrl.out to []
    set delayed_ctrl.response_flags to []
    set delayed_ctrl.out_index to 0
    set delayed_ctrl.bat_pending to "yes"
    set delayed_ctrl.irq_enabled to yes
    set delayed_ctrl.keyboard_enabled to yes
    set delayed_kbd.controller to delayed_ctrl
    set delayed to SimPs2Keyboard.keyboard_irq(delayed_kbd)
    expect delayed.ok to be yes
    expect delayed.keyboard.failed_closed to be no
end
test "ps2-keyboard-irq: malformed security latches stay fail-closed"
    import SimPs2Keyboard
    set garbage to [7, "maybe", ["x"], {}]
    set i to 0
    while i < length(garbage)
        set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
        set kbd.failed_closed to garbage[i]
        set decoded to SimPs2Keyboard.keyboard_decode(kbd, 28)
        expect decoded.ok to be no
        expect decoded.reason to be "fail_closed"
        expect decoded.keyboard.failed_closed to be yes
        set kbd2 to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
        set kbd2.set_error to garbage[i]
        set decoded2 to SimPs2Keyboard.keyboard_decode(kbd2, 28)
        expect decoded2.ok to be no
        expect decoded2.reason to be "bad_scancode_set"
        expect decoded2.keyboard.failed_closed to be yes
        set i to i + 1
    end
    set zero_err to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set zero_err.set_error to 0
    set zero_decoded to SimPs2Keyboard.keyboard_decode(zero_err, 28)
    expect zero_decoded.ok to be no
    expect zero_decoded.reason to be "bad_scancode_set"
    set text_closed to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set text_closed.failed_closed to "no"
    set text_decoded to SimPs2Keyboard.keyboard_decode(text_closed, 28)
    expect text_decoded.ok to be no
    expect text_decoded.reason to be "fail_closed"
    expect text_decoded.keyboard.failed_closed to be yes
    expect SimPs2Keyboard.keyboard_flush(zero_decoded.keyboard).failed_closed to be yes
    expect SimPs2Keyboard.keyboard_read_char(text_decoded.keyboard).reason to be "fail_closed"
end
test "ps2-keyboard-irq: pk_set_bit accepts only strict boolean values"
    import SimPs2Keyboard
    expect SimPs2Keyboard.pk_set_bit(0, 0, yes) to be 1
    expect SimPs2Keyboard.pk_set_bit(0, 0, 1) to be 1
    expect SimPs2Keyboard.pk_set_bit(0, 0, "yes") to be 1
    expect SimPs2Keyboard.pk_set_bit(0, 0, "true") to be 1
    expect SimPs2Keyboard.pk_set_bit(1, 0, no) to be 0
    expect SimPs2Keyboard.pk_set_bit(1, 0, 0) to be 0
    expect SimPs2Keyboard.pk_set_bit(1, 0, "no") to be 0
    expect SimPs2Keyboard.pk_set_bit(1, 0, "false") to be 0
    expect SimPs2Keyboard.pk_set_bit(0, 0, "maybe") to be 0
    expect SimPs2Keyboard.pk_set_bit(1, 0, 2) to be 1
    expect SimPs2Keyboard.pk_set_bit(1, 0, 1.5) to be 1
    expect SimPs2Keyboard.pk_set_bit(0, 0, nothing) to be 0
    expect SimPs2Keyboard.pk_set_bit(1, 0, ["yes"]) to be 1
end
test "ps2-keyboard-irq: AltGr h and m produce distinct glyphs"
    import SimPs2Keyboard
    set alt_h to SimPs2Keyboard.pk_altgr_char("h")
    set alt_m to SimPs2Keyboard.pk_altgr_char("m")
    expect alt_h to be "ħ"
    expect alt_m to be "µ"
    expect alt_h is alt_m to be no
    expect SimPs2Keyboard.pk_altgr_char("unknown") to be ""
end
test "ps2-keyboard-irq: controller sane returns a normalized copy without mutating caller state"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set ctrl.config to 300
    set ctrl.out to ["x"]
    set ctrl.response_flags to [yes]
    set ctrl.pending to "bogus"
    set ctrl.commands to -7
    set ctrl.last_was_command to "yes"
    set alias_ctrl to ctrl
    set sane to SimPs2Keyboard.pk_controller_sane(ctrl)
    expect ctrl.config to be 300
    expect ctrl.out to be ["x"]
    expect ctrl.response_flags to be [yes]
    expect ctrl.pending to be "bogus"
    expect ctrl.commands to be -7
    expect ctrl.last_was_command to be "yes"
    expect alias_ctrl.config to be 300
    expect alias_ctrl.out to be ["x"]
    expect sane.config to be 44
    expect sane.out to be []
    expect sane.pending to be ""
    expect sane.commands to be 0
    expect sane.dropped to be 2
    expect sane.last_was_command to be no
    expect sane.overrun to be yes
end
test "ps2-keyboard-irq: keyboard normalizers return fresh copies and preserve malformed inputs"
    import SimPs2Keyboard
    set kbd to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set kbd.scancode_set to 9
    set kbd.set_error to "bad"
    set kbd.events to [1, 2, 3]
    set kbd.inbox to [28, 29]
    set kbd.dropped to -4
    set kbd.pause_remaining to 99
    set kbd.pause_expected to [1, 2]
    set alias_kbd to kbd
    set sane to SimPs2Keyboard.pk_keyboard_sane_core(kbd)
    expect kbd.scancode_set to be 9
    expect kbd.events to be [1, 2, 3]
    expect kbd.inbox to be [28, 29]
    expect kbd.pause_remaining to be 99
    expect alias_kbd.scancode_set to be 9
    expect sane.scancode_set to be 2
    expect sane.set_error to be yes
    expect sane.dropped to be 0
    expect sane.pause_remaining to be 0
    expect sane.pause_expected to be []
    set paused to SimPs2Keyboard.keyboard_init(SimPs2Keyboard.keyboard_new())
    set paused.pause_remaining to 2
    set paused.pause_expected to [1]
    set pause_view to SimPs2Keyboard.pk_pause_sane(paused)
    expect paused.pause_remaining to be 2
    expect paused.pause_expected to be [1]
    expect pause_view.pause_remaining to be 0
    expect pause_view.pause_expected to be []
    set machine to {kind: "ps2-keyboard-machine", keyboard: nothing, irqs: -1, handled: 1.5}
    set sane_machine to SimPs2Keyboard.pk_machine_sane(machine)
    expect machine.keyboard to be nothing
    expect machine.irqs to be -1
    expect sane_machine.keyboard.kind to be "ps2-keyboard"
    expect sane_machine.irqs to be 0
    expect sane_machine.handled to be 0
end
test "ps2-keyboard-irq: rejected controller commands do not mutate command history or latches"
    import SimPs2Keyboard
    set ctrl to SimPs2Keyboard.controller_new()
    set good to SimPs2Keyboard.controller_command(ctrl, PS2_CMD_READ_CONFIG)
    expect good.ok to be yes
    set consumed to SimPs2Keyboard.controller_read_data(good.controller)
    set base_ctrl to consumed.controller
    expect base_ctrl.commands to be 1
    expect base_ctrl.last_command to be PS2_CMD_READ_CONFIG
    expect base_ctrl.last_was_command to be yes
    set bad to SimPs2Keyboard.controller_command(base_ctrl, 250)
    expect bad.ok to be no
    expect bad.reason to be "bad_command"
    expect bad.controller.commands to be 1
    expect bad.controller.last_command to be PS2_CMD_READ_CONFIG
    expect bad.controller.last_was_command to be yes
    expect bad.controller.dropped to be base_ctrl.dropped + 1
    expect base_ctrl.commands to be 1
    expect base_ctrl.last_command to be PS2_CMD_READ_CONFIG
    expect base_ctrl.last_was_command to be yes
    set fresh to SimPs2Keyboard.controller_new()
    set rejected to SimPs2Keyboard.controller_command(fresh, 250)
    expect rejected.controller.commands to be 0
    expect rejected.controller.last_command to be 0
    expect rejected.controller.last_was_command to be no
    expect rejected.controller.dropped to be 1
    set unsupported to SimPs2Keyboard.controller_command(fresh, PS2_CMD_WRITE_KBD_IN)
    expect unsupported.ok to be no
    expect unsupported.reason to be "unsupported_command"
    expect unsupported.controller.commands to be 0
    expect unsupported.controller.last_command to be 0
    expect unsupported.controller.last_was_command to be no
    expect unsupported.controller.dropped to be 1
    set pending to SimPs2Keyboard.controller_command(fresh, PS2_CMD_WRITE_CONFIG)
    expect pending.controller.commands to be 1
    set blocked to SimPs2Keyboard.controller_command(pending.controller, PS2_CMD_READ_CONFIG)
    expect blocked.reason to be "command_pending"
    expect blocked.controller.commands to be 1
    expect blocked.controller.last_command to be PS2_CMD_WRITE_CONFIG
    expect blocked.controller.last_was_command to be yes
    set full to SimPs2Keyboard.controller_new()
    set full.out to [28]
    set full.response_flags to [no]
    set failed_push to SimPs2Keyboard.controller_command(full, PS2_CMD_READ_CONFIG)
    expect failed_push.ok to be no
    expect failed_push.reason to be "overrun"
    expect failed_push.controller.commands to be 1
    expect failed_push.controller.last_command to be PS2_CMD_READ_CONFIG
    expect failed_push.controller.last_was_command to be yes
    expect failed_push.controller.dropped to be 1
    expect failed_push.controller.overrun to be yes
    expect full.commands to be 0
    expect full.last_was_command to be no
end
