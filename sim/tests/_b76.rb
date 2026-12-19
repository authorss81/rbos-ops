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
