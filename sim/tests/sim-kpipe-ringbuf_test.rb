test "kpipe-ringbuf: ring starts empty with clamped capacity"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    expect ring.kind to be "kpipe_ring"
    expect ring.capacity to be 4
    expect SimKpipe.kpipe_ring_count(ring) to be 0
    expect SimKpipe.kpipe_ring_free(ring) to be 4
    expect SimKpipe.kpipe_ring_is_empty(ring) to be yes
    expect SimKpipe.kpipe_ring_is_full(ring) to be no
    expect ring.high_water to be 0
    expect ring.buffer to be [0, 0, 0, 0]
    expect SimKpipe.kpipe_ring_new(0).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_new(-3).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_make(2).capacity to be 2
    expect SimKpipe.kpipe_ring_new_default().capacity to be KPIPE_DEFAULT_CAPACITY
end

test "kpipe-ringbuf: ring write read peek and counters"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(8)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3])
    expect written.ok to be yes
    expect written.written to be 3
    expect written.remaining to be 0
    expect written.reason to be "ok"
    set ring to written.ring
    expect SimKpipe.kpipe_ring_count(ring) to be 3
    expect SimKpipe.kpipe_ring_free(ring) to be 5
    expect ring.high_water to be 3
    expect ring.bytes_written to be 3
    expect ring.writes to be 1

    set peeked to SimKpipe.kpipe_ring_peek(ring, 2)
    expect peeked.data to be [1, 2]
    expect SimKpipe.kpipe_ring_count(peeked.ring) to be 3
    expect SimKpipe.kpipe_ring_to_list(ring) to be [1, 2, 3]

    set read1 to SimKpipe.kpipe_ring_read(ring, 2)
    expect read1.ok to be yes
    expect read1.data to be [1, 2]
    expect read1.count to be 2
    expect read1.remaining to be 1
    set ring to read1.ring
    expect ring.bytes_read to be 2
    expect ring.reads to be 1

    set read2 to SimKpipe.kpipe_ring_read(ring, 5)
    expect read2.data to be [3]
    expect read2.count to be 1
    expect read2.remaining to be 0
    set ring to read2.ring
    expect SimKpipe.kpipe_ring_is_empty(ring) to be yes

    set empty to SimKpipe.kpipe_ring_read(ring, 1)
    expect empty.ok to be no
    expect empty.data to be []
    expect empty.reason to be "empty"
    expect empty.ring.empty_count to be 1
    set zero to SimKpipe.kpipe_ring_read(empty.ring, 0)
    expect zero.ok to be yes
    expect zero.data to be []
    expect zero.count to be 0
end

test "kpipe-ringbuf: ring wraps head and tail while preserving order"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3])
    set ring to written.ring
    set drained to SimKpipe.kpipe_ring_read(ring, 3)
    set ring to drained.ring
    expect ring.head to be 3
    expect ring.tail to be 3
    expect SimKpipe.kpipe_ring_count(ring) to be 0

    set wrapped to SimKpipe.kpipe_ring_write(ring, [4, 5, 6])
    expect wrapped.ok to be yes
    set ring to wrapped.ring
    expect ring.head to be 3
    expect ring.tail to be 2
    expect SimKpipe.kpipe_ring_count(ring) to be 3
    expect SimKpipe.kpipe_ring_to_list(ring) to be [4, 5, 6]
    expect ring.write_wraps to be 1

    set read1 to SimKpipe.kpipe_ring_read(ring, 2)
    expect read1.data to be [4, 5]
    set ring to read1.ring
    expect ring.head to be 1
    expect ring.read_wraps to be 1
    expect SimKpipe.kpipe_ring_to_list(ring) to be [6]
end

test "kpipe-ringbuf: ring partial and full writes preserve existing bytes"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set full to SimKpipe.kpipe_ring_write(ring, [1, 2, 3, 4])
    expect full.ok to be yes
    set ring to full.ring
    expect SimKpipe.kpipe_ring_is_full(ring) to be yes

    set overflow to SimKpipe.kpipe_ring_write(ring, [5, 6])
    expect overflow.ok to be no
    expect overflow.written to be 0
    expect overflow.remaining to be 2
    expect overflow.reason to be "full"
    expect overflow.ring.full_count to be 1
    set ring to overflow.ring
    expect SimKpipe.kpipe_ring_to_list(ring) to be [1, 2, 3, 4]
    expect ring.bytes_written to be 4
    expect ring.writes to be 1

    set drained to SimKpipe.kpipe_ring_read(ring, 3)
    set ring to drained.ring
    set partial to SimKpipe.kpipe_ring_write(ring, [7, 8, 9, 10])
    expect partial.ok to be yes
    expect partial.written to be 3
    expect partial.remaining to be 1
    expect partial.reason to be "partial"
    expect partial.ring.full_count to be 2
    set ring to partial.ring
    expect ring.high_water to be 4
    expect SimKpipe.kpipe_ring_to_list(ring) to be [4, 7, 8, 9]
end

test "kpipe-ringbuf: ring rejects non-byte data without mutating state"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set high to SimKpipe.kpipe_ring_write(ring, [1, 256])
    expect high.ok to be no
    expect high.written to be 0
    expect high.reason to be "bad_byte"
    expect high.ring.count to be 0
    expect high.ring.bytes_written to be 0
    set negative to SimKpipe.kpipe_ring_write(ring, [-1])
    expect negative.ok to be no
    expect negative.reason to be "bad_byte"
    expect negative.ring.count to be 0
end

test "kpipe-ringbuf: ring byte helpers and clearing"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set wrote to SimKpipe.kpipe_ring_write_byte(ring, 7)
    expect wrote.ok to be yes
    expect wrote.written to be 1
    set read to SimKpipe.kpipe_ring_read_byte(wrote.ring)
    expect read.ok to be yes
    expect read.byte to be 7
    expect SimKpipe.kpipe_ring_count(read.ring) to be 0
    set missing to SimKpipe.kpipe_ring_read_byte(read.ring)
    expect missing.ok to be no
    expect missing.byte to be nothing
    expect missing.reason to be "empty"

    set filled to SimKpipe.kpipe_ring_write(read.ring, [1, 2, 3])
    expect filled.ring.high_water to be 3
    set cleared to SimKpipe.kpipe_ring_clear(filled.ring)
    expect SimKpipe.kpipe_ring_count(cleared) to be 0
    expect cleared.head to be 0
    expect cleared.tail to be 0
    expect cleared.buffer to be [0, 0, 0, 0]
    expect cleared.high_water to be 3
    expect cleared.bytes_written to be 4
end

test "kpipe-ringbuf: anonymous pipe exposes read and write descriptors"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    expect pipe.kind to be "kpipe"
    expect SimKpipe.kpipe_capacity(pipe) to be 8
    expect pipe.read_fd to be 0
    expect pipe.write_fd to be 1
    expect SimKpipe.kpipe_read_open(pipe) to be yes
    expect SimKpipe.kpipe_write_open(pipe) to be yes
    expect SimKpipe.kpipe_is_closed(pipe) to be no
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect SimKpipe.kpipe_free(pipe) to be 8
    expect SimKpipe.kpipe_is_empty(pipe) to be yes
    expect SimKpipe.kpipe_is_full(pipe) to be no
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect SimKpipe.kpipe_make(3).capacity to be 3
    expect SimKpipe.kpipe_new(0).capacity to be KPIPE_DEFAULT_CAPACITY
end

test "kpipe-ringbuf: pipe write and read round trip bytes"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set written to SimKpipe.kpipe_write(pipe, [10, 20, 30])
    expect written.ok to be yes
    expect written.written to be 3
    expect written.remaining to be 0
    expect written.reason to be "ok"
    expect written.signal to be 0
    expect written.blocked to be no
    set pipe to written.pipe
    expect SimKpipe.kpipe_buffered(pipe) to be 3
    expect pipe.bytes_written to be 3
    expect pipe.writes to be 1
    expect pipe.atomic_writes to be 1
    set stats to SimKpipe.kpipe_stats(pipe)
    expect stats.buffered to be 3
    expect stats.atomic_writes to be 1
    expect stats.high_water to be 3

    set read1 to SimKpipe.kpipe_read(pipe, 2)
    expect read1.ok to be yes
    expect read1.data to be [10, 20]
    expect read1.count to be 2
    expect read1.remaining to be 1
    expect read1.eof to be no
    set pipe to read1.pipe
    expect pipe.reads to be 1
    expect pipe.bytes_read to be 2

    set read2 to SimKpipe.kpipe_read(pipe, 8)
    expect read2.data to be [30]
    expect read2.count to be 1
    expect read2.remaining to be 0
    set pipe to read2.pipe
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect pipe.bytes_read to be 3
end

test "kpipe-ringbuf: small writes are atomic and large writes can be partial"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    expect filled.ok to be yes
    set pipe to filled.pipe

    set blocked to SimKpipe.kpipe_write(pipe, [5])
    expect blocked.ok to be no
    expect blocked.written to be 0
    expect blocked.remaining to be 1
    expect blocked.reason to be "would_block"
    expect blocked.blocked to be yes
    expect blocked.pipe.blocked_writes to be 1
    expect blocked.pipe.buffer.count to be 4

    set again to SimKpipe.kpipe_write_nonblock(pipe, [5])
    expect again.ok to be no
    expect again.reason to be "would_block"

    set drained to SimKpipe.kpipe_read(pipe, 3)
    set pipe to drained.pipe
    set big to []
    set i to 0
    while i < KPIPE_BUF + 1
        set big to push(big, 9)
        set i to i + 1
    end
    set partial to SimKpipe.kpipe_write(pipe, big)
    expect partial.ok to be yes
    expect partial.written to be 3
    expect partial.remaining to be KPIPE_BUF + 1 - 3
    expect partial.pipe.partial_writes to be 1
end

test "kpipe-ringbuf: blocking read parks a waiter until a write delivers bytes"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set waiting to SimKpipe.kpipe_read_block(pipe, 2, 7)
    expect waiting.ok to be no
    expect waiting.blocked to be yes
    expect waiting.reason to be "would_block"
    expect waiting.tid to be 7
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 1
    expect pipe.blocked_reads to be 1
    expect SimKpipe.kpipe_completion_count(pipe) to be 0

    set written to SimKpipe.kpipe_write(pipe, [1, 2])
    expect written.ok to be yes
    set pipe to written.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect pipe.woken_readers to be 1
    expect SimKpipe.kpipe_completion_count(pipe) to be 1

    set taken to SimKpipe.kpipe_take_completion(pipe, 7)
    expect taken.ok to be yes
    expect taken.completion.tid to be 7
    expect taken.completion.kind to be READ_END
    expect taken.completion.data to be [1, 2]
    expect taken.completion.count to be 2
    expect taken.completion.eof to be no
    expect taken.pipe.bytes_read to be 2
    set missing to SimKpipe.kpipe_take_completion(taken.pipe, 7)
    expect missing.ok to be no
    expect missing.reason to be "no_result"
end

test "kpipe-ringbuf: blocked readers wake in FIFO order across writes"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set first to SimKpipe.kpipe_read_block(pipe, 2, 1)
    set second to SimKpipe.kpipe_read_block(first.pipe, 2, 2)
    expect SimKpipe.kpipe_read_waiters(second.pipe) to be 2
    set pipe to second.pipe

    set written to SimKpipe.kpipe_write(pipe, [1, 2, 3])
    set pipe to written.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be 2
    expect SimKpipe.kpipe_buffered(pipe) to be 0

    set more to SimKpipe.kpipe_write(pipe, [4])
    set pipe to more.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be 2
    expect SimKpipe.kpipe_buffered(pipe) to be 1

    set got1 to SimKpipe.kpipe_take_completion(pipe, 1)
    expect got1.completion.data to be [1, 2]
    set got2 to SimKpipe.kpipe_take_completion(got1.pipe, 2)
    expect got2.completion.data to be [3]
    expect got2.completion.count to be 1
end

test "kpipe-ringbuf: blocking write resumes when a read frees ring space"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set waiting to SimKpipe.kpipe_write_block(pipe, [9, 8], 5)
    expect waiting.ok to be no
    expect waiting.blocked to be yes
    expect waiting.tid to be 5
    expect waiting.remaining to be 2
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    expect pipe.blocked_writes to be 1

    set read1 to SimKpipe.kpipe_read(pipe, 2)
    expect read1.data to be [1, 2]
    set pipe to read1.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect pipe.woken_writers to be 1
    expect SimKpipe.kpipe_completion_count(pipe) to be 1
    expect SimKpipe.kpipe_buffered(pipe) to be 4

    set taken to SimKpipe.kpipe_take_completion(pipe, 5)
    expect taken.ok to be yes
    expect taken.completion.kind to be WRITE_END
    expect taken.completion.written to be 2
    expect taken.completion.remaining to be 0
    set drain to SimKpipe.kpipe_read(taken.pipe, 4)
    expect drain.data to be [3, 4, 9, 8]
end

test "kpipe-ringbuf: closing the write end drains buffered data then reports eof"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set written to SimKpipe.kpipe_write(pipe, [5, 6])
    set closed to SimKpipe.kpipe_close_write(written.pipe)
    expect closed.ok to be yes
    expect closed.endpoint to be WRITE_END
    expect SimKpipe.kpipe_write_open(closed.pipe) to be no
    expect SimKpipe.kpipe_is_closed(closed.pipe) to be no

    set read1 to SimKpipe.kpipe_read(closed.pipe, 1)
    expect read1.ok to be yes
    expect read1.data to be [5]
    expect read1.eof to be no
    set read2 to SimKpipe.kpipe_read(read1.pipe, 4)
    expect read2.data to be [6]
    expect read2.eof to be no
    set eof to SimKpipe.kpipe_read(read2.pipe, 4)
    expect eof.ok to be yes
    expect eof.data to be []
    expect eof.eof to be yes
    expect eof.reason to be "eof"
    expect eof.pipe.eofs to be 1
    set again to SimKpipe.kpipe_read(eof.pipe, 4)
    expect again.eof to be yes
    expect again.pipe.eofs to be 2
end

test "kpipe-ringbuf: closing write end wakes parked readers with eof"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set waiting to SimKpipe.kpipe_read_block(pipe, 3, 11)
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 1
    set closed to SimKpipe.kpipe_close_write(pipe)
    expect closed.ok to be yes
    set pipe to closed.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be 1
    set taken to SimKpipe.kpipe_take_completion(pipe, 11)
    expect taken.ok to be yes
    expect taken.completion.kind to be READ_END
    expect taken.completion.eof to be yes
    expect taken.completion.reason to be "eof"
    expect taken.completion.data to be []
end

test "kpipe-ringbuf: closing the read end raises SIGPIPE on writes"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set written to SimKpipe.kpipe_write(pipe, [1, 2])
    set closed to SimKpipe.kpipe_close_read(written.pipe)
    expect closed.ok to be yes
    expect closed.endpoint to be READ_END
    expect SimKpipe.kpipe_read_open(closed.pipe) to be no

    set broken to SimKpipe.kpipe_write(closed.pipe, [3])
    expect broken.ok to be no
    expect broken.written to be 0
    expect broken.reason to be "broken_pipe"
    expect broken.signal to be SIGPIPE
    expect broken.pipe.epipes to be 1
    expect broken.pipe.sigpipe_pending to be 1

    set read_bad to SimKpipe.kpipe_read(closed.pipe, 1)
    expect read_bad.ok to be no
    expect read_bad.reason to be "bad_fd"

    set write_closed to SimKpipe.kpipe_close_write(closed.pipe)
    expect write_closed.ok to be yes
    expect write_closed.pipe.closed to be yes
    set after to SimKpipe.kpipe_write(write_closed.pipe, [4])
    expect after.ok to be no
    expect after.reason to be "bad_fd"
    set read_after to SimKpipe.kpipe_read(write_closed.pipe, 1)
    expect read_after.ok to be no
    expect read_after.reason to be "bad_fd"

    set again to SimKpipe.kpipe_close_read(write_closed.pipe)
    expect again.ok to be no
    expect again.reason to be "already_closed"
end

test "kpipe-ringbuf: closing the read end wakes parked writers with broken pipe"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set waiting to SimKpipe.kpipe_write_block(filled.pipe, [5], 9)
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    set closed to SimKpipe.kpipe_close_read(pipe)
    set pipe to closed.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect pipe.epipes to be 1
    expect pipe.sigpipe_pending to be 1
    set taken to SimKpipe.kpipe_take_completion(pipe, 9)
    expect taken.ok to be yes
    expect taken.completion.kind to be WRITE_END
    expect taken.completion.ok to be no
    expect taken.completion.reason to be "broken_pipe"
    expect taken.completion.signal to be SIGPIPE
end

test "kpipe-ringbuf: pipe table allocates descriptor pairs and rejects overflow"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    expect SimKpipe.kpipe_table_count(table) to be 0
    expect table.next_fd to be 0
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    expect opened.read_fd to be 0
    expect opened.write_fd to be 1
    expect opened.reason to be "ok"
    set table to opened.table
    expect SimKpipe.kpipe_table_count(table) to be 1
    expect table.created to be 1
    expect table.next_fd to be 2

    set read_end to SimKpipe.kpipe_table_lookup(table, 0)
    expect read_end.ok to be yes
    expect read_end.endpoint to be READ_END
    expect read_end.index to be 0
    set write_end to SimKpipe.kpipe_table_lookup(table, 1)
    expect write_end.ok to be yes
    expect write_end.endpoint to be WRITE_END
    expect SimKpipe.kpipe_table_lookup(table, 99).reason to be "bad_fd"

    set second to SimKpipe.kpipe_table_open(table, 4)
    expect second.ok to be yes
    expect second.read_fd to be 2
    expect second.write_fd to be 3
    set full to SimKpipe.kpipe_table_open(second.table, 4)
    expect full.ok to be no
    expect full.reason to be "table_full"
    expect full.read_fd to be KPIPE_FD_INVALID
    set stats to SimKpipe.kpipe_table_stats(second.table)
    expect stats.pipes to be 2
    expect stats.created to be 2
    expect stats.next_fd to be 4
end

test "kpipe-ringbuf: pipe table routes reads writes and end closures"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(4)
    set opened to SimKpipe.kpipe_table_open(table, 8)
    set table to opened.table

    set written to SimKpipe.kpipe_table_write(table, opened.write_fd, [1, 2, 3])
    expect written.ok to be yes
    expect written.written to be 3
    expect written.signal to be 0
    set table to written.table
    set read1 to SimKpipe.kpipe_table_read(table, opened.read_fd, 2)
    expect read1.ok to be yes
    expect read1.data to be [1, 2]
    expect read1.eof to be no
    set table to read1.table

    set wrong_write to SimKpipe.kpipe_table_write(table, opened.read_fd, [4])
    expect wrong_write.ok to be no
    expect wrong_write.reason to be "wrong_end"
    set wrong_read to SimKpipe.kpipe_table_read(table, opened.write_fd, 1)
    expect wrong_read.ok to be no
    expect wrong_read.reason to be "wrong_end"
    set bad to SimKpipe.kpipe_table_write(table, 99, [4])
    expect bad.ok to be no
    expect bad.reason to be "bad_fd"

    set closed_read to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect closed_read.ok to be yes
    expect closed_read.endpoint to be READ_END
    expect closed_read.closed_now to be no
    set table to closed_read.table
    expect SimKpipe.kpipe_table_lookup(table, opened.read_fd).reason to be "bad_fd"

    set broken to SimKpipe.kpipe_table_write(table, opened.write_fd, [5])
    expect broken.ok to be no
    expect broken.reason to be "broken_pipe"
    expect broken.signal to be SIGPIPE
    set table to broken.table
    expect SimKpipe.kpipe_table_stats(table).sigpipes to be 1

    set closed_write to SimKpipe.kpipe_table_close(table, opened.write_fd)
    expect closed_write.ok to be yes
    expect closed_write.endpoint to be WRITE_END
    expect closed_write.closed_now to be yes
    set table to closed_write.table
    expect SimKpipe.kpipe_table_stats(table).closed to be 1
    expect SimKpipe.kpipe_table_close(table, opened.write_fd).reason to be "bad_fd"
end

test "kpipe-ringbuf: pipe table blocking read and write completions flow through fds"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set waiting to SimKpipe.kpipe_table_read_block(table, opened.read_fd, 2, 3)
    expect waiting.blocked to be yes
    expect SimKpipe.kpipe_read_waiters(waiting.pipe) to be 1
    set table to waiting.table
    set written to SimKpipe.kpipe_table_write(table, opened.write_fd, [7, 8])
    set table to written.table
    set taken to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 3)
    expect taken.ok to be yes
    expect taken.completion.data to be [7, 8]
    set table to taken.table

    set filled to SimKpipe.kpipe_table_write(table, opened.write_fd, [1, 2, 3, 4])
    set table to filled.table
    set blocked_write to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [5], 4)
    expect blocked_write.blocked to be yes
    expect SimKpipe.kpipe_write_waiters(blocked_write.pipe) to be 1
    set table to blocked_write.table
    set drained to SimKpipe.kpipe_table_read(table, opened.read_fd, 2)
    set table to drained.table
    set writer_done to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 4)
    expect writer_done.ok to be yes
    expect writer_done.completion.kind to be WRITE_END
    expect writer_done.completion.written to be 1
end

test "kpipe-ringbuf: long stream through a small ring preserves bytes across wraps"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(7)
    set i to 0
    while i < 50
        set expected to i mod 256
        set written to SimKpipe.kpipe_write(pipe, [expected])
        expect written.ok to be yes
        expect written.written to be 1
        set pipe to written.pipe
        set read to SimKpipe.kpipe_read(pipe, 1)
        expect read.ok to be yes
        expect read.count to be 1
        expect read.data[0] to be expected
        set pipe to read.pipe
        set i to i + 1
    end
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect pipe.bytes_written to be 50
    expect pipe.bytes_read to be 50
    expect pipe.writes to be 50
    expect pipe.reads to be 50
    expect pipe.buffer.write_wraps > 0 to be yes
    expect pipe.buffer.read_wraps > 0 to be yes
end

test "kpipe-ringbuf: pipe rejects non-byte payloads without mutating state"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set high to SimKpipe.kpipe_write(pipe, [1, 256])
    expect high.ok to be no
    expect high.reason to be "bad_byte"
    expect high.pipe.buffer.count to be 0
    expect high.pipe.bytes_written to be 0
    set negative to SimKpipe.kpipe_write(pipe, [-1])
    expect negative.ok to be no
    expect negative.reason to be "bad_byte"
    expect negative.pipe.buffer.count to be 0
end

test "kpipe-ringbuf: capacity rejects non-integers and caps huge requests"
    import SimKpipe
    expect SimKpipe.kpipe_ring_new(2.5).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_new(nothing).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_new("8").capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_new(1000000000).capacity to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kpipe_new(2.5).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_new(nothing).capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_new(1000000000).capacity to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kpipe_table_new(1000000000).capacity to be KPIPE_MAX_PIPES
    expect SimKpipe.kpipe_table_new(2.5).capacity to be KPIPE_DEFAULT_TABLE_CAPACITY
    expect SimKpipe.kpipe_table_new(nothing).capacity to be KPIPE_DEFAULT_TABLE_CAPACITY
end

test "kpipe-ringbuf: payload validation rejects non-lists and non-integer bytes"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set nilwrite to SimKpipe.kpipe_ring_write(ring, nothing)
    expect nilwrite.ok to be no
    expect nilwrite.reason to be "bad_data"
    expect nilwrite.remaining to be 0
    expect nilwrite.ring.count to be 0
    set textwrite to SimKpipe.kpipe_ring_write(ring, "abc")
    expect textwrite.ok to be no
    expect textwrite.reason to be "bad_data"
    set fracwrite to SimKpipe.kpipe_ring_write(ring, [1.5])
    expect fracwrite.ok to be no
    expect fracwrite.reason to be "bad_byte"
    expect fracwrite.ring.count to be 0
    expect fracwrite.ring.bytes_written to be 0

    set pipe to SimKpipe.kpipe_new(4)
    set badwrite to SimKpipe.kpipe_write(pipe, nothing)
    expect badwrite.ok to be no
    expect badwrite.reason to be "bad_data"
    expect badwrite.written to be 0
    expect badwrite.pipe.buffer.count to be 0
    set badbytes to SimKpipe.kpipe_write(pipe, [1, 2.5])
    expect badbytes.ok to be no
    expect badbytes.reason to be "bad_byte"
    expect badbytes.pipe.buffer.count to be 0
end

test "kpipe-ringbuf: read and peek counts are sanitized to integers"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3])
    set ring to written.ring
    set frac to SimKpipe.kpipe_ring_read(ring, 1.5)
    expect frac.ok to be no
    expect frac.reason to be "bad_count"
    expect frac.count to be 0
    expect frac.remaining to be 3
    expect SimKpipe.kpipe_ring_count(frac.ring) to be 3
    set nilread to SimKpipe.kpipe_ring_read(frac.ring, nothing)
    expect nilread.ok to be no
    expect nilread.reason to be "bad_count"
    expect nilread.count to be 0
    expect SimKpipe.kpipe_ring_count(nilread.ring) to be 3
    set peeked to SimKpipe.kpipe_ring_peek(nilread.ring, 2.5)
    expect peeked.ok to be no
    expect peeked.reason to be "bad_count"
    expect peeked.count to be 0
    expect peeked.data to be []

    set pipe to SimKpipe.kpipe_new(4)
    set wrote to SimKpipe.kpipe_write(pipe, [4, 5])
    set piperead to SimKpipe.kpipe_read(wrote.pipe, 1.5)
    expect piperead.ok to be no
    expect piperead.reason to be "bad_count"
    expect piperead.count to be 0
    expect piperead.remaining to be 2
    expect SimKpipe.kpipe_buffered(piperead.pipe) to be 2
end

test "kpipe-ringbuf: waiter and completion queues are bounded"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set i to 0
    while i < KPIPE_MAX_WAITERS
        set waiting to SimKpipe.kpipe_read_block(pipe, 1, i)
        expect waiting.blocked to be yes
        set pipe to waiting.pipe
        set i to i + 1
    end
    expect SimKpipe.kpipe_read_waiters(pipe) to be KPIPE_MAX_WAITERS
    set over to SimKpipe.kpipe_read_block(pipe, 1, 9999)
    expect over.ok to be no
    expect over.blocked to be no
    expect over.reason to be "resource_limit"
    expect SimKpipe.kpipe_read_waiters(over.pipe) to be KPIPE_MAX_WAITERS
    expect over.pipe.blocked_reads to be KPIPE_MAX_WAITERS

    set wpipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(wpipe, [1, 2, 3, 4])
    set wpipe to filled.pipe
    set j to 0
    while j < KPIPE_MAX_WAITERS
        set blocked to SimKpipe.kpipe_write_block(wpipe, [7], 20000 + j)
        expect blocked.blocked to be yes
        set wpipe to blocked.pipe
        set j to j + 1
    end
    expect SimKpipe.kpipe_write_waiters(wpipe) to be KPIPE_MAX_WAITERS
    set wover to SimKpipe.kpipe_write_block(wpipe, [7], 99999)
    expect wover.ok to be no
    expect wover.blocked to be no
    expect wover.reason to be "resource_limit"
    expect SimKpipe.kpipe_write_waiters(wover.pipe) to be KPIPE_MAX_WAITERS

    set pipe to over.pipe
    set c to 0
    while c < KPIPE_MAX_COMPLETIONS + 3
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: 30000 + c,
            kind: READ_END,
            ok: yes,
            data: [],
            count: 0,
            remaining: 0,
            eof: no,
            reason: "ok"
        })
        set c to c + 1
    end
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS
    expect pipe.completions_dropped to be 3
end

test "kpipe-ringbuf: table reclaims closed pipes and recycles descriptors"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(1)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    set table to opened.table
    set read_closed to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect read_closed.pipe.closed to be no
    set table to read_closed.table
    expect SimKpipe.kpipe_table_count(table) to be 1
    set write_closed to SimKpipe.kpipe_table_close(table, opened.write_fd)
    expect write_closed.closed_now to be yes
    set table to write_closed.table
    expect SimKpipe.kpipe_table_count(table) to be 0
    expect SimKpipe.kpipe_table_stats(table).closed to be 1
    set reopened to SimKpipe.kpipe_table_open(table, 4)
    expect reopened.ok to be yes
    expect reopened.read_fd to be opened.read_fd
    expect reopened.write_fd to be opened.write_fd
    set table to reopened.table
    expect SimKpipe.kpipe_table_count(table) to be 1
    expect table.next_fd to be 2

    set exhausted to SimKpipe.kpipe_table_new(1)
    set exhausted.next_fd to KPIPE_FD_MAX
    set denied to SimKpipe.kpipe_table_open(exhausted, 4)
    expect denied.ok to be no
    expect denied.reason to be "fd_exhausted"
    expect SimKpipe.kpipe_table_count(denied.table) to be 0
end

test "kpipe-ringbuf: zero-progress large writes do not count as partial"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set big to []
    set i to 0
    while i < KPIPE_BUF + 1
        set big to push(big, 9)
        set i to i + 1
    end
    set blocked to SimKpipe.kpipe_write(pipe, big)
    expect blocked.ok to be no
    expect blocked.written to be 0
    expect blocked.remaining to be KPIPE_BUF + 1
    expect blocked.reason to be "would_block"
    expect blocked.pipe.partial_writes to be 0
    expect blocked.pipe.blocked_writes to be 1
end

test "kpipe-ringbuf: read remaining reflects writers serviced during the call"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set waiting to SimKpipe.kpipe_write_block(pipe, [9], 5)
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    set read to SimKpipe.kpipe_read(pipe, 2)
    expect read.data to be [1, 2]
    expect read.remaining to be 3
    expect SimKpipe.kpipe_buffered(read.pipe) to be 3
    expect SimKpipe.kpipe_write_waiters(read.pipe) to be 0
end

test "kpipe-ringbuf: zero-length reader completions do not count as reads"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set written to SimKpipe.kpipe_write(pipe, [1, 2])
    set pipe to written.pipe
    set pipe.read_waiters to [{tid: 77, count: 0}]
    set before to pipe.reads
    set pipe to SimKpipe.kpipe_service_readers(pipe)
    expect pipe.reads to be before
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be 1
    expect SimKpipe.kpipe_buffered(pipe) to be 2
end

test "kpipe-ringbuf: bad payloads are rejected before endpoint state on writes"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set closed to SimKpipe.kpipe_close_write(pipe)
    set pipe to closed.pipe
    set bad to SimKpipe.kpipe_write(pipe, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_data"
    expect bad.written to be 0
    set bad2 to SimKpipe.kpipe_write(pipe, [1.5])
    expect bad2.ok to be no
    expect bad2.reason to be "bad_byte"
    expect bad2.signal to be 0
    set closed_read to SimKpipe.kpipe_new(4)
    set closed_read.read_open to no
    set bad3 to SimKpipe.kpipe_write(closed_read, [1.5])
    expect bad3.ok to be no
    expect bad3.reason to be "bad_byte"
    expect bad3.signal to be 0
    expect closed_read.sigpipe_pending to be 0
    set broken to SimKpipe.kpipe_write(closed_read, [1])
    expect broken.ok to be no
    expect broken.reason to be "broken_pipe"
    expect broken.signal to be SIGPIPE
    expect broken.pipe.sigpipe_pending to be 1
end

test "kpipe-ringbuf: table write paths validate bad payloads and wrong-end blocks"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table

    set bad to SimKpipe.kpipe_table_write(table, opened.write_fd, nothing)
    expect bad.ok to be no
    expect bad.reason to be "bad_data"
    expect bad.written to be 0
    set table to bad.table

    set badb to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [300], 9)
    expect badb.ok to be no
    expect badb.reason to be "bad_byte"
    expect badb.blocked to be no
    set table to badb.table

    set wrong to SimKpipe.kpipe_table_write_block(table, opened.read_fd, [1], 9)
    expect wrong.ok to be no
    expect wrong.reason to be "wrong_end"
    set wrongr to SimKpipe.kpipe_table_read_block(table, opened.write_fd, 1, 9)
    expect wrongr.ok to be no
    expect wrongr.reason to be "wrong_end"
end

test "kpipe-ringbuf: empty payload and negative or nil counts are safe"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set empty to SimKpipe.kpipe_ring_write(ring, [])
    expect empty.ok to be yes
    expect empty.written to be 0
    expect empty.reason to be "ok"
    expect SimKpipe.kpipe_ring_count(empty.ring) to be 0

    set pipe to SimKpipe.kpipe_new(4)
    set wrote to SimKpipe.kpipe_write(pipe, [])
    expect wrote.ok to be yes
    expect wrote.written to be 0
    expect wrote.reason to be "ok"
    set pipe to wrote.pipe
    set neg to SimKpipe.kpipe_read(pipe, -5)
    expect neg.ok to be no
    expect neg.count to be 0
    expect neg.reason to be "bad_count"
    set nblock to SimKpipe.kpipe_read_block(neg.pipe, nothing, 77)
    expect nblock.ok to be no
    expect nblock.count to be 0
    expect nblock.reason to be "bad_count"
    expect nblock.blocked to be no
end

test "kpipe-ringbuf: take completion and double-close on missing fds are clean errors"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set missing to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 999)
    expect missing.ok to be no
    expect missing.reason to be "no_result"
    set table to missing.table
    set badfd to SimKpipe.kpipe_table_take_completion(table, 99, 1)
    expect badfd.ok to be no
    expect badfd.reason to be "bad_fd"

    set c1 to SimKpipe.kpipe_table_close(table, opened.read_fd)
    set table to c1.table
    set c2 to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect c2.ok to be no
    expect c2.reason to be "bad_fd"
end

test "kpipe-ringbuf: blocking writes in the capacity-plus-one to KPIPE_BUF band make progress"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [10, 11, 12, 13])
    set pipe to filled.pipe
    set waiting to SimKpipe.kpipe_write_block(pipe, [1, 2, 3, 4, 5], 21)
    expect waiting.blocked to be yes
    expect waiting.remaining to be 5
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1

    set read1 to SimKpipe.kpipe_read(pipe, 4)
    expect read1.data to be [10, 11, 12, 13]
    set pipe to read1.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    expect SimKpipe.kpipe_buffered(pipe) to be 4

    set read2 to SimKpipe.kpipe_read(pipe, 4)
    expect read2.data to be [1, 2, 3, 4]
    set pipe to read2.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect SimKpipe.kpipe_buffered(pipe) to be 1
    set taken to SimKpipe.kpipe_take_completion(pipe, 21)
    expect taken.ok to be yes
    expect taken.completion.written to be 5
    expect taken.completion.remaining to be 0
    set tail to SimKpipe.kpipe_read(taken.pipe, 4)
    expect tail.data to be [5]

    set band to SimKpipe.kpipe_new(512)
    set fill to SimKpipe.kpipe_write(band, SimKpipe.kp_zero_list(512))
    set band to fill.pipe
    set big to SimKpipe.kp_zero_list(KPIPE_BUF)
    set queued to SimKpipe.kpipe_write_block(band, big, 22)
    expect queued.blocked to be yes
    expect queued.remaining to be KPIPE_BUF
    set band to queued.pipe
    set guard to 0
    while SimKpipe.kpipe_write_waiters(band) > 0 and guard < 16
        set drain to SimKpipe.kpipe_read(band, 512)
        expect drain.ok to be yes
        set band to drain.pipe
        set guard to guard + 1
    end
    expect SimKpipe.kpipe_write_waiters(band) to be 0
    set done to SimKpipe.kpipe_take_completion(band, 22)
    expect done.ok to be yes
    expect done.completion.written to be KPIPE_BUF
    expect done.completion.remaining to be 0
end

test "kpipe-ringbuf: full-capacity ring writes batch slots without losing order"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(KPIPE_MAX_CAPACITY)
    set data to []
    set i to 0
    while i < KPIPE_MAX_CAPACITY
        set data to push(data, i mod 256)
        set i to i + 1
    end
    expect ring.buffer to be []
    expect ring.chunked to be yes
    set written to SimKpipe.kpipe_ring_write(ring, data)
    expect written.ok to be yes
    expect written.written to be KPIPE_MAX_CAPACITY
    expect written.remaining to be 0
    expect SimKpipe.kpipe_ring_count(written.ring) to be KPIPE_MAX_CAPACITY
    set peeked to SimKpipe.kpipe_ring_peek(written.ring, 4)
    expect peeked.data to be [0, 1, 2, 3]
    set read to SimKpipe.kpipe_ring_read(written.ring, KPIPE_MAX_CAPACITY)
    expect read.ok to be yes
    expect read.count to be KPIPE_MAX_CAPACITY
    expect read.data[0] to be 0
    expect read.data[KPIPE_MAX_CAPACITY - 1] to be 255
    expect SimKpipe.kpipe_ring_count(read.ring) to be 0

    set wrap_ring to read.ring
    set part65000 to take(data, 65000)
    set w65000 to SimKpipe.kpipe_ring_write(wrap_ring, part65000)
    expect w65000.ok to be yes
    expect w65000.written to be 65000
    set wrap_ring to w65000.ring
    set r5000 to SimKpipe.kpipe_ring_read(wrap_ring, 5000)
    expect r5000.count to be 5000
    set wrap_ring to r5000.ring
    set part5000 to take(data, 5000)
    set w5000 to SimKpipe.kpipe_ring_write(wrap_ring, part5000)
    expect w5000.ok to be yes
    expect w5000.written to be 5000
    set wrap_ring to w5000.ring
    expect wrap_ring.count to be 65000
    expect wrap_ring.head to be 5000
    expect wrap_ring.tail to be 4464
    set final to SimKpipe.kpipe_ring_read(wrap_ring, 65000)
    expect final.ok to be yes
    expect final.count to be 65000
    expect final.data[0] to be 5000 mod 256
    expect final.data[59999] to be 64999 mod 256
    expect final.data[60000] to be 0
    expect final.data[64999] to be 4999 mod 256
    set cleared to SimKpipe.kpipe_ring_clear(final.ring)
    expect cleared.buffer to be []
    expect SimKpipe.kpipe_ring_count(cleared) to be 0
end

test "kpipe-ringbuf: writes validate only bytes eligible for acceptance and reject bad eligible bytes atomically"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set first to SimKpipe.kpipe_ring_write(ring, [1, 2])
    set ring to first.ring
    set second to SimKpipe.kpipe_ring_write(ring, [3, 4, 300, 9])
    expect second.ok to be yes
    expect second.written to be 2
    expect second.remaining to be 2
    expect second.reason to be "partial"
    expect SimKpipe.kpipe_ring_to_list(second.ring) to be [1, 2, 3, 4]
    set bad_eligible to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [1, 2, 300])
    expect bad_eligible.ok to be no
    expect bad_eligible.written to be 0
    expect bad_eligible.reason to be "bad_byte"
    expect SimKpipe.kpipe_ring_count(bad_eligible.ring) to be 0

    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2])
    set pipe to filled.pipe
    set partial to SimKpipe.kpipe_write(pipe, [3, 4, 300, 9, 10])
    expect partial.ok to be yes
    expect partial.written to be 2
    expect partial.remaining to be 3
    expect partial.reason to be "partial"
    expect partial.pipe.buffer.count to be 4

    set fullpipe to SimKpipe.kpipe_new(1)
    set fullfill to SimKpipe.kpipe_write(fullpipe, [1])
    set fullbad to SimKpipe.kpipe_write(fullfill.pipe, [2, 999])
    expect fullbad.ok to be no
    expect fullbad.reason to be "would_block"
    expect fullbad.written to be 0
    expect fullbad.blocked to be yes
    expect fullbad.pipe.buffer.count to be 1

    set atomic to SimKpipe.kpipe_new(4)
    set atomic_bad to SimKpipe.kpipe_write(atomic, [1, 2, 300])
    expect atomic_bad.ok to be no
    expect atomic_bad.reason to be "bad_byte"
    expect atomic_bad.written to be 0
    expect atomic_bad.pipe.buffer.count to be 0

    set eligible_bad to SimKpipe.kpipe_new(4)
    set eb_fill to SimKpipe.kpipe_write(eligible_bad, [1, 2])
    set eb_bad to SimKpipe.kpipe_write(eb_fill.pipe, [3, 300, 9, 10, 11])
    expect eb_bad.ok to be no
    expect eb_bad.reason to be "bad_byte"
    expect eb_bad.written to be 0
    expect eb_bad.pipe.buffer.count to be 2

    set bad to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [1, 256, 3])
    expect bad.ok to be no
    expect bad.reason to be "bad_byte"
    expect bad.written to be 0
end

test "kpipe-ringbuf: completion overflow backpressures readers instead of dropping results"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set c to 0
    while c < KPIPE_MAX_COMPLETIONS
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: 1000 + c,
            kind: READ_END,
            ok: yes,
            data: [],
            count: 0,
            remaining: 0,
            eof: no,
            reason: "ok"
        })
        set c to c + 1
    end
    set waiting to SimKpipe.kpipe_read_block(pipe, 2, 55)
    expect waiting.blocked to be yes
    set pipe to waiting.pipe
    set written to SimKpipe.kpipe_write(pipe, [1, 2])
    set pipe to written.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 1
    expect SimKpipe.kpipe_buffered(pipe) to be 2
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS
    expect pipe.completions_dropped to be 0

    set taken to SimKpipe.kpipe_take_completion(pipe, 1000)
    expect taken.ok to be yes
    set pipe to taken.pipe
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS
    set got to SimKpipe.kpipe_take_completion(pipe, 55)
    expect got.ok to be yes
    expect got.completion.data to be [1, 2]
end

test "kpipe-ringbuf: completion overflow backpressures writers instead of losing wakeups"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set c to 0
    while c < KPIPE_MAX_COMPLETIONS
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: 2000 + c,
            kind: WRITE_END,
            ok: yes,
            written: 0,
            remaining: 0,
            reason: "ok",
            signal: 0
        })
        set c to c + 1
    end
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set waiting to SimKpipe.kpipe_write_block(pipe, [9], 77)
    expect waiting.blocked to be yes
    set pipe to waiting.pipe
    set read1 to SimKpipe.kpipe_read(pipe, 2)
    expect read1.data to be [1, 2]
    set pipe to read1.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    expect SimKpipe.kpipe_buffered(pipe) to be 2
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS

    set taken to SimKpipe.kpipe_take_completion(pipe, 2000)
    expect taken.ok to be yes
    set pipe to taken.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect SimKpipe.kpipe_buffered(pipe) to be 3
    set got to SimKpipe.kpipe_take_completion(pipe, 77)
    expect got.ok to be yes
    expect got.completion.written to be 1
    expect got.completion.remaining to be 0
end

test "kpipe-ringbuf: completion queue rejects new entries without evicting old results"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set c to 0
    while c < KPIPE_MAX_COMPLETIONS
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: 3000 + c,
            kind: READ_END,
            ok: yes,
            data: [],
            count: 0,
            remaining: 0,
            eof: no,
            reason: "ok"
        })
        set c to c + 1
    end
    set pipe to SimKpipe.kpipe_add_completion(pipe, {
        tid: 9999,
        kind: READ_END,
        ok: yes,
        data: [],
        count: 0,
        remaining: 0,
        eof: no,
        reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS
    expect pipe.completions_dropped to be 1
    set oldest to SimKpipe.kpipe_take_completion(pipe, 3000)
    expect oldest.ok to be yes
    expect SimKpipe.kpipe_take_completion(oldest.pipe, 9999).ok to be no
end

test "kpipe-ringbuf: descriptor allocation never advances next_fd out of range"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set table.next_fd to KPIPE_FD_MAX - 1
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    expect opened.read_fd to be KPIPE_FD_MAX - 1
    expect opened.write_fd to be KPIPE_FD_MAX
    expect opened.table.next_fd to be KPIPE_FD_MAX

    set one to SimKpipe.kpipe_table_new(2)
    set one.next_fd to KPIPE_FD_MAX
    set one.free_fds to [7]
    set denied to SimKpipe.kpipe_table_open(one, 4)
    expect denied.ok to be no
    expect denied.reason to be "fd_exhausted"
end


test "kpipe-ringbuf: chunked rings preserve order across wrap and short final chunks"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(KPIPE_BUF + 1)
    set first to []
    set i to 0
    while i < 3000
        set first to push(first, i mod 256)
        set i to i + 1
    end
    set written to SimKpipe.kpipe_ring_write(ring, first)
    expect written.ok to be yes
    expect written.written to be 3000
    set drained to SimKpipe.kpipe_ring_read(written.ring, 2500)
    expect drained.data[0] to be 0
    expect drained.data[2499] to be 2499 mod 256
    set ring to drained.ring
    set second to []
    set j to 0
    while j < 3000
        set second to push(second, j mod 256)
        set j to j + 1
    end
    set wrapped to SimKpipe.kpipe_ring_write(ring, second)
    expect wrapped.ok to be yes
    expect wrapped.written to be 3000
    expect SimKpipe.kpipe_ring_count(wrapped.ring) to be 3500
    set all to SimKpipe.kpipe_ring_read(wrapped.ring, 3500)
    expect all.count to be 3500
    expect all.data[0] to be 2500 mod 256
    expect all.data[499] to be 2999 mod 256
    expect all.data[500] to be 0
    expect all.data[3499] to be 2999 mod 256
    expect SimKpipe.kpipe_ring_count(all.ring) to be 0

    set cleared to SimKpipe.kpipe_ring_clear(wrapped.ring)
    expect SimKpipe.kpipe_ring_count(cleared) to be 0
    set after to SimKpipe.kpipe_ring_write(cleared, [9, 8, 7])
    expect after.ok to be yes
    expect SimKpipe.kpipe_ring_to_list(after.ring) to be [9, 8, 7]
end

test "kpipe-ringbuf: helper functions reject malformed and out-of-range inputs"
    import SimKpipe
    expect SimKpipe.kp_is_integer(3) to be yes
    expect SimKpipe.kp_is_integer(-3) to be yes
    expect SimKpipe.kp_is_integer(0.0) to be yes
    expect SimKpipe.kp_is_integer(-0.0) to be yes
    expect SimKpipe.kp_is_integer(1e308) to be no
    expect SimKpipe.kp_is_integer(1e20) to be no
    expect SimKpipe.kp_is_integer(3.5) to be no
    expect SimKpipe.kp_is_integer("3") to be no
    expect SimKpipe.kp_is_integer(nothing) to be no
    expect SimKpipe.kp_is_flag(yes) to be yes
    expect SimKpipe.kp_is_flag(no) to be yes
    expect SimKpipe.kp_is_flag(1) to be no
    expect SimKpipe.kp_valid_tid(0) to be yes
    expect SimKpipe.kp_valid_tid(-1) to be no
    expect SimKpipe.kp_clamp_positive(0, 7) to be 7
    expect SimKpipe.kp_clamp_positive(-2, 7) to be 7
    expect SimKpipe.kp_clamp_positive(5, 7) to be 5
    expect SimKpipe.kp_clamp_positive("bad", 7) to be 7
    expect SimKpipe.kp_clamp_capacity(999999999) to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kp_clamp_table_capacity(999999) to be KPIPE_MAX_PIPES
    expect SimKpipe.kp_data_len([1, 2]) to be 2
    expect SimKpipe.kp_data_len("bad") to be 0
    expect SimKpipe.kp_ensure_count(-4) to be 0
    expect SimKpipe.kp_ensure_count("bad") to be 0
    expect SimKpipe.kp_ensure_count(4) to be 4
    expect SimKpipe.kp_zero_list(-1) to be []
    expect SimKpipe.kp_zero_list(0) to be []
    expect SimKpipe.kp_zero_list(5) to be [0, 0, 0, 0, 0]
    expect SimKpipe.kp_zero_list(1e20) to be []
    expect SimKpipe.kp_zero_list(1e308) to be []
    expect SimKpipe.kp_zero_list(KPIPE_MAX_ZERO_LIST + 1) to be []
    set signed_zero to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [-0.0, 0.0, 1.0])
    expect signed_zero.ok to be yes
    expect signed_zero.ring.buffer to be [0, 0, 1, 0]
    set chunked_zero to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(5000), [-0.0, 0.0, 1.0])
    expect chunked_zero.ok to be yes
    expect chunked_zero.ring.buffer to be []
    expect chunked_zero.ring.chunks[0][0] to be 0
    expect chunked_zero.ring.chunks[0][1] to be 0
    expect chunked_zero.ring.chunks[0][2] to be 1
    expect SimKpipe.kp_list_set([1, 2], 1, 9) to be [1, 9]
    expect SimKpipe.kp_list_set([1, 2], 9, 9) to be [1, 2]
    expect SimKpipe.kp_list_set("bad", 0, 1) to be []
    expect SimKpipe.kp_list_remove_at([1, 2, 3], 1) to be [1, 3]
    expect SimKpipe.kp_list_remove_at([1], 5) to be [1]
    expect SimKpipe.kp_list_remove_at(nothing, 0) to be []
    expect SimKpipe.kp_list_slice_from([1, 2, 3], -2) to be [1, 2, 3]
    expect SimKpipe.kp_list_slice_from([1, 2, 3], 2) to be [3]
    expect SimKpipe.kp_list_slice_from([1, 2, 3], 10) to be []
    expect SimKpipe.kp_list_slice_from("bad", 0) to be []
    expect SimKpipe.kp_bytes_valid([0, 255]) to be yes
    expect SimKpipe.kp_bytes_valid([1, 256]) to be no
    expect SimKpipe.kp_bytes_valid([-1]) to be no
    expect SimKpipe.kp_bytes_valid([1, 2.5]) to be no
    expect SimKpipe.kp_bytes_valid("bad") to be no
    expect SimKpipe.kp_bytes_valid_prefix([1, 2, 300], 2) to be yes
    expect SimKpipe.kp_bytes_valid_prefix([1, 2, 300], 3) to be no
    expect SimKpipe.kp_bytes_valid_prefix([1, 2], 3) to be no
    expect SimKpipe.kp_bytes_valid_prefix([1, 2], -1) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 300], 1, 1) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 2], 0, 2) to be yes
    expect SimKpipe.kp_bytes_valid_range([1, 2], 1, -1) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 2], -1, 1) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 2], 3, 0) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 2], 2, 1) to be no
    expect SimKpipe.kp_bytes_valid_range([1, 2], 1, 2) to be no
    expect SimKpipe.kp_bytes_valid_range_clamped([1, 2], 1, 9) to be yes
    expect SimKpipe.kp_bytes_valid_range_clamped([1, 2, 300], 2, 9) to be no
end

test "kpipe-ringbuf: ring constructor accessors and write-at failures"
    import SimKpipe
    set huge to SimKpipe.kpipe_ring_new(999999999)
    expect huge.capacity to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kpipe_ring_capacity(huge) to be KPIPE_MAX_CAPACITY
    expect huge.chunked to be yes
    expect SimKpipe.kp_ring_slot_value(huge, 0) to be 0
    expect SimKpipe.kp_ring_slot_value(huge, KPIPE_BUF) to be 0
    set ring to SimKpipe.kpipe_ring_new(4)
    expect SimKpipe.kpipe_ring_capacity(ring) to be 4
    expect SimKpipe.kpipe_ring_free(ring) to be 4
    expect SimKpipe.kpipe_ring_is_empty(ring) to be yes
    expect SimKpipe.kp_ring_write_at(ring, "bad", 0).reason to be "bad_data"
    set past_end to SimKpipe.kp_ring_write_at(ring, [1, 2, 3], 99)
    expect past_end.ok to be yes
    expect past_end.written to be 0
    expect past_end.remaining to be 0
    expect SimKpipe.kpipe_ring_count(past_end.ring) to be 0
    set negative_start to SimKpipe.kp_ring_write_at(ring, [1, 2, 3], -2)
    expect negative_start.ok to be no
    expect negative_start.reason to be "bad_offset"
    expect negative_start.written to be 0
    expect SimKpipe.kpipe_ring_count(negative_start.ring) to be 0
    set fractional_start to SimKpipe.kp_ring_write_at(ring, [1, 2, 3], 1.5)
    expect fractional_start.ok to be no
    expect fractional_start.reason to be "bad_offset"
    expect SimKpipe.kpipe_ring_count(fractional_start.ring) to be 0
    set shifted to SimKpipe.kp_ring_write_at(ring, [1, 2, 3], 1)
    expect shifted.ok to be yes
    expect shifted.written to be 2
    expect SimKpipe.kp_ring_slot_value(shifted.ring, 1) to be 3
    set bad_byte to SimKpipe.kpipe_ring_write(ring, [1, 999])
    expect bad_byte.ok to be no
    expect bad_byte.reason to be "bad_byte"
    expect SimKpipe.kpipe_ring_count(bad_byte.ring) to be 0
    set bad_byte_write to SimKpipe.kpipe_ring_write_byte(ring, 300)
    expect bad_byte_write.ok to be no
    expect bad_byte_write.reason to be "bad_byte"
    expect SimKpipe.kpipe_ring_read_byte(ring).reason to be "empty"
end

test "kpipe-ringbuf: pipe accessors descriptor injection and stats failures"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new_with_fds(6, 11, 12)
    expect pipe.capacity to be 6
    expect pipe.read_fd to be 11
    expect pipe.write_fd to be 12
    expect SimKpipe.kpipe_capacity(pipe) to be 6
    expect SimKpipe.kpipe_buffered(pipe) to be 0
    expect SimKpipe.kpipe_free(pipe) to be 6
    expect SimKpipe.kpipe_is_empty(pipe) to be yes
    expect SimKpipe.kpipe_is_full(pipe) to be no
    expect SimKpipe.kpipe_read_open(pipe) to be yes
    expect SimKpipe.kpipe_write_open(pipe) to be yes
    expect SimKpipe.kpipe_is_closed(pipe) to be no
    expect SimKpipe.kpipe_read_waiters(pipe) to be 0
    expect SimKpipe.kpipe_write_waiters(pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe) to be 0
    set clamped to SimKpipe.kpipe_new_with_fds(0, 3, 4)
    expect clamped.capacity to be KPIPE_DEFAULT_CAPACITY
    set bad_stats to SimKpipe.kpipe_stats(SimKpipe.kpipe_close_read(pipe).pipe)
    expect bad_stats.buffered to be 0
    expect bad_stats.reads to be 0
    set closed_read to SimKpipe.kpipe_close_read(pipe)
    expect closed_read.ok to be yes
    set write_attempt to SimKpipe.kpipe_write(closed_read.pipe, [1, 2])
    expect write_attempt.ok to be no
    expect write_attempt.reason to be "broken_pipe"
    expect write_attempt.signal to be SIGPIPE
    set stats to SimKpipe.kpipe_stats(write_attempt.pipe)
    expect stats.epipes to be 1
    expect stats.sigpipe_pending to be 1
    set duplicate_close to SimKpipe.kpipe_close_read(write_attempt.pipe)
    expect duplicate_close.ok to be no
    expect duplicate_close.reason to be "already_closed"
    set both_closed to SimKpipe.kpipe_close_write(duplicate_close.pipe)
    expect both_closed.ok to be yes
    expect both_closed.pipe.closed to be yes
    expect SimKpipe.kpipe_is_closed(both_closed.pipe) to be yes
    set second_write_close to SimKpipe.kpipe_close_write(both_closed.pipe)
    expect second_write_close.ok to be no
    expect second_write_close.reason to be "already_closed"
end

test "kpipe-ringbuf: nonblocking pipe APIs fail closed on empty full and closed states"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set empty_read to SimKpipe.kpipe_read_nonblock(pipe, 2)
    expect empty_read.ok to be no
    expect empty_read.blocked to be yes
    expect empty_read.reason to be "would_block"
    expect empty_read.count to be 0
    set zero_read to SimKpipe.kpipe_read_nonblock(pipe, 0)
    expect zero_read.ok to be yes
    expect zero_read.data to be []
    set bad_write to SimKpipe.kpipe_write_nonblock(pipe, "not-a-list")
    expect bad_write.ok to be no
    expect bad_write.reason to be "bad_data"
    set filled to SimKpipe.kpipe_write_nonblock(pipe, [1, 2, 3, 4])
    expect filled.ok to be yes
    expect SimKpipe.kpipe_is_full(filled.pipe) to be yes
    set full_write to SimKpipe.kpipe_write_nonblock(filled.pipe, [5])
    expect full_write.ok to be no
    expect full_write.blocked to be yes
    expect full_write.reason to be "would_block"
    set closed_pipe to SimKpipe.kpipe_close_read(filled.pipe).pipe
    set closed_write to SimKpipe.kpipe_write_nonblock(closed_pipe, [5])
    expect closed_write.reason to be "broken_pipe"
    expect closed_write.signal to be SIGPIPE
    set read_back to SimKpipe.kpipe_read_nonblock(filled.pipe, 4)
    expect read_back.data to be [1, 2, 3, 4]
    set eof_pipe to SimKpipe.kpipe_close_write(read_back.pipe).pipe
    set eof_read to SimKpipe.kpipe_read_nonblock(eof_pipe, 1)
    expect eof_read.ok to be yes
    expect eof_read.eof to be yes
    expect eof_read.reason to be "eof"
end

test "kpipe-ringbuf: completion fullness and direct service entry points"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set i to 0
    while i < KPIPE_MAX_COMPLETIONS
        if SimKpipe.kp_completions_full(pipe) is yes then
            expect i to be KPIPE_MAX_COMPLETIONS
        end
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: i,
            kind: READ_END,
            ok: yes,
            data: [],
            count: 0,
            remaining: 0,
            eof: no,
            reason: "ok"
        })
        set i to i + 1
    end
    expect SimKpipe.kp_completions_full(pipe) to be yes
    expect SimKpipe.kpipe_completion_count(pipe) to be KPIPE_MAX_COMPLETIONS
    set dropped to SimKpipe.kpipe_add_completion(pipe, {
        tid: 9999,
        kind: READ_END,
        ok: yes,
        data: [],
        count: 0,
        remaining: 0,
        eof: no,
        reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(dropped) to be KPIPE_MAX_COMPLETIONS
    expect dropped.completions_dropped to be 1
    expect dropped.completions[KPIPE_MAX_COMPLETIONS - 1].tid to be KPIPE_MAX_COMPLETIONS - 1

    set full_completions to []
    set k to 0
    while k < KPIPE_MAX_COMPLETIONS
        set full_completions to push(full_completions, {
            tid: k,
            kind: READ_END,
            ok: yes,
            data: [],
            count: 0,
            remaining: 0,
            eof: no,
            reason: "ok"
        })
        set k to k + 1
    end
    set blocked_pipe to SimKpipe.kpipe_new(4)
    set blocked_pipe.buffer to SimKpipe.kpipe_ring_write(blocked_pipe.buffer, [1, 2]).ring
    set blocked_pipe.read_waiters to [{tid: 500, count: 1}]
    set blocked_pipe.completions to full_completions
    set after_reader_service to SimKpipe.kpipe_service_readers(blocked_pipe)
    expect SimKpipe.kpipe_read_waiters(after_reader_service) to be 1
    expect SimKpipe.kpipe_buffered(after_reader_service) to be 2
    expect SimKpipe.kpipe_completion_count(after_reader_service) to be KPIPE_MAX_COMPLETIONS

    set writer_pipe to SimKpipe.kpipe_new(4)
    set writer_pipe.write_waiters to [
        {tid: 1, data: [], written: 0, offset: 0},
        {tid: 2, data: [1, 999], written: 0, offset: 0}
    ]
    set serviced to SimKpipe.kpipe_service_writers(writer_pipe)
    expect SimKpipe.kpipe_write_waiters(serviced) to be 0
    expect SimKpipe.kpipe_completion_count(serviced) to be 2
    expect serviced.completions[0].tid to be 1
    expect serviced.completions[0].reason to be "ok"
    expect serviced.completions[1].tid to be 2
    expect serviced.completions[1].ok to be no
    expect serviced.completions[1].reason to be "bad_byte"
    expect serviced.woken_writers to be 2
end

test "kpipe-ringbuf: closed and pending service routines wake waiters safely"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set pipe.read_waiters to [{tid: 10, count: 2}]
    set pipe.write_waiters to [{tid: 11, data: [1, 2], written: 0, offset: 0}]
    set pending_ready to SimKpipe.kpipe_service_pending(pipe)
    expect SimKpipe.kpipe_write_waiters(pending_ready) to be 0
    expect SimKpipe.kpipe_read_waiters(pending_ready) to be 0
    expect SimKpipe.kpipe_completion_count(pending_ready) to be 2
    expect pending_ready.completions[0].tid to be 11
    expect pending_ready.completions[0].written to be 2
    expect pending_ready.completions[1].tid to be 10
    expect pending_ready.completions[1].data to be [1, 2]

    set read_closed to SimKpipe.kpipe_new(4)
    set read_closed.read_open to no
    set read_closed.read_waiters to [{tid: 21, count: 1}]
    set read_closed.write_waiters to [{tid: 22, data: [1], written: 0, offset: 0}]
    set closed_service to SimKpipe.kpipe_service_closed(read_closed)
    expect SimKpipe.kpipe_read_waiters(closed_service) to be 0
    expect SimKpipe.kpipe_write_waiters(closed_service) to be 0
    expect SimKpipe.kpipe_completion_count(closed_service) to be 2
    expect closed_service.completions[0].tid to be 21
    expect closed_service.completions[0].reason to be "bad_fd"
    expect closed_service.completions[1].tid to be 22
    expect closed_service.completions[1].reason to be "broken_pipe"
    expect closed_service.completions[1].signal to be SIGPIPE
    expect closed_service.epipes to be 1
    expect closed_service.sigpipe_pending to be 1

    set write_closed to SimKpipe.kpipe_new(4)
    set write_closed.write_open to no
    set write_closed.write_waiters to [{tid: 31, data: [9], written: 0, offset: 0}]
    set write_closed.read_waiters to [{tid: 32, count: 1}]
    set eof_service to SimKpipe.kpipe_service_closed(write_closed)
    expect SimKpipe.kpipe_write_waiters(eof_service) to be 0
    expect SimKpipe.kpipe_read_waiters(eof_service) to be 0
    expect eof_service.completions[0].reason to be "bad_fd"
    expect eof_service.completions[1].tid to be 32
    expect eof_service.completions[1].eof to be yes
    expect eof_service.completions[1].reason to be "eof"
    expect eof_service.woken_readers to be 1

    set both_closed to SimKpipe.kpipe_new(4)
    set both_closed.read_open to no
    set both_closed.write_open to no
    set both_closed.closed to yes
    expect SimKpipe.kpipe_service_closed(both_closed).closed to be yes
    expect SimKpipe.kpipe_service_pending(both_closed).closed to be yes
end

test "kpipe-ringbuf: table lookup write read and close failure paths"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    expect table.capacity to be 2
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    set table to opened.table
    set missing to SimKpipe.kpipe_table_lookup(table, 999)
    expect missing.ok to be no
    expect missing.pipe to be nothing
    expect missing.reason to be "bad_fd"
    set wrong_write to SimKpipe.kpipe_table_write(table, opened.read_fd, [1])
    expect wrong_write.ok to be no
    expect wrong_write.reason to be "wrong_end"
    expect SimKpipe.kpipe_buffered(wrong_write.pipe) to be 0
    set wrong_write_block to SimKpipe.kpipe_table_write_block(table, opened.read_fd, [1], 1)
    expect wrong_write_block.ok to be no
    expect wrong_write_block.reason to be "wrong_end"
    expect wrong_write_block.blocked to be no
    set wrong_read to SimKpipe.kpipe_table_read(table, opened.write_fd, 1)
    expect wrong_read.ok to be no
    expect wrong_read.reason to be "wrong_end"
    set wrong_read_block to SimKpipe.kpipe_table_read_block(table, opened.write_fd, 1, 2)
    expect wrong_read_block.ok to be no
    expect wrong_read_block.reason to be "wrong_end"
    expect wrong_read_block.blocked to be no
    set missing_write to SimKpipe.kpipe_table_write(table, 999, [1])
    expect missing_write.reason to be "bad_fd"
    set missing_read to SimKpipe.kpipe_table_read(table, 999, 1)
    expect missing_read.reason to be "bad_fd"
    set missing_take to SimKpipe.kpipe_table_take_completion(table, 999, 1)
    expect missing_take.ok to be no
    expect missing_take.reason to be "bad_fd"
    set no_result to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 77)
    expect no_result.ok to be no
    expect no_result.reason to be "no_result"
    expect SimKpipe.kpipe_table_count(table) to be 1
    set bad_close to SimKpipe.kpipe_table_close(table, 999)
    expect bad_close.ok to be no
    expect bad_close.reason to be "bad_fd"
    expect bad_close.closed_now to be no
    set close_read to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect close_read.ok to be yes
    expect close_read.endpoint to be "read"
    expect close_read.closed_now to be no
    expect SimKpipe.kpipe_table_count(close_read.table) to be 1
    set close_write to SimKpipe.kpipe_table_close(close_read.table, opened.write_fd)
    expect close_write.ok to be yes
    expect close_write.endpoint to be "write"
    expect close_write.closed_now to be yes
    expect SimKpipe.kpipe_table_count(close_write.table) to be 0
    expect close_write.table.closed to be 1
    set stats to SimKpipe.kpipe_table_stats(close_write.table)
    expect stats.created to be 1
    expect stats.closed to be 1
    expect stats.pipes to be 0
end

test "kpipe-ringbuf: table full and descriptor recycle failure boundaries"
    import SimKpipe
    set tiny to SimKpipe.kpipe_table_new(1)
    set first to SimKpipe.kpipe_table_open(tiny, 2)
    expect first.ok to be yes
    expect first.read_fd to be 0
    expect first.write_fd to be 1
    set full to SimKpipe.kpipe_table_open(first.table, 2)
    expect full.ok to be no
    expect full.reason to be "table_full"
    expect full.read_fd to be KPIPE_FD_INVALID
    expect full.write_fd to be KPIPE_FD_INVALID
    set closed to SimKpipe.kpipe_table_close(first.table, 1)
    expect closed.ok to be yes
    expect closed.closed_now to be no
    set still_full to SimKpipe.kpipe_table_open(closed.table, 3)
    expect still_full.ok to be no
    expect still_full.reason to be "table_full"
    set closed_both to SimKpipe.kpipe_table_close(closed.table, 0)
    expect closed_both.ok to be yes
    expect closed_both.closed_now to be yes
    set reopened to SimKpipe.kpipe_table_open(closed_both.table, 3)
    expect reopened.ok to be yes
    expect reopened.read_fd to be 0
    expect reopened.write_fd to be 1
    expect reopened.read_fd is not reopened.write_fd to be yes
    expect reopened.table.created to be 2
    set clamped to SimKpipe.kpipe_table_new(999999)
    expect clamped.capacity to be KPIPE_MAX_PIPES
    expect SimKpipe.kpipe_table_count(clamped) to be 0
    set bad_fd_block_write to SimKpipe.kpipe_table_write_block(clamped, 55, [1], 3)
    expect bad_fd_block_write.ok to be no
    expect bad_fd_block_write.reason to be "bad_fd"
    expect bad_fd_block_write.blocked to be no
    set bad_fd_block_read to SimKpipe.kpipe_table_read_block(clamped, 55, 1, 4)
    expect bad_fd_block_read.ok to be no
    expect bad_fd_block_read.reason to be "bad_fd"
    expect bad_fd_block_read.blocked to be no
end

test "kpipe-ringbuf: nil and forged objects fail closed across public APIs"
    import SimKpipe
    expect SimKpipe.kpipe_ring_capacity(nothing) to be 0
    expect SimKpipe.kpipe_ring_count(nothing) to be 0
    expect SimKpipe.kpipe_ring_free(nothing) to be 0
    expect SimKpipe.kpipe_ring_is_empty(nothing) to be no
    expect SimKpipe.kpipe_ring_is_full(nothing) to be no
    expect SimKpipe.kpipe_ring_write(nothing, [1]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(nothing, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_peek(nothing, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_to_list(nothing) to be []
    expect SimKpipe.kpipe_ring_clear(nothing) to be nothing
    expect SimKpipe.kpipe_ring_read_byte(nothing).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read_byte(nothing).byte to be nothing
    expect SimKpipe.kpipe_ring_write_byte(nothing, 1).reason to be "invalid_ring"
    expect SimKpipe.kp_ring_slot_value(nothing, 0) to be nothing
    expect SimKpipe.kp_ring_slot_raw(nothing, 0) to be nothing
    set ring to SimKpipe.kpipe_ring_new(4)
    expect SimKpipe.kp_ring_slot_value(ring, -1) to be nothing
    expect SimKpipe.kp_ring_slot_value(ring, 4) to be nothing
    expect SimKpipe.kp_ring_slot_value(ring, "0") to be nothing
    expect SimKpipe.kp_ring_slot_value(ring, 1.5) to be nothing
    expect SimKpipe.kp_ring_slot_raw(ring, 99) to be nothing
    set forged_ring to {kind: "kpipe_ring"}
    expect SimKpipe.kpipe_ring_capacity(forged_ring) to be 0
    expect SimKpipe.kpipe_ring_write(forged_ring, [1]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(forged_ring, 1).reason to be "invalid_ring"

    expect SimKpipe.kpipe_capacity(nothing) to be 0
    expect SimKpipe.kpipe_buffered(nothing) to be 0
    expect SimKpipe.kpipe_free(nothing) to be 0
    expect SimKpipe.kpipe_is_empty(nothing) to be no
    expect SimKpipe.kpipe_is_full(nothing) to be no
    expect SimKpipe.kpipe_read_open(nothing) to be no
    expect SimKpipe.kpipe_write_open(nothing) to be no
    expect SimKpipe.kpipe_is_closed(nothing) to be no
    expect SimKpipe.kpipe_read_waiters(nothing) to be 0
    expect SimKpipe.kpipe_write_waiters(nothing) to be 0
    expect SimKpipe.kpipe_completion_count(nothing) to be 0
    expect SimKpipe.kpipe_stats(nothing).capacity to be 0
    expect SimKpipe.kpipe_write(nothing, [1]).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_write(nothing, nothing).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_write_block(nothing, [1], 1).blocked to be no
    expect SimKpipe.kpipe_write_block(nothing, [1], 1).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_read(nothing, 1).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_read_block(nothing, 1, 1).blocked to be no
    expect SimKpipe.kpipe_read_block(nothing, 1, 1).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_take_completion(nothing, 1).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_close_read(nothing).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_close_write(nothing).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_service_readers(nothing) to be nothing
    expect SimKpipe.kpipe_service_writers(nothing) to be nothing
    expect SimKpipe.kpipe_service_closed(nothing) to be nothing
    expect SimKpipe.kpipe_service_pending(nothing) to be nothing
    expect SimKpipe.kpipe_add_completion(nothing, {tid: 1, kind: "read", ok: yes}) to be nothing
    expect SimKpipe.kp_completions_full(nothing) to be yes
    expect SimKpipe.kp_completion_exists(nothing, 1) to be no
    expect SimKpipe.kp_pending_tid_exists(nothing, 1) to be no
    set forged_pipe to {kind: "kpipe"}
    expect SimKpipe.kpipe_write(forged_pipe, [1]).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_read(forged_pipe, 1).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_stats(forged_pipe).capacity to be 0
    expect SimKpipe.kpipe_close_read(forged_pipe).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_take_completion(forged_pipe, 1).reason to be "invalid_pipe"
    set bad_fds to SimKpipe.kpipe_new_with_fds(4, 5, 5)
    expect bad_fds.read_fd to be KPIPE_FD_INVALID
    expect bad_fds.write_fd to be KPIPE_FD_INVALID
    expect SimKpipe.kpipe_write(bad_fds, [1]).ok to be no
    expect SimKpipe.kpipe_read(bad_fds, 1).ok to be no
    expect SimKpipe.kpipe_new_with_fds(4, "0", 1).read_fd to be KPIPE_FD_INVALID
    expect SimKpipe.kpipe_new_with_fds(4, 0, 1.5).write_fd to be KPIPE_FD_INVALID

    expect SimKpipe.kpipe_table_count(nothing) to be 0
    expect SimKpipe.kpipe_table_lookup(nothing, 0).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_open(nothing, 4).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_write(nothing, 0, [1]).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_write_block(nothing, 0, [1], 1).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_read(nothing, 0, 1).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_read_block(nothing, 0, 1, 1).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_close(nothing, 0).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_take_completion(nothing, 0, 1).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_stats(nothing).capacity to be 0
    set forged_table to {kind: "kpipe_table"}
    expect SimKpipe.kpipe_table_open(forged_table, 4).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_stats(forged_table).pipes to be 0
end

test "kpipe-ringbuf: duplicate TIDs and invalid TIDs are rejected without side effects"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set r1 to SimKpipe.kpipe_read_block(pipe, 1, 70)
    expect r1.blocked to be yes
    expect SimKpipe.kpipe_read_waiters(r1.pipe) to be 1
    set r2 to SimKpipe.kpipe_read_block(r1.pipe, 1, 70)
    expect r2.ok to be no
    expect r2.blocked to be no
    expect r2.reason to be "duplicate_tid"
    expect SimKpipe.kpipe_read_waiters(r2.pipe) to be 1
    expect r2.pipe.blocked_reads to be 1
    set badtid to SimKpipe.kpipe_read_block(r2.pipe, 1, -1)
    expect badtid.ok to be no
    expect badtid.reason to be "bad_tid"
    expect SimKpipe.kpipe_read_waiters(badtid.pipe) to be 1
    expect badtid.pipe.blocked_reads to be 1
    set write_pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(write_pipe, [1, 2, 3, 4])
    set write_pipe to filled.pipe
    set w1 to SimKpipe.kpipe_write_block(write_pipe, [9], 70)
    expect w1.blocked to be yes
    set w2 to SimKpipe.kpipe_write_block(w1.pipe, [9], 70)
    expect w2.ok to be no
    expect w2.reason to be "duplicate_tid"
    expect SimKpipe.kpipe_write_waiters(w2.pipe) to be 1
    expect w2.pipe.blocked_writes to be 1
    set badwtid to SimKpipe.kpipe_write_block(w2.pipe, [9], -1)
    expect badwtid.ok to be no
    expect badwtid.reason to be "bad_tid"
    expect SimKpipe.kpipe_write_waiters(badwtid.pipe) to be 1
    expect badwtid.pipe.blocked_writes to be 1

    set done_pipe to SimKpipe.kpipe_add_completion(SimKpipe.kpipe_new(4), {
        tid: 88, kind: "read", ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: "ok"
    })
    set dup_completion to SimKpipe.kpipe_add_completion(done_pipe, {
        tid: 88, kind: "write", ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(dup_completion) to be 1
    expect dup_completion.completions_dropped to be 1
    set blocked_dup to SimKpipe.kpipe_read_block(done_pipe, 1, 88)
    expect blocked_dup.ok to be no
    expect blocked_dup.reason to be "duplicate_tid"
    expect blocked_dup.pipe.blocked_reads to be 0
end

test "kpipe-ringbuf: completions are authorized by endpoint kind through the table"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set blocked_read to SimKpipe.kpipe_table_read_block(table, opened.read_fd, 2, 100)
    expect blocked_read.blocked to be yes
    set table to blocked_read.table
    set wrote to SimKpipe.kpipe_table_write(table, opened.write_fd, [7, 8])
    expect wrote.ok to be yes
    set table to wrote.table
    set steal_read to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 100)
    expect steal_read.ok to be no
    expect steal_read.reason to be "no_result"
    expect SimKpipe.kpipe_completion_count(steal_read.pipe) to be 1
    set table to steal_read.table
    set took_read to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 100)
    expect took_read.ok to be yes
    expect took_read.completion.kind to be "read"
    expect took_read.completion.data to be [7, 8]
    set table to took_read.table

    set fill to SimKpipe.kpipe_table_write(table, opened.write_fd, [1, 2, 3, 4])
    set table to fill.table
    set blocked_write to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [9], 101)
    expect blocked_write.blocked to be yes
    set table to blocked_write.table
    set drained to SimKpipe.kpipe_table_read(table, opened.read_fd, 2)
    expect drained.data to be [1, 2]
    set table to drained.table
    set steal_write to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 101)
    expect steal_write.ok to be no
    expect steal_write.reason to be "no_result"
    expect SimKpipe.kpipe_completion_count(steal_write.pipe) to be 1
    set table to steal_write.table
    set took_write to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 101)
    expect took_write.ok to be yes
    expect took_write.completion.kind to be "write"
    expect took_write.completion.written to be 1
end

test "kpipe-ringbuf: both-closed waiters use bad_fd semantics and accurate remaining"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set pipe.read_open to no
    set pipe.write_open to no
    set pipe.closed to yes
    set pipe.read_waiters to [{tid: 1, count: 2}]
    set pipe.write_waiters to [
        {tid: 2, data: [1, 2, 3, 4], offset: 1, written: 1, validated: yes}
    ]
    set serviced to SimKpipe.kpipe_service_closed(pipe)
    expect SimKpipe.kpipe_read_waiters(serviced) to be 0
    expect SimKpipe.kpipe_write_waiters(serviced) to be 0
    expect SimKpipe.kpipe_completion_count(serviced) to be 2
    expect serviced.completions[0].tid to be 2
    expect serviced.completions[0].kind to be "write"
    expect serviced.completions[0].reason to be "bad_fd"
    expect serviced.completions[0].signal to be 0
    expect serviced.completions[0].remaining to be 3
    expect serviced.completions[0].written to be 1
    expect serviced.completions[1].tid to be 1
    expect serviced.completions[1].reason to be "bad_fd"
    expect serviced.completions[1].eof to be no
    expect serviced.epipes to be 0
    expect serviced.sigpipe_pending to be 0
    expect serviced.woken_writers to be 1
    expect serviced.woken_readers to be 1
end

test "kpipe-ringbuf: malformed waiter state is rejected or clamped safely"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set pipe.write_waiters to [
        {tid: 1, data: "not-list", written: 0, offset: 0},
        {tid: 2, data: [1, 2], written: -5, offset: -5},
        {tid: 3, data: [3, 4], written: 999, offset: 999},
        {tid: 4, data: [5, 6], written: 0, offset: "bad"}
    ]
    set serviced to SimKpipe.kpipe_service_writers(pipe)
    expect SimKpipe.kpipe_write_waiters(serviced) to be 0
    expect SimKpipe.kpipe_completion_count(serviced) to be 4
    expect serviced.completions[0].tid to be 1
    expect serviced.completions[0].reason to be "bad_waiter"
    expect serviced.completions[1].tid to be 2
    expect serviced.completions[1].reason to be "ok"
    expect serviced.completions[1].written to be 2
    expect serviced.completions[2].tid to be 3
    expect serviced.completions[2].reason to be "ok"
    expect serviced.completions[3].tid to be 4
    expect serviced.completions[3].reason to be "ok"
    expect SimKpipe.kpipe_buffered(serviced) to be 4

    set malformed to SimKpipe.kpipe_new(4)
    set malformed.buffer to SimKpipe.kpipe_ring_write(malformed.buffer, [1]).ring
    set malformed.read_waiters to [nothing, {tid: -1, count: 1}, {tid: 9, count: 1}]
    set malformed.write_waiters to [nothing, {tid: 10, data: [1, 2, 3, 4], offset: 1, written: 1}, {tid: 11, data: "bad", offset: 0, written: 0}]
    set after_r to SimKpipe.kpipe_service_readers(malformed)
    expect SimKpipe.kpipe_read_waiters(after_r) to be 0
    expect SimKpipe.kpipe_completion_count(after_r) to be 1
    expect after_r.completions[0].tid to be 9
    expect after_r.completions[0].data to be [1]

    set malformed_bad_byte to SimKpipe.kpipe_new(4)
    set malformed_bad_byte.write_waiters to [{tid: 12, data: [7, 8, 9, 300], offset: 0, written: 0}]
    set after_bad to SimKpipe.kpipe_service_writers(malformed_bad_byte)
    expect SimKpipe.kpipe_write_waiters(after_bad) to be 0
    expect SimKpipe.kpipe_buffered(after_bad) to be 0
    expect after_bad.completions[0].tid to be 12
    expect after_bad.completions[0].reason to be "bad_byte"
    expect after_bad.completions[0].ok to be no

    set closed_pipe to SimKpipe.kpipe_new(4)
    set closed_pipe.read_open to no
    set closed_pipe.read_waiters to [nothing, {tid: -2, count: 1}, {tid: 13, count: 1}]
    set closed_pipe.write_waiters to [nothing, {tid: 14, data: "bad", offset: 0, written: 0}]
    set closed_serviced to SimKpipe.kpipe_service_closed(closed_pipe)
    expect SimKpipe.kpipe_read_waiters(closed_serviced) to be 0
    expect SimKpipe.kpipe_write_waiters(closed_serviced) to be 0
    expect SimKpipe.kpipe_completion_count(closed_serviced) to be 2
    expect closed_serviced.completions[0].tid to be 13
    expect closed_serviced.completions[0].reason to be "bad_fd"
    expect closed_serviced.completions[1].tid to be 14
    expect closed_serviced.completions[1].reason to be "broken_pipe"
    expect closed_serviced.woken_readers to be 1
    expect closed_serviced.woken_writers to be 1
end

test "kpipe-ringbuf: close with a full completion queue retains the pipe and drains safely"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set filled to SimKpipe.kpipe_write(opened.pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set waiting to SimKpipe.kpipe_write_block(pipe, [9], 201)
    set pipe to waiting.pipe
    expect SimKpipe.kpipe_write_waiters(pipe) to be 1
    set i to 0
    while i < KPIPE_MAX_COMPLETIONS
        set pipe to SimKpipe.kpipe_add_completion(pipe, {
            tid: 1000 + i, kind: READ_END, ok: yes, data: [], count: 0,
            remaining: 0, eof: no, reason: "ok"
        })
        set i to i + 1
    end
    expect SimKpipe.kp_completions_full(pipe) to be yes
    set table.pipes to [pipe]
    set closed_read to SimKpipe.kpipe_table_close(table, opened.read_fd)
    set table to closed_read.table
    expect SimKpipe.kpipe_write_waiters(table.pipes[0]) to be 1
    expect SimKpipe.kpipe_table_count(table) to be 1
    set closed_write to SimKpipe.kpipe_table_close(table, opened.write_fd)
    set table to closed_write.table
    expect SimKpipe.kpipe_table_count(table) to be 0
    expect length(table.retired) to be 1
    expect SimKpipe.kpipe_write_waiters(table.retired[0].pipe) to be 1

    set i to 0
    while i < KPIPE_MAX_COMPLETIONS
        set taken to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 1000 + i)
        expect taken.ok to be yes
        set table to taken.table
        set i to i + 1
    end
    expect length(table.retired) to be 1
    expect SimKpipe.kpipe_completion_count(table.retired[0].pipe) to be 1
    set done to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 201)
    expect done.ok to be yes
    expect done.completion.reason to be "bad_fd"
    expect done.completion.signal to be 0
    set table to done.table
    expect length(table.retired) to be 0
    expect SimKpipe.kpipe_table_count(table) to be 0
    set reopened to SimKpipe.kpipe_table_open(table, 4)
    expect reopened.ok to be yes
    expect reopened.read_fd to be 0
    expect reopened.write_fd to be 1
end

test "kpipe-ringbuf: queued completions remain reachable through closed table descriptors"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set filled to SimKpipe.kpipe_table_write(table, opened.write_fd, [1, 2, 3, 4])
    set table to filled.table
    set blocked to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [9], 301)
    expect blocked.blocked to be yes
    set table to blocked.table
    set closed_write to SimKpipe.kpipe_table_close(table, opened.write_fd)
    set table to closed_write.table
    expect SimKpipe.kpipe_completion_count(closed_write.pipe) to be 1
    set closed_read to SimKpipe.kpipe_table_close(table, opened.read_fd)
    set table to closed_read.table
    expect length(table.retired) to be 1
    set taken to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 301)
    expect taken.ok to be yes
    expect taken.completion.reason to be "bad_fd"
    expect taken.completion.kind to be "write"
    set table to taken.table
    expect length(table.retired) to be 0
    expect length(table.free_read_fds) to be 1
    expect length(table.free_write_fds) to be 1
end

test "kpipe-ringbuf: invalid table state and descriptor direction are rejected or preserved"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(4)
    set p1 to SimKpipe.kpipe_table_open(table, 4)
    set table to p1.table
    set p2 to SimKpipe.kpipe_table_open(table, 4)
    set table to p2.table
    expect p1.read_fd to be 0
    expect p1.write_fd to be 1
    expect p2.read_fd to be 2
    expect p2.write_fd to be 3
    set close_w to SimKpipe.kpipe_table_close(table, p1.write_fd)
    set table to close_w.table
    set p3 to SimKpipe.kpipe_table_open(table, 4)
    expect p3.ok to be yes
    expect p3.read_fd to be 4
    expect p3.write_fd to be 5
    set table to p3.table
    set close_r to SimKpipe.kpipe_table_close(table, p1.read_fd)
    set table to close_r.table
    set p4 to SimKpipe.kpipe_table_open(table, 4)
    expect p4.ok to be yes
    expect p4.read_fd to be 0
    expect p4.write_fd to be 1
    set table to p4.table

    set bad_next to SimKpipe.kpipe_table_new(2)
    set bad_next.next_fd to "bad"
    expect SimKpipe.kpipe_table_lookup(bad_next, 0).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_open(bad_next, 4).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_stats(bad_next).capacity to be 0
    set bad_next2 to SimKpipe.kpipe_table_new(2)
    set bad_next2.next_fd to -1
    expect SimKpipe.kpipe_table_open(bad_next2, 4).reason to be "invalid_table"
    set bad_free to SimKpipe.kpipe_table_new(2)
    set bad_free.free_read_fds to [0]
    set bad_free.free_write_fds to [0]
    expect SimKpipe.kpipe_table_open(bad_free, 4).reason to be "invalid_table"
    set bad_free2 to SimKpipe.kpipe_table_new(2)
    set bad_free2.free_read_fds to [KPIPE_FD_MAX + 1]
    expect SimKpipe.kpipe_table_open(bad_free2, 4).reason to be "invalid_table"
    set bad_free3 to SimKpipe.kpipe_table_new(2)
    set bad_free3.free_read_fds to [1.5]
    expect SimKpipe.kpipe_table_open(bad_free3, 4).reason to be "invalid_table"
    set bad_pipes to SimKpipe.kpipe_table_new(2)
    set bad_pipes.pipes to [{kind: "kpipe"}]
    expect SimKpipe.kpipe_table_lookup(bad_pipes, 0).reason to be "invalid_table"
    set dup_table to SimKpipe.kpipe_table_new(2)
    set dup_a to SimKpipe.kpipe_new_with_fds(4, 0, 1)
    set dup_b to SimKpipe.kpipe_new_with_fds(4, 0, 2)
    set dup_table.pipes to [dup_a, dup_b]
    set dup_table.next_fd to 3
    expect SimKpipe.kpipe_table_lookup(dup_table, 0).reason to be "invalid_table"
end

test "kpipe-ringbuf: waiter payloads are snapshotted and oversized injected waiters are rejected"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set payload to [7, 8]
    set waiting to SimKpipe.kpipe_write_block(pipe, payload, 401)
    expect waiting.blocked to be yes
    set payload to push(payload, 9)
    expect waiting.pipe.write_waiters[0].data to be [7, 8]
    set read1 to SimKpipe.kpipe_read(waiting.pipe, 2)
    expect read1.data to be [1, 2]
    expect SimKpipe.kpipe_write_waiters(read1.pipe) to be 0
    expect SimKpipe.kpipe_buffered(read1.pipe) to be 4
    set taken to SimKpipe.kpipe_take_completion(read1.pipe, 401)
    expect taken.ok to be yes
    expect taken.completion.written to be 2
    expect taken.completion.remaining to be 0

    set big to [7]
    set guard to 0
    while length(big) <= KPIPE_MAX_WAITER_BYTES and guard < 25
        set big to chain(big, big)
        set guard to guard + 1
    end
    set big to push(big, 7)
    expect length(big) > KPIPE_MAX_WAITER_BYTES to be yes
    set capped to SimKpipe.kpipe_new(4)
    set capped.write_waiters to [{tid: 402, data: big, written: 0, offset: 0}]
    set after_cap to SimKpipe.kpipe_service_writers(capped)
    expect SimKpipe.kpipe_write_waiters(after_cap) to be 0
    expect SimKpipe.kpipe_buffered(after_cap) to be 0
    expect after_cap.completions[0].tid to be 402
    expect after_cap.completions[0].reason to be "bad_waiter"
    expect after_cap.completions[0].ok to be no
end

test "kpipe-ringbuf: adversarial ring and pipe layout invariants fail closed"
    import SimKpipe
    set base to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(base, [1, 2])
    set ring to written.ring
    set bad_tail to ring
    set bad_tail.tail to 3
    expect SimKpipe.kpipe_ring_capacity(bad_tail) to be 0
    expect SimKpipe.kpipe_ring_write(bad_tail, [3]).reason to be "invalid_ring"
    set bad_head to ring
    set bad_head.head to 1
    expect SimKpipe.kpipe_ring_count(bad_head) to be 0
    expect SimKpipe.kpipe_ring_read(bad_head, 1).reason to be "invalid_ring"
    set bad_count to ring
    set bad_count.count to 3
    expect SimKpipe.kpipe_ring_capacity(bad_count) to be 0
    set bad_buffer_len to ring
    set bad_buffer_len.buffer to [1, 2]
    expect SimKpipe.kpipe_ring_capacity(bad_buffer_len) to be 0

    set bad_slot to SimKpipe.kpipe_ring_new(4)
    set bad_slot.buffer to [0, 300, 0, 0]
    expect SimKpipe.kpipe_ring_capacity(bad_slot) to be 0
    set bad_float_slot to SimKpipe.kpipe_ring_new(4)
    set bad_float_slot.buffer to [0, 1.5, 0, 0]
    expect SimKpipe.kpipe_ring_capacity(bad_float_slot) to be 0

    set bad_chunks to SimKpipe.kpipe_ring_new(KPIPE_BUF + 10)
    set first_chunk to push(bad_chunks.chunks[0], 0)
    set last_index to length(bad_chunks.chunks) - 1
    set last_chunk to take(bad_chunks.chunks[last_index], length(bad_chunks.chunks[last_index]) - 1)
    set morphed_chunks to SimKpipe.kp_list_set(bad_chunks.chunks, 0, first_chunk)
    set morphed_chunks to SimKpipe.kp_list_set(morphed_chunks, last_index, last_chunk)
    set bad_chunks.chunks to morphed_chunks
    expect SimKpipe.kpipe_ring_capacity(bad_chunks) to be 0
    expect SimKpipe.kpipe_ring_write(bad_chunks, [1]).reason to be "invalid_ring"

    set bad_chunk_byte to SimKpipe.kpipe_ring_new(KPIPE_BUF + 10)
    set chunk_bad to SimKpipe.kp_list_set(bad_chunk_byte.chunks[0], 0, 300)
    set bad_chunk_byte.chunks to SimKpipe.kp_list_set(bad_chunk_byte.chunks, 0, chunk_bad)
    expect SimKpipe.kpipe_ring_capacity(bad_chunk_byte) to be 0

    set bad_pipe_cap to SimKpipe.kpipe_new(4)
    set bad_pipe_cap.capacity to 5
    expect SimKpipe.kpipe_capacity(bad_pipe_cap) to be 0
    expect SimKpipe.kpipe_write(bad_pipe_cap, [1]).reason to be "invalid_pipe"
    set bad_pipe_buffer to SimKpipe.kpipe_new(4)
    set bad_pipe_buffer.buffer to SimKpipe.kpipe_ring_new(8)
    expect SimKpipe.kpipe_capacity(bad_pipe_buffer) to be 0
    expect SimKpipe.kpipe_read(bad_pipe_buffer, 1).reason to be "invalid_pipe"
end

test "kpipe-ringbuf: completion schema and aggregate queued bytes are enforced"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 1, kind: "bogus", ok: yes})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 2, kind: READ_END, ok: 1})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 3, kind: READ_END, ok: yes, data: "bad"})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 4, kind: READ_END, ok: yes, data: [300]})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 5, kind: READ_END, ok: yes, data: [1], count: 2})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 6, kind: WRITE_END, ok: yes, data: [1]})
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 7, kind: WRITE_END, ok: yes, written: -1})
    expect SimKpipe.kpipe_completion_count(pipe) to be 0
    expect pipe.completions_dropped to be 7

    set huge to [1]
    while length(huge) <= KPIPE_MAX_COMPLETION_BYTES
        set huge to chain(huge, huge)
    end
    expect length(huge) > KPIPE_MAX_COMPLETION_BYTES to be yes
    set pipe to SimKpipe.kpipe_add_completion(pipe, {tid: 20, kind: READ_END, ok: yes, data: huge})
    expect SimKpipe.kpipe_completion_count(pipe) to be 0
    expect pipe.completions_dropped to be 8

    set aggregate_pipe to SimKpipe.kpipe_new(8)
    set aggregate_pipe.completions to [{
        tid: 30,
        kind: READ_END,
        ok: yes,
        data: huge,
        count: 0,
        remaining: 0,
        eof: no,
        reason: "ok"
    }]
    set aggregate_pipe to SimKpipe.kpipe_add_completion(aggregate_pipe, {
        tid: 31, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: no, reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(aggregate_pipe) to be 1
    expect aggregate_pipe.completions_dropped to be 1

    set full to SimKpipe.kpipe_new(4)
    set fill to SimKpipe.kpipe_write(full, [1, 2, 3, 4])
    set full to fill.pipe
    set full.write_waiters to [{tid: 900, data: huge, written: 0, offset: 0, validated: yes}]
    set w1 to SimKpipe.kpipe_write_block(full, [9], 101)
    expect w1.ok to be no
    expect w1.blocked to be no
    expect w1.reason to be "resource_limit"
    expect SimKpipe.kpipe_write_waiters(w1.pipe) to be 1
end

test "kpipe-ringbuf: descriptor allocation excludes free lists and handles boundary fds"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(4)
    set table.next_fd to 8
    set table.free_read_fds to [7, 8]
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    expect opened.read_fd to be 7
    expect opened.write_fd to be 9
    expect opened.table.free_read_fds to be [8]
    expect SimKpipe.kpipe_table_lookup(opened.table, opened.write_fd).ok to be yes

    set table2 to SimKpipe.kpipe_table_new(4)
    set table2.next_fd to 8
    set table2.free_write_fds to [7, 8]
    set opened2 to SimKpipe.kpipe_table_open(table2, 4)
    expect opened2.ok to be yes
    expect opened2.read_fd to be 9
    expect opened2.write_fd to be 7
    expect opened2.table.free_write_fds to be [8]

    set table3 to SimKpipe.kpipe_table_new(2)
    set table3.next_fd to KPIPE_FD_MAX
    set table3.free_write_fds to [7]
    set opened3 to SimKpipe.kpipe_table_open(table3, 4)
    expect opened3.ok to be yes
    expect opened3.read_fd to be KPIPE_FD_MAX
    expect opened3.write_fd to be 7
    expect SimKpipe.kpipe_table_lookup(opened3.table, KPIPE_FD_MAX).ok to be yes

    set table4 to SimKpipe.kpipe_table_new(2)
    set table4.next_fd to KPIPE_FD_MAX
    set table4.free_read_fds to [7]
    set opened4 to SimKpipe.kpipe_table_open(table4, 4)
    expect opened4.ok to be yes
    expect opened4.read_fd to be 7
    expect opened4.write_fd to be KPIPE_FD_MAX
end

test "kpipe-ringbuf: counters saturate at the safe integer ceiling"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set pipe.reads to KPIPE_MAX_SAFE_INT
    set pipe.writes to KPIPE_MAX_SAFE_INT
    set pipe.bytes_read to KPIPE_MAX_SAFE_INT
    set pipe.bytes_written to KPIPE_MAX_SAFE_INT
    set pipe.completions_dropped to KPIPE_MAX_SAFE_INT
    set pipe.eofs to KPIPE_MAX_SAFE_INT
    set pipe.epipes to KPIPE_MAX_SAFE_INT
    set pipe.blocked_reads to KPIPE_MAX_SAFE_INT
    set pipe.blocked_writes to KPIPE_MAX_SAFE_INT
    set pipe.woken_readers to KPIPE_MAX_SAFE_INT
    set pipe.woken_writers to KPIPE_MAX_SAFE_INT
    set pipe.atomic_writes to KPIPE_MAX_SAFE_INT
    set pipe.partial_writes to KPIPE_MAX_SAFE_INT
    set pipe.sigpipe_pending to KPIPE_MAX_SAFE_INT
    set pw to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    expect pw.ok to be yes
    expect pw.pipe.writes to be KPIPE_MAX_SAFE_INT
    expect pw.pipe.bytes_written to be KPIPE_MAX_SAFE_INT
    expect pw.pipe.atomic_writes to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kpipe_capacity(pw.pipe) to be 4
    set pr to SimKpipe.kpipe_read(pw.pipe, 4)
    expect pr.ok to be yes
    expect pr.pipe.reads to be KPIPE_MAX_SAFE_INT
    expect pr.pipe.bytes_read to be KPIPE_MAX_SAFE_INT
    set pbad to SimKpipe.kpipe_add_completion(pr.pipe, {tid: 1, kind: "bad", ok: yes})
    expect pbad.completions_dropped to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kpipe_capacity(pbad) to be 4

    set table to SimKpipe.kpipe_table_new(2)
    set table.created to KPIPE_MAX_SAFE_INT
    set table.closed to KPIPE_MAX_SAFE_INT
    set table.sigpipes to KPIPE_MAX_SAFE_INT
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    expect opened.table.created to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kpipe_table_count(opened.table) to be 1
end

test "kpipe-ringbuf: retired and free-list resources are bounded"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(KPIPE_MAX_PIPES)
    set table.next_fd to 200
    set retired_list to []
    set i to 0
    while i < KPIPE_MAX_RETIRED
        set retired_pipe to SimKpipe.kpipe_new_with_fds(4, i * 2, i * 2 + 1)
        set with_done to SimKpipe.kpipe_add_completion(retired_pipe, {
            tid: 1000 + i,
            kind: WRITE_END,
            ok: yes,
            written: 0,
            remaining: 0,
            reason: "ok",
            signal: 0
        })
        set retired_list to push(retired_list, {
            read_fd: i * 2,
            write_fd: i * 2 + 1,
            pipe: with_done
        })
        set i to i + 1
    end
    set table.retired to retired_list
    set next_open to SimKpipe.kpipe_table_open(table, 4)
    expect next_open.ok to be yes
    set table to next_open.table
    set next_done to SimKpipe.kpipe_add_completion(next_open.pipe, {
        tid: 5000,
        kind: WRITE_END,
        ok: yes,
        written: 0,
        remaining: 0,
        reason: "ok",
        signal: 0
    })
    set table.pipes to SimKpipe.kp_list_set(table.pipes, next_open.index, next_done)
    set close_r to SimKpipe.kpipe_table_close(table, next_open.read_fd)
    expect close_r.ok to be yes
    set table to close_r.table
    set close_w to SimKpipe.kpipe_table_close(table, next_open.write_fd)
    expect close_w.ok to be no
    expect close_w.reason to be "resource_limit"
    expect length(close_w.table.retired) to be KPIPE_MAX_RETIRED
    expect SimKpipe.kpipe_table_count(close_w.table) to be 1

    set forged to SimKpipe.kpipe_table_new(2)
    set forged.retired to push(retired_list, nothing)
    expect SimKpipe.kpipe_table_lookup(forged, 0).reason to be "invalid_table"

    set huge_free to SimKpipe.kpipe_table_new(2)
    set free_list to []
    set k to 0
    while k < KPIPE_MAX_FREE_FDS + 1
        set free_list to push(free_list, k)
        set k to k + 1
    end
    set huge_free.free_read_fds to free_list
    expect SimKpipe.kpipe_table_lookup(huge_free, 0).reason to be "invalid_table"
end

test "kpipe-ringbuf: bounded write validation rejects oversized payloads and short-circuits closed or full pipes"
    import SimKpipe
    set block to SimKpipe.kp_zero_list(KPIPE_MAX_ZERO_LIST)
    set huge to block
    while length(huge) <= KPIPE_MAX_WRITE_BYTES - KPIPE_MAX_ZERO_LIST
        set huge to chain(huge, huge)
    end
    set huge to chain(huge, block)
    expect length(huge) > KPIPE_MAX_WRITE_BYTES to be yes

    set closed to SimKpipe.kpipe_close_write(SimKpipe.kpipe_new(4)).pipe
    set closed_write to SimKpipe.kpipe_write(closed, huge)
    expect closed_write.ok to be no
    expect closed_write.reason to be "bad_fd"
    expect closed_write.written to be 0

    set full to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(full, [1, 2, 3, 4])
    set full_write to SimKpipe.kpipe_write(filled.pipe, huge)
    expect full_write.ok to be no
    expect full_write.reason to be "would_block"
    expect full_write.blocked to be yes
    expect full_write.written to be 0

    set empty to SimKpipe.kpipe_new(4)
    set too_big to SimKpipe.kpipe_write(empty, huge)
    expect too_big.ok to be no
    expect too_big.reason to be "resource_limit"
    expect too_big.written to be 0
    expect too_big.blocked to be no
    expect SimKpipe.kpipe_buffered(too_big.pipe) to be 0
end

test "kpipe-ringbuf: completion byte caps reject aggregate growth and backpressure forged queued writer state"
    import SimKpipe
    set block to SimKpipe.kp_zero_list(KPIPE_MAX_ZERO_LIST)
    set big to block
    while length(big) < KPIPE_MAX_COMPLETION_BYTES
        set big to chain(big, big)
    end
    expect length(big) to be KPIPE_MAX_COMPLETION_BYTES

    set pipe to SimKpipe.kpipe_new(8)
    set pipe.completions to [{
        tid: 5001, kind: READ_END, ok: yes, data: big, count: 0,
        remaining: 0, eof: no, reason: "ok"
    }]
    set second_c to SimKpipe.kpipe_add_completion(pipe, {
        tid: 502, kind: READ_END, ok: yes, data: [1], count: 0,
        remaining: 0, eof: no, reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(second_c) to be 1
    expect second_c.completions_dropped to be 1

    set forged to SimKpipe.kpipe_new(4)
    set forged.completions to [
        {tid: 9000, kind: READ_END, ok: yes, data: big, count: 0, remaining: 0, eof: no, reason: "ok"},
        {tid: 9001, kind: READ_END, ok: yes, data: big, count: 0, remaining: 0, eof: no, reason: "ok"}
    ]
    set forged.write_waiters to [{tid: 77, data: [9], written: 0, offset: 0, validated: yes}]
    set after_forged to SimKpipe.kpipe_service_writers(forged)
    expect SimKpipe.kpipe_write_waiters(after_forged) to be 1
    expect SimKpipe.kpipe_buffered(after_forged) to be 0
    expect SimKpipe.kpipe_completion_count(after_forged) to be 2
    expect after_forged.completions_dropped to be 0
    expect after_forged.woken_writers to be 0
end

test "kpipe-ringbuf: stale half-closed table descriptors cannot authorize completion theft"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set filled to SimKpipe.kpipe_table_write(table, opened.write_fd, [1, 2, 3, 4])
    set table to filled.table
    set waiting to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [9], 301)
    set table to waiting.table
    set closed_w to SimKpipe.kpipe_table_close(table, opened.write_fd)
    set table to closed_w.table
    expect closed_w.ok to be yes
    expect SimKpipe.kpipe_table_lookup(table, opened.write_fd).reason to be "bad_fd"
    expect SimKpipe.kpipe_completion_count(closed_w.pipe) to be 1
    set stolen to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 301)
    expect stolen.ok to be no
    expect stolen.reason to be "bad_fd"
    expect stolen.pipe to be nothing
    expect SimKpipe.kpipe_completion_count(table.pipes[0]) to be 1
    set table to stolen.table
    set closed_r to SimKpipe.kpipe_table_close(table, opened.read_fd)
    set table to closed_r.table
    set retired_take to SimKpipe.kpipe_table_take_completion(table, opened.write_fd, 301)
    expect retired_take.ok to be yes
    expect retired_take.completion.kind to be "write"
    expect retired_take.completion.reason to be "bad_fd"
    set table to retired_take.table
    expect length(table.retired) to be 0
end

test "kpipe-ringbuf: write retries after servicing a parked reader frees pipe capacity"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set pipe to filled.pipe
    set pipe.read_waiters to [{tid: 555, count: 4}]
    set wrote to SimKpipe.kpipe_write(pipe, [9, 8, 7, 6, 5])
    expect wrote.ok to be yes
    expect wrote.written to be 4
    expect wrote.remaining to be 1
    expect wrote.reason to be "partial"
    expect SimKpipe.kpipe_read_waiters(wrote.pipe) to be 0
    expect SimKpipe.kpipe_buffered(wrote.pipe) to be 4
    expect SimKpipe.kpipe_completion_count(wrote.pipe) to be 1
    set reader_done to SimKpipe.kpipe_take_completion(wrote.pipe, 555)
    expect reader_done.ok to be yes
    expect reader_done.completion.data to be [1, 2, 3, 4]

    set small to SimKpipe.kpipe_new(4)
    set sfill to SimKpipe.kpipe_write(small, [1, 2, 3, 4])
    set small to sfill.pipe
    set small.read_waiters to [{tid: 556, count: 2}]
    set swrote to SimKpipe.kpipe_write(small, [7, 8])
    expect swrote.ok to be yes
    expect swrote.written to be 2
    expect swrote.reason to be "ok"
    expect SimKpipe.kpipe_read_waiters(swrote.pipe) to be 0
    expect SimKpipe.kpipe_buffered(swrote.pipe) to be 4
    expect SimKpipe.kpipe_completion_count(swrote.pipe) to be 1
    expect SimKpipe.kpipe_ring_to_list(swrote.pipe.buffer) to be [3, 4, 7, 8]
end

test "kpipe-ringbuf: completions are snapshotted and malformed queued completions are quarantined"
    import SimKpipe
    set payload to [1, 2]
    set record to {
        tid: 601, kind: READ_END, ok: yes, data: payload, count: 2,
        remaining: 0, eof: no, reason: "ok"
    }
    set pipe to SimKpipe.kpipe_new(8)
    set pipe to SimKpipe.kpipe_add_completion(pipe, record)
    expect pipe.completions[0].data to be [1, 2]
    set record.data to [9, 9, 9]
    expect pipe.completions[0].data to be [1, 2]

    set poisoned to SimKpipe.kpipe_new(4)
    set poisoned.completions to [
        {tid: 701, kind: READ_END, ok: 1, data: [], count: 0, remaining: 0, eof: no, reason: "ok"},
        {tid: 702, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0}
    ]
    set bad_take to SimKpipe.kpipe_take_completion(poisoned, 701)
    expect bad_take.ok to be no
    expect bad_take.reason to be "invalid_completion"
    expect SimKpipe.kpipe_completion_count(bad_take.pipe) to be 1
    expect bad_take.pipe.completions_dropped to be 1
    set after_quarantine to SimKpipe.kpipe_take_completion(bad_take.pipe, 701)
    expect after_quarantine.ok to be no
    expect after_quarantine.reason to be "no_result"
    set good_take to SimKpipe.kpipe_take_completion(after_quarantine.pipe, 702)
    expect good_take.ok to be yes
    expect good_take.completion.written to be 1
end

test "kpipe-ringbuf: ring validation rejects tampered bytes even with refreshed trust pointers"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2])
    set ring to written.ring
    set tampered_buffer to SimKpipe.kp_list_set(ring.buffer, 0, 200)
    set ring.buffer to tampered_buffer
    set ring.trusted_buffer to tampered_buffer
    expect SimKpipe.kpipe_ring_capacity(ring) to be 0
    expect SimKpipe.kpipe_ring_write(ring, [3]).reason to be "invalid_ring"

    set bad_chunk_ring to SimKpipe.kpipe_ring_new(KPIPE_BUF + 4)
    set bad_chunk_write to SimKpipe.kpipe_ring_write(bad_chunk_ring, [5, 6, 7])
    set bad_chunk_ring to bad_chunk_write.ring
    set bad_chunk to SimKpipe.kp_list_set(bad_chunk_ring.chunks[0], 0, 256)
    set new_chunks to SimKpipe.kp_list_set(bad_chunk_ring.chunks, 0, bad_chunk)
    set bad_chunk_ring.chunks to new_chunks
    set bad_chunk_ring.trusted_chunks to new_chunks
    expect SimKpipe.kpipe_ring_capacity(bad_chunk_ring) to be 0
end


test "kpipe-ringbuf: authenticated ring seals are recomputed for every mutation"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set zero_hex to "0000000000000000000000000000000000000000000000000000000000000000"
    expect ring.sealed to be yes
    expect ring.digest is not zero_hex to be yes
    expect ring.seal_auth is not zero_hex to be yes
    expect ring.seal to be ring.seal_auth
    expect SimKpipe.kp_ring_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes

    set initial_seal to ring.seal_auth
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3, 4])
    expect written.ok to be yes
    set ring to written.ring
    expect ring.seal_auth is not zero_hex to be yes
    expect ring.seal_auth is not initial_seal to be yes
    expect ring.seal to be ring.seal_auth
    expect SimKpipe.kp_ring_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    set full_seal to ring.seal_auth

    set overflow to SimKpipe.kpipe_ring_write(ring, [5, 6])
    expect overflow.ok to be no
    expect overflow.reason to be "full"
    expect overflow.ring.seal_auth is not zero_hex to be yes
    expect overflow.ring.seal to be overflow.ring.seal_auth
    expect overflow.ring.seal_auth is not full_seal to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(overflow.ring) to be yes
    set ring to overflow.ring

    set drained to SimKpipe.kpipe_ring_read(ring, 4)
    expect drained.ok to be yes
    set ring to drained.ring
    expect ring.seal_auth is not zero_hex to be yes
    expect ring.seal to be ring.seal_auth
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    set read_seal to ring.seal_auth

    set peeked to SimKpipe.kpipe_ring_peek(ring, 1)
    expect peeked.ok to be yes
    expect peeked.count to be 0
    expect peeked.data to be []
    expect peeked.ring.seal_auth to be read_seal
    set empty_read to SimKpipe.kpipe_ring_read(ring, 1)
    expect empty_read.ok to be no
    expect empty_read.reason to be "empty"
    expect SimKpipe.kp_ring_auth_metadata_valid(empty_read.ring) to be yes
    expect empty_read.ring.seal_auth is not read_seal to be yes
    expect ring.seal_auth to be read_seal

    set after_empty to SimKpipe.kpipe_ring_write(empty_read.ring, [9])
    expect after_empty.ok to be yes
    set ring to SimKpipe.kpipe_ring_clear(after_empty.ring)
    expect SimKpipe.kpipe_ring_count(ring) to be 0
    expect ring.seal_auth is not zero_hex to be yes
    expect ring.seal to be ring.seal_auth
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect SimKpipe.kp_ring_valid(ring) to be yes

    set chunked to SimKpipe.kpipe_ring_new(KPIPE_BUF + 10)
    set chunk_written to SimKpipe.kpipe_ring_write(chunked, [1, 2, 3, 4, 5])
    expect chunk_written.ok to be yes
    set chunked to chunk_written.ring
    expect SimKpipe.kp_ring_auth_metadata_valid(chunked) to be yes
    expect chunked.seal_auth is not zero_hex to be yes
    expect chunked.seal to be chunked.seal_auth
    expect SimKpipe.kp_ring_auth_metadata_valid(chunked) to be yes
    set chunk_read to SimKpipe.kpipe_ring_read(chunked, 2)
    expect SimKpipe.kp_ring_auth_metadata_valid(chunk_read.ring) to be yes
    set chunk_cleared to SimKpipe.kpipe_ring_clear(chunk_read.ring)
    expect SimKpipe.kp_ring_auth_metadata_valid(chunk_cleared) to be yes
    expect chunk_cleared.seal to be chunk_cleared.seal_auth
end

test "kpipe-ringbuf: tampering any ring field or byte fails authentication"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3])
    set ring to written.ring
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes

    set bad_buffer to ring
    set tampered to SimKpipe.kp_list_set(ring.buffer, 0, 9)
    set bad_buffer.buffer to tampered
    set bad_buffer.trusted_buffer to tampered
    set bad_buffer.auth_buffer to tampered
    expect SimKpipe.kp_ring_valid(bad_buffer) to be no
    expect SimKpipe.kpipe_ring_capacity(bad_buffer) to be 0
    expect SimKpipe.kpipe_ring_write(bad_buffer, [4]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(bad_buffer, 1).reason to be "invalid_ring"

    set bad_counter to ring
    set bad_counter.writes to 99
    expect SimKpipe.kp_ring_valid(bad_counter) to be no
    expect SimKpipe.kpipe_ring_capacity(bad_counter) to be 0

    set bad_head to ring
    set bad_head.head to 1
    expect SimKpipe.kp_ring_valid(bad_head) to be no

    set bad_high to ring
    set bad_high.high_water to 2
    set bad_high.writes to 7
    expect SimKpipe.kp_ring_valid(bad_high) to be no

    set bad_digest to ring
    set bad_digest.digest to "nothex"
    expect SimKpipe.kp_ring_valid(bad_digest) to be no

    set bad_digest_text to ring
    set last_char to text.slice(ring.digest, 63, 1)
    set replacement to "0"
    if last_char is "0" then
        set replacement to "1"
    end
    set bad_digest_text.digest to text.slice(ring.digest, 0, 63) + replacement
    expect SimKpipe.kp_ring_valid(bad_digest_text) to be no

    set bad_chunk_digests to ring
    set cd_last to text.slice(ring.chunk_digests[0], 63, 1)
    set cd_rep to "0"
    if cd_last is "0" then
        set cd_rep to "2"
    end
    set altered_cd to text.slice(ring.chunk_digests[0], 0, 63) + cd_rep
    set bad_chunk_digests.chunk_digests to SimKpipe.kp_list_set(ring.chunk_digests, 0, altered_cd)
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_chunk_digests) to be no
    expect SimKpipe.kp_ring_valid(bad_chunk_digests) to be no
    expect SimKpipe.kpipe_ring_capacity(bad_chunk_digests) to be 0
    expect SimKpipe.kpipe_ring_write(bad_chunk_digests, [4]).reason to be "invalid_ring"

    set bad_seal to ring
    set seal_last to text.slice(ring.seal, 63, 1)
    set seal_rep to "3"
    if seal_last is "3" then
        set seal_rep to "4"
    end
    set bad_seal.seal to text.slice(ring.seal, 0, 63) + seal_rep
    expect SimKpipe.kp_ring_valid(bad_seal) to be no

    set bad_trust to ring
    set bad_trust.auth_buffer to [0, 0, 0, 0]
    expect SimKpipe.kp_ring_valid(bad_trust) to be no

    set bad_key to ring
    set bad_key.key_handle to "1111111111111111111111111111111111111111111111111111111111111111"
    expect SimKpipe.kp_ring_valid(bad_key) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_key) to be no
    expect SimKpipe.kpipe_ring_capacity(bad_key) to be 0
    expect SimKpipe.kpipe_ring_write(bad_key, [4]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(bad_key, 1).reason to be "invalid_ring"

    set bad_epoch to ring
    set bad_epoch.key_epoch to ring.key_epoch + 1
    expect SimKpipe.kp_ring_valid(bad_epoch) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_epoch) to be no

    set bad_key_id to ring
    set bad_key_id.key_id to ring.key_id + 1
    expect SimKpipe.kp_ring_valid(bad_key_id) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_key_id) to be no

    set bad_ipad to ring
    set bad_ipad.ipad to SimKpipe.kp_zero_list(64)
    expect SimKpipe.kp_ring_valid(bad_ipad) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_ipad) to be no

    set bad_opad to ring
    set bad_opad.opad to SimKpipe.kp_zero_list(64)
    expect SimKpipe.kp_ring_valid(bad_opad) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(bad_opad) to be no

    set chunked to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(KPIPE_BUF + 4), [5, 6, 7]).ring
    expect SimKpipe.kp_ring_valid(chunked) to be yes
    set bad_chunk to chunked
    set chunk_bad to SimKpipe.kp_list_set(chunked.chunks[0], 0, 256)
    set new_chunks to SimKpipe.kp_list_set(chunked.chunks, 0, chunk_bad)
    set bad_chunk.chunks to new_chunks
    set bad_chunk.trusted_chunks to new_chunks
    set bad_chunk.auth_chunks to new_chunks
    expect SimKpipe.kp_ring_valid(bad_chunk) to be no
    expect SimKpipe.kpipe_ring_read(bad_chunk, 1).reason to be "invalid_ring"

    set bad_size to chunked
    set bad_size.capacity to KPIPE_BUF + 5
    expect SimKpipe.kp_ring_valid(bad_size) to be no
end

test "kpipe-ringbuf: failed mutations preserve caller snapshots and keep seals truthful"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set ring to SimKpipe.kpipe_ring_write(ring, [1, 2, 3, 4]).ring
    set snapshot to ring
    set original_seal to ring.seal_auth
    set failed to SimKpipe.kpipe_ring_write(ring, [5])
    expect failed.ok to be no
    expect failed.reason to be "full"
    expect ring.full_count to be 0
    expect ring.seal_auth to be original_seal
    expect SimKpipe.kpipe_ring_to_list(ring) to be [1, 2, 3, 4]
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect failed.ring.full_count to be 1
    expect failed.ring.writes to be 1
    expect failed.ring.count to be 4
    expect SimKpipe.kpipe_ring_to_list(failed.ring) to be [1, 2, 3, 4]
    expect SimKpipe.kp_ring_auth_metadata_valid(failed.ring) to be yes
    expect failed.ring.seal_auth is not original_seal to be yes

    set bad_byte to SimKpipe.kpipe_ring_write(ring, [5, 300])
    expect bad_byte.ok to be no
    expect bad_byte.reason to be "full"
    set not_full to SimKpipe.kpipe_ring_new(4)
    set empty_snapshot to not_full
    set empty_seal to not_full.seal_auth
    set empty_result to SimKpipe.kpipe_ring_read(not_full, 1)
    expect empty_result.ok to be no
    expect empty_result.reason to be "empty"
    expect not_full.empty_count to be 0
    expect not_full.seal_auth to be empty_seal
    expect SimKpipe.kp_ring_auth_metadata_valid(not_full) to be yes
    expect empty_result.ring.empty_count to be 1
    expect SimKpipe.kp_ring_auth_metadata_valid(empty_result.ring) to be yes

    set full_read_ring to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [1, 2, 3, 4]).ring
    set read_snapshot to full_read_ring
    set read_seal to full_read_ring.seal_auth
    set cleared to SimKpipe.kpipe_ring_clear(full_read_ring)
    expect SimKpipe.kpipe_ring_count(cleared) to be 0
    expect full_read_ring.count to be 4
    expect full_read_ring.seal_auth to be read_seal
    expect SimKpipe.kp_ring_auth_metadata_valid(full_read_ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(cleared) to be yes

    set small to SimKpipe.kpipe_ring_new(4)
    set small_bad to SimKpipe.kpipe_ring_write(small, [1, 300])
    expect small_bad.ok to be no
    expect small_bad.reason to be "bad_byte"
    expect small.writes to be 0
    expect small.seal_auth to be small_bad.ring.seal_auth
    expect SimKpipe.kp_ring_auth_metadata_valid(small) to be yes
end


test "kpipe-ringbuf: integer validation rejects float edges and overflow bounds"
    import SimKpipe
    expect SimKpipe.kp_is_integer(1.5) to be no
    expect SimKpipe.kp_is_integer(0 - 1.5) to be no
    expect SimKpipe.kp_is_integer(0) to be yes
    expect SimKpipe.kp_is_integer(-1) to be yes
    expect SimKpipe.kp_is_integer(KPIPE_MAX_SAFE_INT) to be yes
    expect SimKpipe.kp_is_integer(KPIPE_MAX_SAFE_INT + 1) to be no

    set ring to SimKpipe.kpipe_ring_new(4)
    expect SimKpipe.kpipe_ring_peek(ring, 1.5).ok to be no
    expect SimKpipe.kpipe_ring_peek(ring, 1.5).reason to be "bad_count"
    expect SimKpipe.kpipe_ring_peek(ring, 1.5).count to be 0
    set bad_w to SimKpipe.kpipe_ring_write(ring, [1, 2])
    expect bad_w.ok to be yes
    set bad_r to SimKpipe.kpipe_ring_read(bad_w.ring, 1.5)
    expect bad_r.ok to be no
    expect bad_r.reason to be "bad_count"
    expect bad_r.count to be 0
    expect SimKpipe.kpipe_ring_read(bad_w.ring, KPIPE_MAX_SAFE_INT + 1).ok to be no
    expect SimKpipe.kpipe_ring_read(bad_w.ring, KPIPE_MAX_SAFE_INT + 1).reason to be "bad_count"
    expect SimKpipe.kpipe_ring_read(bad_w.ring, KPIPE_MAX_SAFE_INT + 1).count to be 0
end

test "kpipe-ringbuf: reason and unicode boundaries are byte-safe and fail-closed"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    expect SimKpipe.kpipe_close_write_reason(pipe, "café").reason to be "invalid_reason"
    expect pipe.state to be "open"
    expect SimKpipe.kpipe_close_read_reason(pipe, "snow☃").reason to be "invalid_reason"
    expect pipe.state to be "open"
    expect SimKpipe.kpipe_close_write_reason(pipe, "line\nbreak").reason to be "invalid_reason"
    expect pipe.state to be "open"
    set long_reason to "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz0123456789ABCDEF"
    expect SimKpipe.kpipe_close_write_reason(pipe, long_reason).reason to be "invalid_reason"
    expect pipe.state to be "open"
    set with_reason to SimKpipe.kpipe_close_write_reason(pipe, "peer_done")
    expect with_reason.state to be "write_closed"
    expect with_reason.close_reason to be "peer_done"

    set pipe2 to SimKpipe.kpipe_new(4)
    set p2 to pipe2
    set p2.read_waiters to [{tid: 1, kind: "read", count: 1}]
    set p2.completions to [{tid: 1, kind: "read", ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "café"}]
    set drained to SimKpipe.kpipe_read(p2, 1, 1)
    expect drained.ok to be no
    expect drained.reason to be "invalid_completion"
    expect length(drained.pipe.completions) to be 0
end

test "kpipe-ringbuf: completion schema rejects malformed and unknown fields through pipe path"
    import SimKpipe
    set base to SimKpipe.kpipe_new(4)
    set p to base
    set p.read_waiters to [{tid: 1, kind: "read", count: 1}]
    set p.completions to [{tid: 1, kind: "read", ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "ok", extra: 1}]
    set r1 to SimKpipe.kpipe_take_completion_for(p, 1, "read")
    expect r1.ok to be no
    expect r1.reason to be "invalid_completion"
    expect length(r1.pipe.completions) to be 0

    set p2 to SimKpipe.kpipe_new(4)
    set q to p2
    set q.read_waiters to [{tid: 1, kind: "read", count: 1}]
    set q.completions to [{tid: 1, kind: "read", ok: yes, data: [1], count: 2, remaining: 0, eof: no, reason: "ok"}]
    set r2 to SimKpipe.kpipe_take_completion_for(q, 1, "read")
    expect r2.ok to be no
    expect r2.reason to be "invalid_completion"

    set p3 to SimKpipe.kpipe_new(4)
    set w to p3
    set w.read_waiters to [{tid: 1, kind: "read", count: 1}]
    set w.completions to [{tid: 1, kind: "read", ok: yes, data: [300], count: 1, remaining: 0, eof: no, reason: "ok"}]
    set r3 to SimKpipe.kpipe_take_completion_for(w, 1, "read")
    expect r3.ok to be no
    expect r3.reason to be "invalid_completion"

    set p4 to SimKpipe.kpipe_new(4)
    set w2 to p4
    set w2.write_waiters to [{tid: 2, kind: "write", data: [1], written: 0}]
    set w2.completions to [{tid: 2, kind: "write", ok: yes, written: -1, remaining: 0, reason: "ok", signal: 0}]
    set r4 to SimKpipe.kpipe_take_completion_for(w2, 2, "write")
    expect r4.ok to be no
    expect r4.reason to be "invalid_completion"

    set p5 to SimKpipe.kpipe_new(4)
    set w3 to p5
    set w3.write_waiters to [{tid: 2, kind: "write", data: [1], written: 0}]
    set w3.completions to [{tid: 2, kind: "write", ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0, extra: 9}]
    set r5 to SimKpipe.kpipe_take_completion_for(w3, 2, "write")
    expect r5.ok to be no
    expect r5.reason to be "invalid_completion"
end

test "kpipe-ringbuf: invalid completions are rejected and drained from pipe queues"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(4)
    set p to pipe
    set p.read_waiters to [{tid: 1, kind: "read", count: 1}]
    set p.completions to [
        {tid: 1, kind: "read", ok: yes, data: [1], count: 2, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: "read", ok: yes, data: [7], count: 1, remaining: 0, eof: no, reason: "ok"}
    ]
    set res to SimKpipe.kpipe_take_completion_for(p, 1, "read")
    expect res.ok to be yes
    expect res.completion.data to be [7]
    expect res.completion.count to be 1
    expect length(res.pipe.completions) to be 0
    expect res.pipe.completions_dropped >= 1 to be yes
end

test "kpipe-ringbuf: global resource usage and key-wipe table open are fail-closed"
    import SimKpipe
    set usage to SimKpipe.kp_global_resource_usage()
    expect is_record(usage) to be yes
    expect usage.max_rings > 0 to be yes
    expect usage.max_pipes > 0 to be yes
    expect usage.max_waiters > 0 to be yes
    expect usage.max_completions > 0 to be yes
    expect usage.queued_bytes >= 0 to be yes

    if SimKpipe.kp_ring_key_status() is not "ready" then
        expect SimKpipe.kp_ring_key_reinit() to be yes
    end
    expect SimKpipe.kp_ring_key_status() to be "ready"
    expect SimKpipe.kp_ring_key_wipe() to be yes
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be no
    expect opened.reason to be "key_unavailable"
    expect SimKpipe.kp_ring_key_reinit() to be yes
    set opened2 to SimKpipe.kpipe_table_open(table, 4)
    expect opened2.ok to be yes
    expect is_record(opened2.pipe) to be yes
end
test "kpipe-ringbuf: key material is private and wipe reset rotation revoke rings"
    import SimKpipe
    expect SimKpipe.kp_ring_key_status() to be "ready"
    set selftest to SimKpipe.kp_ring_crypto_selftest()
    expect selftest.ok to be yes
    expect selftest.standard_hmac to be yes
    expect selftest.unicode_bytes to be yes
    expect selftest.bounds to be yes
    expect selftest.entropy_parser to be yes
    expect selftest.hmac_text to be yes
    expect selftest.key_ready to be yes
    set ring to SimKpipe.kpipe_ring_new(4)
    expect is_record(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect ring.ipad to be nothing
    expect ring.opad to be nothing
    set wrote to SimKpipe.kpipe_ring_write(ring, [1, 2])
    expect wrote.ok to be yes
    set ring to wrote.ring

    expect SimKpipe.kp_ring_key_wipe() to be yes
    expect SimKpipe.kp_ring_key_status() to be "wiped"
    set wiped_selftest to SimKpipe.kp_ring_crypto_selftest()
    expect wiped_selftest.ok to be yes
    expect wiped_selftest.key_ready to be no
    set i to 0
    while i < 24
        expect SimKpipe.kpipe_ring_new(1) to be nothing
        expect SimKpipe.kp_ring_valid(ring) to be no
        expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be no
        expect SimKpipe.kpipe_ring_capacity(ring) to be 0
        expect SimKpipe.kpipe_ring_write(ring, [9]).reason to be "invalid_ring"
        expect SimKpipe.kpipe_ring_read(ring, 1).reason to be "invalid_ring"
        expect SimKpipe.kpipe_ring_peek(ring, 1).reason to be "invalid_ring"
        expect SimKpipe.kpipe_ring_to_list(ring) to be []
        set i to i + 1
    end
    expect SimKpipe.kp_ring_key_status() to be "wiped"
    set table_before to SimKpipe.kpipe_table_new(2)
    set table_snapshot to SimKpipe.kp_table_copy(table_before)
    set open_wiped to SimKpipe.kpipe_table_open(table_before, 4)
    expect open_wiped.ok to be no
    expect open_wiped.reason to be "key_unavailable"
    expect open_wiped.pipe to be nothing
    expect table_before.created to be 0
    expect table_before.next_fd to be 0
    expect table_before.pipes to be []
    expect table_before.free_read_fds to be []
    expect table_before.free_write_fds to be []
    expect table_before.created to be table_snapshot.created

    expect SimKpipe.kp_ring_key_reset() to be yes
    expect SimKpipe.kp_ring_key_status() to be "reset"
    set reset_selftest to SimKpipe.kp_ring_crypto_selftest()
    expect reset_selftest.ok to be yes
    expect reset_selftest.key_ready to be no
    expect SimKpipe.kpipe_ring_new(4) to be nothing
    expect SimKpipe.kp_ring_valid(ring) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be no
    expect SimKpipe.kpipe_ring_write(ring, [3]).reason to be "invalid_ring"

    expect SimKpipe.kp_ring_key_reinit() to be yes
    expect SimKpipe.kp_ring_key_status() to be "ready"
    set reinit_selftest to SimKpipe.kp_ring_crypto_selftest()
    expect reinit_selftest.ok to be yes
    expect reinit_selftest.key_ready to be yes
    expect SimKpipe.kp_ring_valid(ring) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be no
    expect SimKpipe.kpipe_ring_capacity(ring) to be 0
    expect SimKpipe.kpipe_ring_read(ring, 1).reason to be "invalid_ring"
    set fresh to SimKpipe.kpipe_ring_new(4)
    expect is_record(fresh) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(fresh) to be yes
    expect fresh.key_handle is not ring.key_handle to be yes
    expect fresh.seal_auth is not ring.seal_auth to be yes
    set concurrent_fresh to []
    set i to 0
    while i < 8
        set next_ring to SimKpipe.kpipe_ring_new(2)
        expect is_record(next_ring) to be yes
        expect next_ring.key_handle is not fresh.key_handle to be yes
        set concurrent_fresh to push(concurrent_fresh, next_ring)
        set i to i + 1
    end
    for each check_ring in concurrent_fresh
        expect SimKpipe.kp_ring_valid(check_ring) to be yes
    end
end

test "kpipe-ringbuf: ring key substitution fails authentication and preserves resource accounting"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set other to SimKpipe.kpipe_ring_new(4)
    set usage_before to SimKpipe.kp_global_resource_usage()
    set forged to ring
    set forged.key_handle to other.key_handle
    expect SimKpipe.kp_ring_valid(forged) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(forged) to be no
    expect SimKpipe.kpipe_ring_capacity(forged) to be 0
    expect SimKpipe.kpipe_ring_write(forged, [1, 2]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(forged, 1).reason to be "invalid_ring"
    set usage_after to SimKpipe.kp_global_resource_usage()
    expect usage_after.rings to be usage_before.rings
    expect usage_after.pipes to be usage_before.pipes
    expect SimKpipe.kp_ring_valid(ring) to be yes
    expect SimKpipe.kp_ring_valid(other) to be yes
    set forged_ipad to ring
    set forged_ipad.ipad to [1, 2, 3]
    set forged_ipad.opad to [4, 5, 6]
    expect SimKpipe.kp_ring_valid(forged_ipad) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(forged_ipad) to be no
    expect SimKpipe.kpipe_ring_write(forged_ipad, [1]).reason to be "invalid_ring"
    set usage_final to SimKpipe.kp_global_resource_usage()
    expect usage_final.rings to be usage_before.rings
end

test "kpipe-ringbuf: crypto helpers enforce bounds equality and canonical encoding"
    import SimKpipe
    set h to "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    set h2 to "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdee"
    expect SimKpipe.kp_ct_equal_text(h, h) to be yes
    expect SimKpipe.kp_ct_equal_text(h, h2) to be no
    expect SimKpipe.kp_ct_equal_text(h, "bad") to be no
    expect SimKpipe.kp_ct_equal_text("0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF", h) to be no
    expect SimKpipe.kp_ct_equal_text(nothing, h) to be no
    set hb to hex.decode(h)
    set hb2 to hex.decode(h2)
    expect SimKpipe.kp_ct_equal_bytes(hb, hb) to be yes
    expect SimKpipe.kp_ct_equal_bytes(hb, hb2) to be no
    expect SimKpipe.kp_ct_equal_bytes([1, 2], [1, 2]) to be no
    expect SimKpipe.kp_ct_equal_bytes([1, 2], "bad") to be no

    set selftest to SimKpipe.kp_ring_crypto_selftest()
    expect selftest.standard_hmac to be yes
    expect selftest.unicode_bytes to be yes
    expect selftest.bounds to be yes
    expect selftest.entropy_parser to be yes
    expect selftest.hmac_text to be yes

    expect SimKpipe.kp_u_le_bytes(-1, 1) to be nothing
    expect SimKpipe.kp_u_le_bytes(KPIPE_MAX_SAFE_INT + 1, 8) to be nothing
    expect SimKpipe.kp_u_le_bytes(256, 1) to be nothing
    expect SimKpipe.kp_u_le_bytes(1, 0) to be nothing
    expect SimKpipe.kp_u_le_bytes(1, 9) to be nothing
    expect SimKpipe.kp_u_le_bytes(255, 1) to be [255]
    expect SimKpipe.kp_enc_int(-1) to be nothing
    expect SimKpipe.kp_enc_int(1.5) to be nothing
    expect length(SimKpipe.kp_enc_int(KPIPE_MAX_SAFE_INT)) to be 8
    expect SimKpipe.kp_enc_text(12) to be nothing
    expect SimKpipe.kp_enc_blob("bad") to be nothing
    expect SimKpipe.kp_enc_blob([1, 300]) to be nothing
    expect SimKpipe.kp_enc_text("abc") to be [3, 0, 0, 0, 97, 98, 99]
    expect SimKpipe.kp_enc_blob([1, 2]) to be [2, 0, 0, 0, 1, 2]

    set pipe to SimKpipe.kpipe_new(8)
    set reason64 to "0123456789012345678901234567890123456789012345678901234567890123"
    expect length(reason64) to be 64
    set accepted to SimKpipe.kpipe_add_completion(pipe, {
        tid: 1, kind: WRITE_END, ok: no, written: 0,
        remaining: 2, reason: reason64, signal: 0
    })
    expect SimKpipe.kpipe_completion_count(accepted) to be 1
    expect accepted.completions_dropped to be 0
    set too_long_reason to reason64 + "!"
    set dropped_long to SimKpipe.kpipe_add_completion(accepted, {
        tid: 2, kind: READ_END, ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: too_long_reason
    })
    expect SimKpipe.kpipe_completion_count(dropped_long) to be 1
    expect dropped_long.completions_dropped to be 1
    set dropped_unknown to SimKpipe.kpipe_add_completion(dropped_long, {
        tid: 3, kind: READ_END, ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: "ok", extra: 1
    })
    expect SimKpipe.kpipe_completion_count(dropped_unknown) to be 1
    expect dropped_unknown.completions_dropped to be 2
end

test "kpipe-ringbuf: exported helper failure paths and kind-filtered completion retrieval"
    import SimKpipe
    set zero_hex to "0000000000000000000000000000000000000000000000000000000000000000"
    expect SimKpipe.kp_ring_hex64_ok(zero_hex) to be yes
    expect SimKpipe.kp_ring_hex64_ok("bad") to be no
    expect SimKpipe.kp_valid_tid(0) to be yes
    expect SimKpipe.kp_valid_tid(-1) to be no
    expect SimKpipe.kp_valid_tid("1") to be no
    expect SimKpipe.kp_clamp_byte(0) to be 0
    expect SimKpipe.kp_clamp_byte(255) to be 255
    expect SimKpipe.kp_clamp_byte(256) to be nothing
    expect SimKpipe.kp_clamp_byte(-1) to be nothing
    expect SimKpipe.kp_clamp_byte("1") to be nothing
    expect SimKpipe.kp_sat_add(KPIPE_MAX_SAFE_INT - 2, 5) to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kp_sat_add(1, -5) to be 1
    expect SimKpipe.kp_sat_add("bad", 1) to be 0
    expect SimKpipe.kp_sat_inc(KPIPE_MAX_SAFE_INT) to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kp_counter_valid(0) to be yes
    expect SimKpipe.kp_counter_valid(KPIPE_MAX_SAFE_INT) to be yes
    expect SimKpipe.kp_counter_valid(-1) to be no
    expect SimKpipe.kp_counter_valid(KPIPE_MAX_SAFE_INT + 1) to be no
    expect SimKpipe.kp_counter_valid("1") to be no

    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2}) to be yes
    expect SimKpipe.kp_read_waiter_valid({tid: -1, count: 2}) to be no
    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: -1}) to be no
    expect SimKpipe.kp_read_waiter_valid(nothing) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0, validated: yes}) to be yes
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 2, validated: yes}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [300], written: 0, offset: 0, validated: yes}) to be no
    expect SimKpipe.kp_write_waiter_valid(nothing) to be no
    expect SimKpipe.kp_completion_data_len(nothing) to be 0
    expect SimKpipe.kp_completion_data_len({data: [1, 2]}) to be 2

    set completion to {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "ok"}
    expect SimKpipe.kp_completion_valid(completion) to be yes
    expect SimKpipe.kp_completion_valid({tid: 1, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0}) to be yes
    expect SimKpipe.kp_completion_valid({tid: 1, kind: "bad"}) to be no
    expect SimKpipe.kp_completion_valid(nothing) to be no
    set copied_completion to SimKpipe.kp_completion_copy(completion)
    expect copied_completion.data to be [1]
    expect copied_completion.reason to be "ok"
    expect SimKpipe.kp_completion_copy(nothing) to be nothing

    set ring to SimKpipe.kpipe_ring_new(4)
    expect SimKpipe.kp_ring_valid(ring) to be yes
    expect SimKpipe.kp_ring_valid(nothing) to be no
    set ring to SimKpipe.kpipe_ring_write(ring, [1, 2]).ring
    expect is_list(ring.chunk_digests) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(ring) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(nothing) to be no
    expect SimKpipe.kp_copy_list(nothing) to be []
    expect SimKpipe.kp_copy_list([1, 2]) to be [1, 2]

    set pipe to SimKpipe.kpipe_new(8)
    expect SimKpipe.kp_pipe_valid(pipe) to be yes
    expect SimKpipe.kp_pipe_valid(nothing) to be no
    expect SimKpipe.kp_empty_stats().capacity to be 0
    expect SimKpipe.kp_pipe_completion_bytes(nothing) to be 0
    expect SimKpipe.kp_pipe_completion_bytes(pipe) to be 0
    expect SimKpipe.kp_pipe_waiter_bytes(nothing) to be 0
    expect SimKpipe.kp_pipe_queued_bytes(nothing) to be 0
    expect SimKpipe.kp_waiter_data_len(nothing) to be 0
    expect SimKpipe.kp_waiter_offset(nothing) to be 0
    expect SimKpipe.kp_waiter_offset({data: [1, 2], offset: 9}) to be 2
    expect SimKpipe.kp_waiter_written(nothing) to be 0
    expect SimKpipe.kp_waiter_written({data: [1, 2], written: 9}) to be 2
    expect SimKpipe.kp_waiter_remaining(nothing) to be 0
    expect SimKpipe.kp_completion_fits(nothing, nothing) to be no
    expect SimKpipe.kp_completion_fits(pipe, completion) to be yes
    expect SimKpipe.kp_completion_fits(pipe, {tid: 1, kind: "bad"}) to be no
    expect SimKpipe.kp_completion_fits_replacing(pipe, completion, 0) to be yes
    expect SimKpipe.kp_completion_fits_replacing(nothing, completion, 0) to be no
    expect SimKpipe.kp_completion_exists(pipe, 1) to be no
    expect SimKpipe.kp_pending_tid_exists(pipe, 1) to be no
    expect SimKpipe.kp_pipe_has_pending(pipe) to be no
    set with_completion to SimKpipe.kpipe_add_completion(pipe, completion)
    expect SimKpipe.kp_pipe_has_pending(with_completion) to be yes
    expect SimKpipe.kp_completion_exists(with_completion, 1) to be yes
    expect SimKpipe.kp_pending_tid_exists(with_completion, 1) to be yes
    set bad_added to SimKpipe.kpipe_add_completion(pipe, {tid: 1, kind: "bad"})
    expect bad_added.completions_dropped to be 1
    expect SimKpipe.kpipe_completion_count(bad_added) to be 0

    set kind_pipe to SimKpipe.kpipe_add_completion(pipe, completion)
    set wrong_kind to SimKpipe.kpipe_take_completion_for(kind_pipe, 1, WRITE_END)
    expect wrong_kind.ok to be no
    expect wrong_kind.reason to be "no_result"
    set right_kind to SimKpipe.kpipe_take_completion_for(kind_pipe, 1, READ_END)
    expect right_kind.ok to be yes
    expect right_kind.completion.tid to be 1
    expect SimKpipe.kpipe_take_completion_for(nothing, 1, nothing).reason to be "invalid_pipe"
    expect SimKpipe.kpipe_take_completion_for(right_kind.pipe, 1, nothing).reason to be "no_result"

    set table to SimKpipe.kpipe_table_new(2)
    expect SimKpipe.kp_table_valid(table) to be yes
    expect SimKpipe.kp_table_valid(nothing) to be no
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    expect SimKpipe.kp_table_used_fd(table, opened.read_fd) to be yes
    expect SimKpipe.kp_table_used_fd(table, 100) to be no
    expect SimKpipe.kp_table_used_fd(nothing, 1) to be no
    expect SimKpipe.kp_list_has_value([1, 2], 2) to be yes
    expect SimKpipe.kp_list_has_value([1, 2], 3) to be no
    expect SimKpipe.kp_list_has_value(nothing, 1) to be no
    expect SimKpipe.kp_find_fresh_fd(table, 0, 2, opened.read_fd) to be 2
    expect SimKpipe.kp_find_fresh_fd(nothing, -1, 2, -1) to be -1
    set target to SimKpipe.kp_table_find_target(table, opened.read_fd)
    expect target.found to be yes
    expect target.endpoint to be READ_END
    expect SimKpipe.kp_table_find_target(table, 999).found to be no
    expect SimKpipe.kp_table_find_target(nothing, 1).found to be no
    set released to SimKpipe.kp_release_table_fds(table, opened.pipe)
    expect SimKpipe.kp_list_has_value(released.free_read_fds, opened.read_fd) to be yes
    expect SimKpipe.kp_release_table_fds(nothing, opened.pipe) to be nothing

    expect SimKpipe.kp_enc_text("abc") to be [3, 0, 0, 0, 97, 98, 99]
    expect SimKpipe.kp_enc_blob([1, 2]) to be [2, 0, 0, 0, 1, 2]
    expect SimKpipe.kp_enc_int(1) to be [1, 0, 0, 0, 0, 0, 0, 0]
    expect SimKpipe.kp_u_le_bytes(1, 0) to be nothing
end

test "kpipe-ringbuf: completion and waiter schemas reject malformed fields and unicode reasons"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new(8)
    set valid_read to {
        tid: 1, kind: READ_END, ok: yes, data: [1], count: 1,
        remaining: 0, eof: no, reason: "ok"
    }
    set valid_write to {
        tid: 2, kind: WRITE_END, ok: yes, written: 2,
        remaining: 0, reason: "ok", signal: 0
    }
    expect SimKpipe.kp_completion_valid(valid_read) to be yes
    expect SimKpipe.kp_completion_valid(valid_write) to be yes
    set bad_completions to [
        {tid: 1, kind: READ_END, ok: yes, count: 1, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: no},
        {tid: 1, kind: READ_END, ok: yes, data: [300], count: 1, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 2, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: 1, data: [1], count: 1, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: 1, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "é"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "a\nb"},
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: no, reason: "ok", extra: 1},
        {tid: 1, kind: WRITE_END, ok: yes, remaining: 0, reason: "ok", signal: 0},
        {tid: 1, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok"},
        {tid: 1, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0, eof: no},
        {tid: 1, kind: WRITE_END, ok: yes, written: "1", remaining: 0, reason: "ok", signal: 0},
        {tid: 1, kind: WRITE_END, ok: yes, written: 1, remaining: -1, reason: "ok", signal: 0},
        {tid: 1, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok", signal: -1},
        {tid: -1, kind: WRITE_END, ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0},
        {tid: 1, kind: "bad", ok: yes, written: 1, remaining: 0, reason: "ok", signal: 0}
    ]
    set dropped to 0
    for each bad in bad_completions
        expect SimKpipe.kp_completion_valid(bad) to be no
        set pipe to SimKpipe.kpipe_add_completion(pipe, bad)
        set dropped to dropped + 1
        expect pipe.completions_dropped to be dropped
        expect SimKpipe.kpipe_completion_count(pipe) to be 0
    end
    set pipe to SimKpipe.kpipe_add_completion(pipe, valid_read)
    set pipe to SimKpipe.kpipe_add_completion(pipe, valid_write)
    expect SimKpipe.kpipe_completion_count(pipe) to be 2
    expect SimKpipe.kp_completion_valid({tid: 3, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "eof"}) to be yes
    expect SimKpipe.kp_completion_valid({tid: 4, kind: WRITE_END, ok: no, written: 0, remaining: 3, reason: "0123456789012345678901234567890123456789012345678901234567890123", signal: 0}) to be yes

    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2}) to be yes
    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2, token: "res:waiters:1"}) to be yes
    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2, token: 1}) to be no
    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2, token: ""}) to be no
    expect SimKpipe.kp_read_waiter_valid({tid: 1, count: 2, extra: 1}) to be no
    expect SimKpipe.kp_read_waiter_valid({tid: 1}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0}) to be yes
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0, validated: yes, token: "res:waiters:2"}) to be yes
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0, validated: 1}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0, token: 5}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], written: 0, offset: 0, extra: 1}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1], offset: 0}) to be no
end

test "kpipe-ringbuf: numeric edge cases reject non-finite overflow and fractional values"
    import SimKpipe
    expect SimKpipe.kp_is_integer(1e308) to be no
    expect SimKpipe.kp_is_integer(-1e308) to be no
    expect SimKpipe.kp_is_integer(0.5) to be no
    expect SimKpipe.kp_is_integer(-0.5) to be no
    expect SimKpipe.kp_is_integer(1.5) to be no
    expect SimKpipe.kp_clamp_capacity(3.5) to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kp_clamp_table_capacity(3.5) to be KPIPE_DEFAULT_TABLE_CAPACITY
    expect SimKpipe.kp_u_le_bytes(1.5, 1) to be nothing
    expect SimKpipe.kp_u_le_bytes(1, 1.5) to be nothing
    expect SimKpipe.kp_enc_int(1.5) to be nothing
    set ring to SimKpipe.kpipe_ring_new(4)
    set bad_frac to SimKpipe.kpipe_ring_write(ring, [1, 1.5])
    expect bad_frac.ok to be no
    expect bad_frac.reason to be "bad_byte"
    expect bad_frac.written to be 0
    set bad_big to SimKpipe.kpipe_ring_write(ring, [1, 1e308])
    expect bad_big.ok to be no
    expect bad_big.reason to be "bad_byte"
    expect SimKpipe.kp_sat_add(KPIPE_MAX_SAFE_INT - 2, 5) to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kp_sat_inc(KPIPE_MAX_SAFE_INT) to be KPIPE_MAX_SAFE_INT
end

test "kpipe-ringbuf: global resource accounting tracks waiters completions queued bytes and close release"
    import SimKpipe
    set initial to SimKpipe.kp_global_resource_usage()
    expect initial.rings to be 0
    expect initial.pipes to be 0
    expect initial.waiters to be 0
    expect initial.completions to be 0
    expect initial.queued_bytes to be 0
    expect initial.max_rings to be KPIPE_GLOBAL_MAX_RINGS
    expect initial.max_pipes to be KPIPE_GLOBAL_MAX_PIPES
    expect initial.max_waiters to be KPIPE_GLOBAL_MAX_WAITERS
    expect initial.max_completions to be KPIPE_GLOBAL_MAX_COMPLETIONS
    expect initial.max_queued_bytes to be KPIPE_GLOBAL_MAX_QUEUED_BYTES

    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [1, 2, 3, 4])
    set blocked_write to SimKpipe.kpipe_write_block(filled.pipe, [9, 9, 9], 101)
    expect blocked_write.blocked to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 1
    expect usage.pipes to be 1
    expect usage.waiters to be 1
    expect usage.completions to be 0
    expect usage.queued_bytes to be 3
    set read_result to SimKpipe.kpipe_read(blocked_write.pipe, 4)
    expect read_result.ok to be yes
    expect read_result.pipe.completion_tokens is not nothing to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be 0
    expect usage.completions to be 1
    expect usage.queued_bytes to be 0
    set taken to SimKpipe.kpipe_take_completion(read_result.pipe, 101)
    expect taken.ok to be yes
    expect taken.completion.kind to be WRITE_END
    expect taken.completion.written to be 3
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.completions to be 0
    expect usage.queued_bytes to be 0
    set drained to SimKpipe.kpipe_read(taken.pipe, 4)
    expect drained.ok to be yes
    expect drained.data to be [9, 9, 9]
    set blocked_read to SimKpipe.kpipe_read_block(drained.pipe, 2, 202)
    expect blocked_read.blocked to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be 1
    expect usage.queued_bytes to be 0
    set wrote to SimKpipe.kpipe_write(blocked_read.pipe, [5, 6])
    expect wrote.ok to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be 0
    expect usage.completions to be 1
    expect usage.queued_bytes to be 2
    set taken_read to SimKpipe.kpipe_take_completion(wrote.pipe, 202)
    expect taken_read.ok to be yes
    expect taken_read.completion.kind to be READ_END
    expect taken_read.completion.data to be [5, 6]
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.completions to be 0
    expect usage.queued_bytes to be 0
    set closed_r to SimKpipe.kpipe_close_read(taken_read.pipe)
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 1
    expect usage.pipes to be 1
    set closed_w to SimKpipe.kpipe_close_write(closed_r.pipe)
    expect closed_w.ok to be yes
    expect SimKpipe.kpipe_is_closed(closed_w.pipe) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    expect usage.waiters to be 0
    expect usage.completions to be 0
    expect usage.queued_bytes to be 0
    set closed_again to SimKpipe.kpipe_close_write(closed_w.pipe)
    expect closed_again.ok to be no
    expect closed_again.reason to be "already_closed"
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0

    set bad_pipe to SimKpipe.kpipe_new(4)
    set bad_filled to SimKpipe.kpipe_write(bad_pipe, [1, 2, 3, 4])
    set bad_waiter to SimKpipe.kpipe_write_block(bad_filled.pipe, [7, 8], 303)
    expect bad_waiter.blocked to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be 1
    expect usage.queued_bytes to be 2
    set poisoned_entry to bad_waiter.pipe.write_waiters[0]
    set poisoned_entry.data to [7, 300]
    set poisoned_pipe to bad_waiter.pipe
    set poisoned_pipe.write_waiters to SimKpipe.kp_list_set(poisoned_pipe.write_waiters, 0, poisoned_entry)
    set freed_bad to SimKpipe.kpipe_read(poisoned_pipe, 4)
    expect freed_bad.ok to be yes
    expect freed_bad.data to be [1, 2, 3, 4]
    set serviced_bad to freed_bad.pipe
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be 0
    expect usage.completions to be 1
    expect usage.queued_bytes to be 0
    set bad_taken to SimKpipe.kpipe_take_completion(serviced_bad, 303)
    expect bad_taken.ok to be yes
    expect bad_taken.completion.ok to be no
    expect bad_taken.completion.reason to be "bad_byte"
    set bad_closed_r to SimKpipe.kpipe_close_read(bad_taken.pipe)
    set bad_closed_w to SimKpipe.kpipe_close_write(bad_closed_r.pipe)
    expect SimKpipe.kpipe_is_closed(bad_closed_w.pipe) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    expect usage.waiters to be 0
    expect usage.completions to be 0
    expect usage.queued_bytes to be 0

    set bad_fd_pipe to SimKpipe.kpipe_new_with_fds(4, 2, 2)
    expect SimKpipe.kpipe_is_closed(bad_fd_pipe) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    expect SimKpipe.kpipe_close_read(bad_fd_pipe).reason to be "already_closed"
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    set non_int_pipe to SimKpipe.kpipe_new_with_fds(4, "0", 1)
    expect SimKpipe.kpipe_is_closed(non_int_pipe) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
end

test "kpipe-ringbuf: retired entry cleanup after invalid completion releases descriptors"
    import SimKpipe
    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    set table to opened.table
    set with_completion to SimKpipe.kpipe_add_completion(opened.pipe, {
        tid: 55, kind: READ_END, ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: "ok"
    })
    expect SimKpipe.kpipe_completion_count(with_completion) to be 1
    set poisoned_completion to with_completion.completions[0]
    set poisoned_completion.ok to 1
    set poisoned_pipe to with_completion
    set poisoned_pipe.completions to SimKpipe.kp_list_set(poisoned_pipe.completions, 0, poisoned_completion)
    set table.pipes to SimKpipe.kp_list_set(table.pipes, opened.index, poisoned_pipe)
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 1
    expect usage.pipes to be 1
    expect usage.completions to be 1
    set close_r to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect close_r.ok to be yes
    set table to close_r.table
    expect length(table.retired) to be 0
    set close_w to SimKpipe.kpipe_table_close(table, opened.write_fd)
    expect close_w.ok to be yes
    set table to close_w.table
    expect length(table.retired) to be 1
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    expect usage.completions to be 1
    set bad_take to SimKpipe.kpipe_table_take_completion(table, opened.read_fd, 55)
    expect bad_take.ok to be no
    expect bad_take.reason to be "invalid_completion"
    expect length(bad_take.table.retired) to be 0
    expect bad_take.table.free_read_fds to be [opened.read_fd]
    expect bad_take.table.free_write_fds to be [opened.write_fd]
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be 0
    expect usage.pipes to be 0
    expect usage.completions to be 0
    set again to SimKpipe.kpipe_table_take_completion(bad_take.table, opened.read_fd, 55)
    expect again.ok to be no
    expect again.reason to be "bad_fd"
    set reopened to SimKpipe.kpipe_table_open(bad_take.table, 4)
    expect reopened.ok to be yes
    expect reopened.read_fd to be opened.read_fd
    expect reopened.write_fd to be opened.write_fd
end

test "kpipe-ringbuf: repeated key wipe reset reinit cycles revoke old rings and renew fresh rings"
    import SimKpipe
    expect SimKpipe.kp_ring_key_status() to be "ready"
    set revoked_rings to []
    set final_fresh to nothing
    set last_key to ""
    set cycle to 0
    while cycle < 3
        set old_ring to SimKpipe.kpipe_ring_new(4)
        expect is_record(old_ring) to be yes
        if cycle > 0 then
            expect old_ring.key_handle is not last_key to be yes
        end
        set revoked_rings to push(revoked_rings, old_ring)
        expect SimKpipe.kp_ring_key_wipe() to be yes
        expect SimKpipe.kp_ring_key_status() to be "wiped"
        expect SimKpipe.kp_ring_valid(old_ring) to be no
        expect SimKpipe.kp_ring_auth_metadata_valid(old_ring) to be no
        expect SimKpipe.kpipe_ring_write(old_ring, [9]).reason to be "invalid_ring"
        set attempt to 0
        while attempt < 12
            expect SimKpipe.kpipe_ring_new(2) to be nothing
            expect SimKpipe.kp_ring_key_status() to be "wiped"
            set attempt to attempt + 1
        end
        set table_cycle to SimKpipe.kpipe_table_new(2)
        set open_attempt to 0
        while open_attempt < 4
            set denied to SimKpipe.kpipe_table_open(table_cycle, 4)
            expect denied.ok to be no
            expect denied.reason to be "key_unavailable"
            expect denied.pipe to be nothing
            expect table_cycle.created to be 0
            expect table_cycle.next_fd to be 0
            expect table_cycle.pipes to be []
            set open_attempt to open_attempt + 1
        end
        expect SimKpipe.kp_ring_crypto_selftest().key_ready to be no
        expect SimKpipe.kp_ring_key_reset() to be yes
        expect SimKpipe.kp_ring_key_status() to be "reset"
        expect SimKpipe.kpipe_ring_new(2) to be nothing
        expect SimKpipe.kp_ring_crypto_selftest().key_ready to be no
        expect SimKpipe.kp_ring_valid(old_ring) to be no
        expect SimKpipe.kp_ring_key_reinit() to be yes
        expect SimKpipe.kp_ring_key_status() to be "ready"
        expect SimKpipe.kp_ring_crypto_selftest().key_ready to be yes
        expect SimKpipe.kp_ring_valid(old_ring) to be no
        expect SimKpipe.kpipe_ring_write(old_ring, [cycle, cycle + 1]).ok to be no
        expect SimKpipe.kpipe_ring_write(old_ring, [cycle, cycle + 1]).reason to be "invalid_ring"
        set fresh to SimKpipe.kpipe_ring_new(4)
        expect is_record(fresh) to be yes
        expect fresh.key_handle is not old_ring.key_handle to be yes
        set written to SimKpipe.kpipe_ring_write(fresh, [cycle, cycle + 1])
        expect written.ok to be yes
        expect SimKpipe.kp_ring_valid(written.ring) to be yes
        set drained to SimKpipe.kpipe_ring_read(written.ring, 2)
        expect drained.data to be [cycle, cycle + 1]
        expect SimKpipe.kp_ring_valid(drained.ring) to be yes
        if cycle < 2 then
            set revoked_rings to push(revoked_rings, fresh)
        else
            set final_fresh to fresh
        end
        set last_key to fresh.key_handle
        set cycle to cycle + 1
    end
    for each retired in revoked_rings
        expect SimKpipe.kp_ring_valid(retired) to be no
        expect SimKpipe.kp_ring_auth_metadata_valid(retired) to be no
        expect SimKpipe.kpipe_ring_read(retired, 1).reason to be "invalid_ring"
    end
    expect SimKpipe.kp_ring_valid(final_fresh) to be yes
    expect SimKpipe.kp_ring_auth_metadata_valid(final_fresh) to be yes
end

test "kpipe-ringbuf: global ring quota caps standalone rings and blocks pipe creation"
    import SimKpipe
    set rings to []
    set i to 0
    while i < KPIPE_GLOBAL_MAX_RINGS
        set ring to SimKpipe.kpipe_ring_new(1)
        expect is_record(ring) to be yes
        set rings to push(rings, ring)
        set i to i + 1
    end
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_RINGS
    expect usage.pipes to be 0
    expect SimKpipe.kpipe_ring_new(1) to be nothing
    expect SimKpipe.kpipe_new(1) to be nothing
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_RINGS
    expect usage.pipes to be 0
    expect SimKpipe.kp_ring_valid(rings[0]) to be yes
    expect SimKpipe.kp_ring_valid(rings[KPIPE_GLOBAL_MAX_RINGS - 1]) to be yes
end

test "kpipe-ringbuf: global pipe quota releases on close without double release"
    import SimKpipe
    set pipes to []
    set i to 0
    while i < KPIPE_GLOBAL_MAX_PIPES
        set pipe to SimKpipe.kpipe_new(1)
        expect is_record(pipe) to be yes
        set pipes to push(pipes, pipe)
        set i to i + 1
    end
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_PIPES
    expect usage.pipes to be KPIPE_GLOBAL_MAX_PIPES
    expect SimKpipe.kpipe_new(1) to be nothing
    set victim to pipes[0]
    set closed_r to SimKpipe.kpipe_close_read(victim)
    expect closed_r.ok to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_PIPES
    expect usage.pipes to be KPIPE_GLOBAL_MAX_PIPES
    set closed_w to SimKpipe.kpipe_close_write(closed_r.pipe)
    expect closed_w.ok to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_PIPES - 1
    expect usage.pipes to be KPIPE_GLOBAL_MAX_PIPES - 1
    set stale_r to SimKpipe.kpipe_close_read(victim)
    expect stale_r.ok to be yes
    set stale_w to SimKpipe.kpipe_close_write(stale_r.pipe)
    expect stale_w.ok to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_PIPES - 1
    expect usage.pipes to be KPIPE_GLOBAL_MAX_PIPES - 1
    set replacement to SimKpipe.kpipe_new(1)
    expect is_record(replacement) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be KPIPE_GLOBAL_MAX_PIPES
    expect usage.pipes to be KPIPE_GLOBAL_MAX_PIPES
end

test "kpipe-ringbuf: copy-on-write snapshots isolate rings pipes tables and completions"
    import SimKpipe
    set ring0 to SimKpipe.kpipe_ring_new(4)
    set ring1 to SimKpipe.kpipe_ring_write(ring0, [1, 2, 3])
    expect ring1.ok to be yes
    expect SimKpipe.kpipe_ring_count(ring0) to be 0
    expect SimKpipe.kpipe_ring_count(ring1.ring) to be 3
    set ring2 to SimKpipe.kpipe_ring_read(ring1.ring, 2)
    expect ring2.data to be [1, 2]
    expect SimKpipe.kpipe_ring_count(ring1.ring) to be 3
    expect SimKpipe.kpipe_ring_count(ring2.ring) to be 1
    set ring3 to SimKpipe.kpipe_ring_clear(ring2.ring)
    expect SimKpipe.kpipe_ring_count(ring2.ring) to be 1
    expect SimKpipe.kpipe_ring_count(ring3) to be 0
    expect SimKpipe.kp_ring_valid(ring0) to be yes
    expect SimKpipe.kp_ring_valid(ring1.ring) to be yes
    expect SimKpipe.kp_ring_valid(ring2.ring) to be yes

    set pipe0 to SimKpipe.kpipe_new(4)
    set pipe1 to SimKpipe.kpipe_write(pipe0, [4, 5])
    expect pipe1.ok to be yes
    expect SimKpipe.kpipe_buffered(pipe0) to be 0
    expect SimKpipe.kpipe_buffered(pipe1.pipe) to be 2
    set pipe2 to SimKpipe.kpipe_read(pipe1.pipe, 1)
    expect pipe2.data to be [4]
    expect SimKpipe.kpipe_buffered(pipe1.pipe) to be 2
    expect SimKpipe.kpipe_buffered(pipe2.pipe) to be 1
    set completion to {
        tid: 901, kind: READ_END, ok: yes, data: [], count: 0,
        remaining: 0, eof: no, reason: "ok"
    }
    set pipe3 to SimKpipe.kpipe_add_completion(pipe2.pipe, completion)
    expect SimKpipe.kpipe_completion_count(pipe2.pipe) to be 0
    expect SimKpipe.kpipe_completion_count(pipe3) to be 1
    set pipe4 to SimKpipe.kpipe_take_completion(pipe3, 901)
    expect pipe4.ok to be yes
    expect SimKpipe.kpipe_completion_count(pipe3) to be 1
    expect SimKpipe.kpipe_completion_count(pipe4.pipe) to be 0
    expect SimKpipe.kp_pipe_valid(pipe0) to be yes
    expect SimKpipe.kp_pipe_valid(pipe1.pipe) to be yes
    expect SimKpipe.kp_pipe_valid(pipe2.pipe) to be yes
    expect SimKpipe.kp_pipe_valid(pipe3) to be yes

    set table0 to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table0, 4)
    expect opened.ok to be yes
    expect SimKpipe.kpipe_table_count(table0) to be 0
    expect SimKpipe.kpipe_table_count(opened.table) to be 1
    set table_write to SimKpipe.kpipe_table_write(opened.table, opened.write_fd, [6, 7])
    expect table_write.ok to be yes
    expect SimKpipe.kpipe_buffered(opened.pipe) to be 0
    expect SimKpipe.kpipe_buffered(table_write.table.pipes[0]) to be 2
    expect SimKpipe.kpipe_buffered(table_write.pipe) to be 2
    expect SimKpipe.kp_table_valid(table0) to be yes
    expect SimKpipe.kp_table_valid(opened.table) to be yes
    expect SimKpipe.kp_table_valid(table_write.table) to be yes
    set table_close to SimKpipe.kpipe_table_close(table_write.table, opened.write_fd)
    expect table_close.ok to be yes
    expect length(table_write.table.pipes) to be 1
    expect table_write.table.pipes[0].write_open to be yes
    expect table_close.table.pipes[0].write_open to be no
end

test "kpipe-ringbuf: exported new helpers fail closed on malformed inputs"
    import SimKpipe
    expect SimKpipe.kp_pipe_copy(nothing) to be nothing
    expect SimKpipe.kp_table_copy(nothing) to be nothing
    expect SimKpipe.kp_ring_auth_metadata_valid(nothing) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid({kind: "kpipe_ring"}) to be no
    expect SimKpipe.kp_completion_keys_exact(nothing, []) to be no
    expect SimKpipe.kp_completion_keys_exact({a: 1}, "bad") to be no
    expect SimKpipe.kp_completion_keys_exact({a: 1}, ["a", "b"]) to be no
    expect SimKpipe.kp_completion_keys_exact({a: 1}, ["a", "a"]) to be no
    expect SimKpipe.kp_completion_keys_exact({a: 1}, ["a"]) to be yes
    expect SimKpipe.kp_completion_keys_exact({a: 1, b: 2}, ["a"]) to be no
    expect SimKpipe.kp_completion_keys_exact({a: 1}, [1]) to be no
    expect SimKpipe.kp_global_resource_usage().rings to be 0
    expect SimKpipe.kp_is_integer(nothing) to be no
    expect SimKpipe.kp_is_integer("1") to be no
    expect SimKpipe.kp_is_integer([1]) to be no
    expect SimKpipe.kp_is_integer(yes) to be no
    expect SimKpipe.kp_clamp_positive(0, 9) to be 9
    expect SimKpipe.kp_clamp_positive(-2, 9) to be 9
    expect SimKpipe.kp_clamp_positive("4", 9) to be 9
    expect SimKpipe.kp_clamp_positive(4, 9) to be 4
    expect SimKpipe.kp_ensure_count(nothing) to be 0
    expect SimKpipe.kp_ensure_count(-5) to be 0
    expect SimKpipe.kp_ensure_count(3.5) to be 0
    expect SimKpipe.kp_ensure_count(KPIPE_MAX_SAFE_INT) to be KPIPE_MAX_CAPACITY
    set empty_table to SimKpipe.kpipe_table_new(2)
    expect SimKpipe.kpipe_table_take_completion(empty_table, 0, 1).reason to be "bad_fd"
    expect SimKpipe.kpipe_table_lookup(nothing, 0).reason to be "invalid_table"
    expect SimKpipe.kpipe_table_stats(nothing).pipes to be 0
end

test "kpipe-ringbuf: huge counts clamp to capacity without slicing past payloads"
    import SimKpipe
    expect SimKpipe.kp_ensure_count(0.5) to be 0
    expect SimKpipe.kp_ensure_count(-0.5) to be 0
    expect SimKpipe.kp_ensure_count(KPIPE_MAX_CAPACITY) to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kp_ensure_count(KPIPE_MAX_CAPACITY + 1) to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kp_ensure_count(KPIPE_MAX_SAFE_INT) to be KPIPE_MAX_CAPACITY
    expect SimKpipe.kp_bytes_valid_range_clamped([1, 2, 3], KPIPE_MAX_SAFE_INT, KPIPE_MAX_SAFE_INT) to be yes
    expect SimKpipe.kp_bytes_valid_range_clamped([1, 2, 300], KPIPE_MAX_SAFE_INT - 1, 2) to be yes
    expect SimKpipe.kp_bytes_valid_range_clamped([1, 2, 300], 1, 2) to be no
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [7, 8, 9])
    expect written.ok to be yes
    set readback to SimKpipe.kpipe_ring_read(written.ring, KPIPE_MAX_SAFE_INT)
    expect readback.ok to be yes
    expect readback.data to be [7, 8, 9]
    expect SimKpipe.kpipe_ring_count(readback.ring) to be 0
    set readback_again to SimKpipe.kpipe_ring_read(written.ring, KPIPE_MAX_SAFE_INT)
    expect readback_again.data to be [7, 8, 9]
    set p to SimKpipe.kpipe_new(4)
    set pw to SimKpipe.kpipe_write(p, [1, 2, 3])
    expect pw.ok to be yes
    set pr to SimKpipe.kpipe_read(pw.pipe, KPIPE_MAX_SAFE_INT)
    expect pr.ok to be yes
    expect pr.data to be [1, 2, 3]
end

test "kpipe-ringbuf: alias-preserving tamper fails payload authentication and copies are deep"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2, 3, 4])
    set ring to written.ring
    set tampered to ring
    set bad_buffer to SimKpipe.kp_list_set(ring.buffer, 0, 99)
    set tampered.buffer to bad_buffer
    set tampered.trusted_buffer to bad_buffer
    set tampered.auth_buffer to bad_buffer
    expect SimKpipe.kp_ring_valid(tampered) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(tampered) to be no
    expect SimKpipe.kp_ring_core_valid(tampered) to be no
    expect SimKpipe.kpipe_ring_capacity(tampered) to be 0
    expect SimKpipe.kpipe_ring_write(tampered, [1]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(tampered, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_peek(tampered, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_to_list(tampered) to be []
    expect SimKpipe.kp_ring_copy(tampered) to be nothing
    expect SimKpipe.kp_ring_valid(ring) to be yes

    set chunk_write to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(KPIPE_BUF + 10), [7, 8, 9])
    set cring to chunk_write.ring
    set ctampered to cring
    set bad_chunk to SimKpipe.kp_list_set(cring.chunks[0], 0, 255)
    set new_chunks to SimKpipe.kp_list_set(cring.chunks, 0, bad_chunk)
    set ctampered.chunks to new_chunks
    set ctampered.trusted_chunks to new_chunks
    set ctampered.auth_chunks to new_chunks
    expect SimKpipe.kp_ring_valid(ctampered) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(ctampered) to be no
    expect SimKpipe.kp_ring_core_valid(ctampered) to be no
    expect SimKpipe.kpipe_ring_capacity(ctampered) to be 0
    expect SimKpipe.kp_ring_copy(ctampered) to be nothing

    set copied to SimKpipe.kp_ring_copy(ring)
    expect is_record(copied) to be yes
    expect SimKpipe.kp_ring_core_valid(copied) to be yes
    expect SimKpipe.kp_ring_valid(copied) to be yes
    expect copied.buffer to be [1, 2, 3, 4]
    expect copied.chunk_digests to be ring.chunk_digests
    expect copied.trusted_buffer is copied.buffer to be yes
    expect copied.auth_buffer is copied.buffer to be yes
    expect SimKpipe.kpipe_ring_to_list(copied) to be [1, 2, 3, 4]
    set copied_edit to copied
    set edited_buffer to SimKpipe.kp_list_set(copied.buffer, 0, 55)
    set copied_edit.buffer to edited_buffer
    set copied_edit.trusted_buffer to edited_buffer
    set copied_edit.auth_buffer to edited_buffer
    expect SimKpipe.kp_ring_valid(copied_edit) to be no
    expect SimKpipe.kp_ring_valid(copied) to be yes
    expect SimKpipe.kp_ring_valid(ring) to be yes
    expect SimKpipe.kpipe_ring_to_list(ring) to be [1, 2, 3, 4]
    set ccopy to SimKpipe.kp_ring_copy(cring)
    expect is_record(ccopy) to be yes
    expect ccopy.chunks to be cring.chunks
    expect ccopy.chunks[0] to be cring.chunks[0]
    expect ccopy.chunk_digests to be cring.chunk_digests
    expect SimKpipe.kp_ring_valid(ccopy) to be yes
    expect SimKpipe.kp_ring_valid(cring) to be yes
end

test "kpipe-ringbuf: failed ring construction does not grow retained key entries"
    import SimKpipe
    expect SimKpipe.kp_ring_key_status() to be "ready"
    set initial to SimKpipe.kp_ring_key_stats()
    expect initial.entries to be 0
    expect initial.max_entries to be KPIPE_RING_MAX_KEY_ENTRIES
    set rings to []
    set i to 0
    while i < KPIPE_GLOBAL_MAX_RINGS
        set ring to SimKpipe.kpipe_ring_new(1)
        expect is_record(ring) to be yes
        set rings to push(rings, ring)
        set i to i + 1
    end
    set full_stats to SimKpipe.kp_ring_key_stats()
    expect full_stats.entries to be KPIPE_GLOBAL_MAX_RINGS
    expect full_stats.counter to be KPIPE_GLOBAL_MAX_RINGS
    set attempt to 0
    while attempt < 16
        expect SimKpipe.kpipe_ring_new(1) to be nothing
        set attempt to attempt + 1
    end
    set after_ring_stats to SimKpipe.kp_ring_key_stats()
    expect after_ring_stats.entries to be full_stats.entries
    expect after_ring_stats.counter to be full_stats.counter
    set attempt to 0
    while attempt < 8
        expect SimKpipe.kpipe_new(1) to be nothing
        set attempt to attempt + 1
    end
    set after_pipe_stats to SimKpipe.kp_ring_key_stats()
    expect after_pipe_stats.entries to be full_stats.entries
    expect after_pipe_stats.counter to be full_stats.counter
    expect SimKpipe.kp_global_resource_usage().rings to be KPIPE_GLOBAL_MAX_RINGS
    expect SimKpipe.kp_global_resource_usage().pipes to be 0
end

test "kpipe-ringbuf: entropy acquisition is size bounded and rejects untrusted paths"
    import SimKpipe
    expect SimKpipe.kp_ring_entropy_read_path(nothing).ok to be no
    expect SimKpipe.kp_ring_entropy_read_path(nothing).reason to be "bad_entropy_path"
    expect SimKpipe.kp_ring_entropy_read_path("").ok to be no
    expect SimKpipe.kp_ring_entropy_read_path("").reason to be "bad_entropy_path"
    expect SimKpipe.kp_ring_entropy_read_path(123).ok to be no
    expect SimKpipe.kp_ring_entropy_read_path(123).reason to be "bad_entropy_path"

    set valid to SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/uuid")
    expect valid.ok to be yes
    expect valid.reason to be "ok"
    expect is_text(valid.value) to be yes
    expect length(valid.value) to be 36

    set oversized to SimKpipe.kp_ring_entropy_read_path("/etc/passwd")
    expect oversized.ok to be no
    expect oversized.reason to be "entropy_too_large"

    set directory_path to SimKpipe.kp_ring_entropy_read_path("/tmp")
    expect directory_path.ok to be no
    expect directory_path.reason to be "entropy_source_untrusted"

    set symlink_path to SimKpipe.kp_ring_entropy_read_path("/proc/self/exe")
    expect symlink_path.ok to be no
    expect symlink_path.reason to be "entropy_source_untrusted"

    set missing_path to SimKpipe.kp_ring_entropy_read_path("/rbos-kpipe-missing-entropy-source")
    expect missing_path.ok to be no
    expect missing_path.reason to be "entropy_source_untrusted"

    set weak to SimKpipe.kp_ring_entropy_read_path("/etc/hostname")
    expect weak.ok to be no
    expect weak.reason to be "weak_entropy"
end

test "kpipe-ringbuf: resource ledger stores reservation metadata and validates releases"
    import SimKpipe
    set initial to SimKpipe.kp_global_resource_usage()
    set ring_token to SimKpipe.kp_resource_allocate("rings", 4, 0)
    expect is_text(ring_token) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be initial.rings + 4
    expect usage.queued_bytes to be initial.queued_bytes
    expect SimKpipe.kp_resource_release("rings", ring_token, 0) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be initial.rings
    expect SimKpipe.kp_resource_release("rings", ring_token, 0) to be no
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.rings to be initial.rings

    set waiter_token to SimKpipe.kp_resource_allocate("waiters", 3, 7)
    expect is_text(waiter_token) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be initial.waiters + 3
    expect usage.queued_bytes to be initial.queued_bytes + 7
    expect SimKpipe.kp_resource_release("waiters", waiter_token, 6) to be no
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be initial.waiters + 3
    expect usage.queued_bytes to be initial.queued_bytes + 7
    expect SimKpipe.kp_resource_release("pipes", waiter_token, 7) to be no
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be initial.waiters + 3
    expect usage.queued_bytes to be initial.queued_bytes + 7
    expect SimKpipe.kp_resource_release("waiters", waiter_token, 7) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.waiters to be initial.waiters
    expect usage.queued_bytes to be initial.queued_bytes

    set completion_token to SimKpipe.kp_resource_allocate("completions", 2, 5)
    expect is_text(completion_token) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.completions to be initial.completions + 2
    expect usage.queued_bytes to be initial.queued_bytes + 5
    expect SimKpipe.kp_resource_release("completions", completion_token, 5) to be yes
    set usage to SimKpipe.kp_global_resource_usage()
    expect usage.completions to be initial.completions
    expect usage.queued_bytes to be initial.queued_bytes

    expect SimKpipe.kp_resource_allocate("rings", 0, 0) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", -1, 0) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", 1, -1) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", 1.5, 0) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", "1", 0) to be nothing
    expect SimKpipe.kp_resource_allocate("bogus", 1, 0) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", KPIPE_GLOBAL_MAX_RINGS + 1, 0) to be nothing
    expect SimKpipe.kp_resource_allocate("rings", 1, KPIPE_GLOBAL_MAX_QUEUED_BYTES + 1) to be nothing
    expect SimKpipe.kp_resource_release("rings", "res:rings:99999", 0) to be no
end

test "kpipe-ringbuf: completion and write waiter cross-field invariants are enforced"
    import SimKpipe
    set bad_completions to [
        {tid: 1, kind: READ_END, ok: yes, data: [1], count: 1, remaining: 0, eof: yes, reason: "eof"},
        {tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 1, eof: yes, reason: "eof"},
        {tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "ok"},
        {tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: no, reason: "eof"},
        {tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: no, reason: "custom"},
        {tid: 1, kind: READ_END, ok: no, data: [1], count: 1, remaining: 0, eof: no, reason: "bad_byte"},
        {tid: 1, kind: READ_END, ok: no, data: [], count: 0, remaining: 0, eof: yes, reason: "bad_byte"},
        {tid: 1, kind: READ_END, ok: no, data: [], count: 0, remaining: 0, eof: no, reason: "ok"},
        {tid: 1, kind: READ_END, ok: no, data: [], count: 0, remaining: 2, eof: no, reason: "bad_byte"},
        {tid: 1, kind: WRITE_END, ok: yes, written: 0, remaining: 0, reason: "ok", signal: 7},
        {tid: 1, kind: WRITE_END, ok: yes, written: 0, remaining: 0, reason: "ok", signal: SIGPIPE},
        {tid: 1, kind: WRITE_END, ok: yes, written: 0, remaining: 1, reason: "ok", signal: 0},
        {tid: 1, kind: WRITE_END, ok: yes, written: 0, remaining: 0, reason: "bad_byte", signal: 0},
        {tid: 1, kind: WRITE_END, ok: no, written: 0, remaining: 1, reason: "broken_pipe", signal: 0},
        {tid: 1, kind: WRITE_END, ok: no, written: 0, remaining: 1, reason: "bad_fd", signal: SIGPIPE},
        {tid: 1, kind: WRITE_END, ok: no, written: 0, remaining: 1, reason: "ok", signal: 0}
    ]
    for each bad in bad_completions
        expect SimKpipe.kp_completion_valid(bad) to be no
    end
    expect SimKpipe.kp_completion_valid({
        tid: 1, kind: READ_END, ok: yes, data: [], count: 0,
        remaining: 0, eof: yes, reason: "eof"
    }) to be yes
    expect SimKpipe.kp_completion_valid({
        tid: 1, kind: READ_END, ok: yes, data: [1, 2], count: 2,
        remaining: 3, eof: no, reason: "ok"
    }) to be yes
    expect SimKpipe.kp_completion_valid({
        tid: 1, kind: READ_END, ok: no, data: [], count: 0,
        remaining: 0, eof: no, reason: "bad_byte"
    }) to be yes
    expect SimKpipe.kp_completion_valid({
        tid: 1, kind: WRITE_END, ok: no, written: 1, remaining: 2,
        reason: "broken_pipe", signal: SIGPIPE
    }) to be yes
    expect SimKpipe.kp_completion_valid({
        tid: 1, kind: WRITE_END, ok: no, written: 0, remaining: 2,
        reason: "bad_fd", signal: 0
    }) to be yes

    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 1, offset: 1, validated: yes}) to be yes
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 0, offset: 1, validated: yes}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 2, offset: 1, validated: yes}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 1, offset: 2, validated: yes}) to be no
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 0}) to be yes
    expect SimKpipe.kp_write_waiter_valid({tid: 1, data: [1, 2], written: 1}) to be no

    set pipe to SimKpipe.kpipe_new(4)
    set with_bad to SimKpipe.kpipe_add_completion(pipe, {tid: 9, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "not_eof"})
    expect SimKpipe.kpipe_completion_count(with_bad) to be 0
    expect with_bad.completions_dropped to be 1
end

test "kpipe-ringbuf: bounded key counters and monotonic reinit epochs"
    import SimKpipe
    expect SimKpipe.kp_counter_inc_bounded(KPIPE_MAX_SAFE_INT) to be nothing
    expect SimKpipe.kp_counter_inc_bounded(KPIPE_MAX_SAFE_INT - 1) to be KPIPE_MAX_SAFE_INT
    expect SimKpipe.kp_counter_inc_bounded(0) to be 1
    expect SimKpipe.kp_counter_inc_bounded(-1) to be nothing
    expect SimKpipe.kp_counter_inc_bounded(1.5) to be nothing
    expect SimKpipe.kp_counter_inc_bounded("1") to be nothing
    set before_stats to SimKpipe.kp_ring_key_stats()
    expect before_stats.epoch >= 1 to be yes
    expect SimKpipe.kp_ring_key_reinit() to be yes
    set after_stats to SimKpipe.kp_ring_key_stats()
    expect after_stats.epoch to be before_stats.epoch + 1
    expect after_stats.counter to be 0
    expect after_stats.entries to be 0
end

test "kpipe-ringbuf: edge/failure coverage for ring constructor and basic accessors"
    import SimKpipe
    set bad_cap_ring to SimKpipe.kpipe_ring_new("bad")
    expect bad_cap_ring is nothing to be no
    expect is_record(bad_cap_ring) to be yes
    expect bad_cap_ring.capacity to be KPIPE_DEFAULT_CAPACITY

    set float_ring to SimKpipe.kpipe_ring_new(2.5)
    expect is_record(float_ring) to be yes
    expect float_ring.capacity to be KPIPE_DEFAULT_CAPACITY

    set made to SimKpipe.kpipe_ring_make(-1)
    expect is_record(made) to be yes
    expect made.capacity to be KPIPE_DEFAULT_CAPACITY

    set def_ring to SimKpipe.kpipe_ring_new_default()
    expect is_record(def_ring) to be yes
    expect def_ring.capacity to be KPIPE_DEFAULT_CAPACITY
    expect SimKpipe.kpipe_ring_is_empty(def_ring) to be yes
    expect SimKpipe.kpipe_ring_is_full(def_ring) to be no

    expect SimKpipe.kpipe_ring_capacity(nothing) to be 0
    expect SimKpipe.kpipe_ring_count(nothing) to be 0
    expect SimKpipe.kpipe_ring_free(nothing) to be 0
    expect SimKpipe.kpipe_ring_is_empty(nothing) to be no
    expect SimKpipe.kpipe_ring_is_full(nothing) to be no
    expect SimKpipe.kpipe_ring_to_list(nothing) to be []
    expect SimKpipe.kpipe_ring_clear(nothing) to be nothing

    set cleared to SimKpipe.kpipe_ring_clear(def_ring)
    expect SimKpipe.kpipe_ring_count(cleared) to be 0
    expect SimKpipe.kpipe_ring_to_list(cleared) to be []
end

test "kpipe-ringbuf: edge/failure coverage for ring read write peek and byte helpers"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)

    set bad_write to SimKpipe.kpipe_ring_write(nothing, [1])
    expect bad_write.ok to be no
    expect bad_write.reason to be "invalid_ring"

    set bad_data to SimKpipe.kpipe_ring_write(ring, "abc")
    expect bad_data.ok to be no
    expect bad_data.reason to be "bad_data"
    expect SimKpipe.kpipe_ring_count(bad_data.ring) to be 0

    set bad_read to SimKpipe.kpipe_ring_read(nothing, 1)
    expect bad_read.ok to be no
    expect bad_read.reason to be "invalid_ring"

    set neg_read to SimKpipe.kpipe_ring_read(ring, -1)
    expect neg_read.ok to be no
    expect neg_read.reason to be "bad_count"
    expect neg_read.count to be 0
    expect neg_read.data to be []

    set bad_peek to SimKpipe.kpipe_ring_peek(nothing, 1)
    expect bad_peek.data to be []
    expect bad_peek.count to be 0

    set neg_peek to SimKpipe.kpipe_ring_peek(ring, -1)
    expect neg_peek.ok to be no
    expect neg_peek.reason to be "bad_count"
    expect neg_peek.data to be []
    expect neg_peek.count to be 0

    set wb to SimKpipe.kpipe_ring_write_byte(ring, 9)
    expect wb.ok to be yes
    set ring2 to wb.ring
    expect SimKpipe.kpipe_ring_to_list(ring2) to be [9]

    set rb1 to SimKpipe.kpipe_ring_read_byte(ring2)
    expect rb1.ok to be yes
    expect rb1.byte to be 9
    expect rb1.reason to be "ok"

    set rb2 to SimKpipe.kpipe_ring_read_byte(rb1.ring)
    expect rb2.ok to be no
    expect rb2.byte to be nothing
    expect rb2.reason to be "empty"

    set bad_wb to SimKpipe.kpipe_ring_write_byte(ring, 256)
    expect bad_wb.ok to be no
    expect bad_wb.reason to be "bad_byte"
end

test "kpipe-ringbuf: edge/failure coverage for pipe constructors and accessors"
    import SimKpipe
    set bad_pipe to SimKpipe.kpipe_new("bad")
    expect bad_pipe is nothing to be no
    expect is_record(bad_pipe) to be yes
    expect bad_pipe.capacity to be KPIPE_DEFAULT_CAPACITY

    set made to SimKpipe.kpipe_make(-5)
    expect is_record(made) to be yes
    expect made.capacity to be KPIPE_DEFAULT_CAPACITY

    set p to SimKpipe.kpipe_new(8)
    expect SimKpipe.kpipe_capacity(p) to be 8
    expect SimKpipe.kpipe_buffered(p) to be 0
    expect SimKpipe.kpipe_free(p) to be 8
    expect SimKpipe.kpipe_is_empty(p) to be yes
    expect SimKpipe.kpipe_is_full(p) to be no
    expect SimKpipe.kpipe_read_open(p) to be yes
    expect SimKpipe.kpipe_write_open(p) to be yes
    expect SimKpipe.kpipe_is_closed(p) to be no
    expect SimKpipe.kpipe_read_waiters(p) to be 0
    expect SimKpipe.kpipe_write_waiters(p) to be 0
    expect SimKpipe.kpipe_completion_count(p) to be 0

    expect SimKpipe.kpipe_capacity(nothing) to be 0
    expect SimKpipe.kpipe_buffered(nothing) to be 0
    expect SimKpipe.kpipe_free(nothing) to be 0
    expect SimKpipe.kpipe_is_empty(nothing) to be no
    expect SimKpipe.kpipe_is_full(nothing) to be no
    expect SimKpipe.kpipe_read_open(nothing) to be no
    expect SimKpipe.kpipe_write_open(nothing) to be no
    expect SimKpipe.kpipe_is_closed(nothing) to be no
    expect SimKpipe.kpipe_read_waiters(nothing) to be 0
    expect SimKpipe.kpipe_write_waiters(nothing) to be 0
    expect SimKpipe.kpipe_completion_count(nothing) to be 0
    expect SimKpipe.kpipe_stats(nothing).capacity to be 0

    set bad_fds to SimKpipe.kpipe_new_with_fds(4, 1, 1)
    expect is_record(bad_fds) to be yes
    expect bad_fds.closed to be yes
    expect bad_fds.read_open to be no
    expect bad_fds.write_open to be no

    set ok_fds to SimKpipe.kpipe_new_with_fds(4, 10, 11)
    expect ok_fds.read_fd to be 10
    expect ok_fds.write_fd to be 11
    expect ok_fds.closed to be no
end

test "kpipe-ringbuf: edge/failure coverage for pipe read write close and completion paths"
    import SimKpipe
    set p to SimKpipe.kpipe_new(2)

    set bad_write to SimKpipe.kpipe_write(nothing, [1])
    expect bad_write.ok to be no
    expect bad_write.reason to be "invalid_pipe"

    set bad_read to SimKpipe.kpipe_read(nothing, 1, 1)
    expect bad_read.ok to be no
    expect bad_read.reason to be "invalid_pipe"

    set bad_nb_read to SimKpipe.kpipe_read_nonblock(nothing, 1)
    expect bad_nb_read.ok to be no
    expect bad_nb_read.reason to be "invalid_pipe"

    set bad_nb_write to SimKpipe.kpipe_write_nonblock(nothing, [1])
    expect bad_nb_write.ok to be no
    expect bad_nb_write.reason to be "invalid_pipe"

    set bad_block_read to SimKpipe.kpipe_read_block(nothing, 1, 1)
    expect bad_block_read.ok to be no
    expect bad_block_read.reason to be "invalid_pipe"

    set bad_block_write to SimKpipe.kpipe_write_block(nothing, [1], 1)
    expect bad_block_write.ok to be no
    expect bad_block_write.reason to be "invalid_pipe"

    set bad_take to SimKpipe.kpipe_take_completion(nothing, 1)
    expect bad_take.ok to be no
    expect bad_take.reason to be "invalid_pipe"

    set bad_take_for to SimKpipe.kpipe_take_completion_for(nothing, 1, READ_END)
    expect bad_take_for.ok to be no
    expect bad_take_for.reason to be "invalid_pipe"

    set p2 to SimKpipe.kpipe_new(2)
    set closed_read_result to SimKpipe.kpipe_close_read(p2)
    expect closed_read_result.ok to be yes
    set closed_read to closed_read_result.pipe
    expect SimKpipe.kpipe_read_open(closed_read) to be no
    set closed_write_result to SimKpipe.kpipe_close_write(closed_read)
    expect closed_write_result.ok to be yes
    set closed_write to closed_write_result.pipe
    expect SimKpipe.kpipe_write_open(closed_write) to be no
    expect SimKpipe.kpipe_is_closed(closed_write) to be yes
    set close_again to SimKpipe.kpipe_close_write(closed_write)
    expect close_again.ok to be no
    expect close_again.reason to be "already_closed"

    set p3 to SimKpipe.kpipe_new(2)
    set cr_result to SimKpipe.kpipe_close_read_reason(p3, "eof")
    expect cr_result.close_reason to be "eof"
    set cr to cr_result.pipe
    expect SimKpipe.kpipe_read_open(cr) to be no
    set cw_result to SimKpipe.kpipe_close_write_reason(cr, "done")
    expect cw_result.close_reason to be "done"
    set cw to cw_result.pipe
    expect SimKpipe.kpipe_write_open(cw) to be no

    set bad_reason_read to SimKpipe.kpipe_close_read_reason(SimKpipe.kpipe_new(2), 123)
    expect bad_reason_read.ok to be no
    expect bad_reason_read.reason to be "invalid_reason"
    expect SimKpipe.kpipe_read_open(bad_reason_read.pipe) to be yes
    set bad_reason_write to SimKpipe.kpipe_close_write_reason(SimKpipe.kpipe_new(2), 123)
    expect bad_reason_write.ok to be no
    expect bad_reason_write.reason to be "invalid_reason"
    expect SimKpipe.kpipe_write_open(bad_reason_write.pipe) to be yes

    set stats to SimKpipe.kpipe_stats(SimKpipe.kpipe_new(3))
    expect stats.capacity to be 3
    expect stats.buffered to be 0
    expect stats.read_waiters to be 0
end

test "kpipe-ringbuf: edge/failure coverage for pipe service and table APIs"
    import SimKpipe
    set bad_service_readers to SimKpipe.kpipe_service_readers(nothing)
    expect bad_service_readers to be nothing
    set bad_service_writers to SimKpipe.kpipe_service_writers(nothing)
    expect bad_service_writers to be nothing
    set bad_service_closed to SimKpipe.kpipe_service_closed(nothing)
    expect bad_service_closed to be nothing
    set bad_service_pending to SimKpipe.kpipe_service_pending(nothing)
    expect bad_service_pending to be nothing
    set bad_add_completion to SimKpipe.kpipe_add_completion(nothing, {tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "eof"})
    expect bad_add_completion to be nothing

    set p to SimKpipe.kpipe_new(2)
    set serviced to SimKpipe.kpipe_service_pending(p)
    expect is_record(serviced) to be yes
    expect SimKpipe.kpipe_completion_count(serviced) to be 0

    set bad_table_new to SimKpipe.kpipe_table_new(-1)
    expect is_record(bad_table_new) to be yes
    expect bad_table_new.capacity to be KPIPE_DEFAULT_TABLE_CAPACITY

    expect SimKpipe.kpipe_table_count(nothing) to be 0
    expect SimKpipe.kpipe_table_lookup(nothing, 0).ok to be no
    expect SimKpipe.kpipe_table_stats(nothing).capacity to be 0

    set table to SimKpipe.kpipe_table_new(4)
    expect SimKpipe.kpipe_table_count(table) to be 0
    set opened to SimKpipe.kpipe_table_open(table, 2)
    expect opened.ok to be yes
    set table2 to opened.table
    set read_fd to opened.read_fd
    set write_fd to opened.write_fd

    set bad_lookup to SimKpipe.kpipe_table_lookup(table2, 999999)
    expect bad_lookup.ok to be no
    expect bad_lookup.reason to be "bad_fd"

    set bad_write to SimKpipe.kpipe_table_write(table2, 999999, [1])
    expect bad_write.ok to be no
    expect bad_write.reason to be "bad_fd"

    set bad_read to SimKpipe.kpipe_table_read(table2, 999999, 1)
    expect bad_read.ok to be no
    expect bad_read.reason to be "bad_fd"

    set bad_close to SimKpipe.kpipe_table_close(table2, 999999)
    expect bad_close.ok to be no
    expect bad_close.reason to be "bad_fd"

    set bad_take to SimKpipe.kpipe_table_take_completion(table2, 999999, 1)
    expect bad_take.ok to be no
    expect bad_take.reason to be "bad_fd"

    set bad_wb to SimKpipe.kpipe_table_write_block(table2, 999999, [1], 1)
    expect bad_wb.ok to be no
    expect bad_wb.reason to be "bad_fd"

    set bad_rb to SimKpipe.kpipe_table_read_block(table2, 999999, 1, 1)
    expect bad_rb.ok to be no
    expect bad_rb.reason to be "bad_fd"

    set w to SimKpipe.kpipe_table_write(table2, write_fd, [7])
    expect w.ok to be yes
    set table3 to w.table
    set r to SimKpipe.kpipe_table_read(table3, read_fd, 1)
    expect r.ok to be yes
    expect r.data to be [7]
    set table4 to r.table

    set c1 to SimKpipe.kpipe_table_close(table4, write_fd)
    expect c1.ok to be yes
    set table5 to c1.table
    set c2 to SimKpipe.kpipe_table_close(table5, read_fd)
    expect c2.ok to be yes
    set table6 to c2.table
    expect SimKpipe.kpipe_table_count(table6) to be 0
    set stats to SimKpipe.kpipe_table_stats(table6)
    expect stats.capacity to be 4
    expect stats.open_fds to be 0
end

test "kpipe-ringbuf: edge/failure coverage for reason validation helper"
    import SimKpipe
    expect SimKpipe.kp_reason_valid("ok") to be yes
    expect SimKpipe.kp_reason_valid("") to be yes
    expect SimKpipe.kp_reason_valid("a-b_c.0!~") to be yes
    expect SimKpipe.kp_reason_valid(123) to be no
    expect SimKpipe.kp_reason_valid(nothing) to be no
    expect SimKpipe.kp_reason_valid(["ok"]) to be no
    expect SimKpipe.kp_reason_valid("bad\nreason") to be no
    expect SimKpipe.kp_reason_valid("bad\treason") to be no
    expect SimKpipe.kp_reason_valid("café") to be no
    expect SimKpipe.kp_reason_valid("abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz0123456789AB") to be yes
    expect SimKpipe.kp_reason_valid("abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz0123456789ABC") to be no
end

test "kpipe-ringbuf: edge/failure coverage for uncovered public helpers"
    import SimKpipe

    expect SimKpipe.kp_ring_hex64_nonzero("0000000000000000000000000000000000000000000000000000000000000000") to be no
    expect SimKpipe.kp_ring_hex64_nonzero("zzzz") to be no
    expect SimKpipe.kp_ring_hex64_nonzero(nothing) to be no

    expect SimKpipe.kp_enc_flag(yes) is nothing to be no
    expect SimKpipe.kp_enc_flag(no) is nothing to be no
    expect SimKpipe.kp_enc_flag("yes") to be nothing

    expect SimKpipe.kp_bytes_append([1, 2], [3]) to be [1, 2, 3]
    expect SimKpipe.kp_bytes_append("x", [1]) to be nothing
    expect SimKpipe.kp_bytes_append([1], nothing) to be nothing

    expect SimKpipe.kp_ring_flag_text(yes) to be "1"
    expect SimKpipe.kp_ring_flag_text(no) to be "0"
    expect SimKpipe.kp_ring_flag_text(1) to be nothing

    expect SimKpipe.kp_ring_scalar_text(nothing) to be nothing
    expect SimKpipe.kp_ring_scalar_text({}) to be nothing
    set ring to SimKpipe.kpipe_ring_new(4)
    expect is_text(SimKpipe.kp_ring_scalar_text(ring)) to be yes

    expect SimKpipe.kp_ring_scalar_valid(nothing) to be no
    expect SimKpipe.kp_ring_scalar_valid({kind: "kpipe_ring"}) to be no
    expect SimKpipe.kp_ring_scalar_valid(ring) to be yes

    expect SimKpipe.kp_ring_storage_bytes_valid(nothing) to be no
    expect SimKpipe.kp_ring_storage_bytes_valid(ring) to be yes

    expect SimKpipe.kp_ring_digests_shape_valid(nothing) to be no
    expect SimKpipe.kp_ring_digests_shape_valid(ring) to be yes

    expect SimKpipe.kp_ring_copy_list(nothing) to be []
    expect SimKpipe.kp_ring_copy_list([1, 2, 3]) to be [1, 2, 3]

    set ck to SimKpipe.kp_ring_cache_key(ring, 4)
    expect is_text(ck) to be yes
    set ck2 to SimKpipe.kp_ring_cache_key(ring, 4)
    expect ck2 to be ck

    expect SimKpipe.kp_ring_chunks_canonical(nothing, 4) to be no
    expect SimKpipe.kp_ring_chunks_canonical(ring, 4) to be yes
    expect SimKpipe.kp_ring_chunks_canonical(ring, 8) to be no

    expect SimKpipe.kp_completion_has_unknown_fields({tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "eof"}) to be no
    expect SimKpipe.kp_completion_has_unknown_fields({tid: 1, kind: READ_END, ok: yes, data: [], count: 0, remaining: 0, eof: yes, reason: "eof", extra: 1}) to be yes
    expect SimKpipe.kp_completion_has_unknown_fields(nothing) to be yes

    expect SimKpipe.kp_ring_shape_valid(nothing) to be no
    expect SimKpipe.kp_ring_shape_valid(ring) to be yes

    set rtoken to SimKpipe.kp_ring_resource_token(ring)
    expect is_text(rtoken) to be yes
    expect SimKpipe.kp_ring_resource_token(nothing) to be nothing

    set pipe to SimKpipe.kpipe_new(4)
    set ptoken to SimKpipe.kp_pipe_resource_token(pipe)
    expect is_text(ptoken) to be yes
    expect SimKpipe.kp_pipe_resource_token(nothing) to be nothing

    expect SimKpipe.kp_ring_free_trusted(nothing) to be 0
    expect SimKpipe.kp_ring_free_trusted(ring) to be SimKpipe.kpipe_ring_free(ring)

    set wa to SimKpipe.kp_ring_write_at_core(ring, [1, 2], 0)
    expect wa.ok to be yes
    expect wa.written to be 2
    set wa_bad to SimKpipe.kp_ring_write_at_core(nothing, [1], 0)
    expect wa_bad.ok to be no
    expect wa_bad.reason to be "invalid_ring"

    set rd to SimKpipe.kp_ring_read_core(wa.ring, 1)
    expect rd.ok to be yes
    expect rd.data to be [1]
    set rd_bad to SimKpipe.kp_ring_read_core(nothing, 1)
    expect rd_bad.ok to be no
    expect rd_bad.reason to be "invalid_ring"

    set pk to SimKpipe.kp_ring_peek_core(rd.ring, 1)
    expect pk.ok to be yes
    expect pk.data to be [2]
    set pk_bad to SimKpipe.kp_ring_peek_core(nothing, 1)
    expect pk_bad.ok to be no
    expect pk_bad.reason to be "invalid_ring"

    set cl to SimKpipe.kp_ring_clear_core(pk.ring)
    expect SimKpipe.kpipe_ring_count(cl) to be 0
    set cl_bad to SimKpipe.kp_ring_clear_core(nothing)
    expect cl_bad to be nothing

    set p2 to SimKpipe.kpipe_new(4)
    set added to SimKpipe.kp_pipe_add_completion_core(p2, {tid: 1, kind: READ_END, ok: yes, data: [9], count: 1, remaining: 0, eof: no, reason: "ok"})
    expect is_record(added) to be yes
    expect SimKpipe.kpipe_completion_count(added) to be 1
    set add_bad to SimKpipe.kp_pipe_add_completion_core(nothing, {tid: 1, kind: READ_END, ok: yes, data: [9], count: 1, remaining: 0, eof: no, reason: "ok"})
    expect add_bad to be nothing

    set sr to SimKpipe.kp_pipe_service_readers_core(p2)
    expect is_record(sr) to be yes
    expect SimKpipe.kp_pipe_service_readers_core(nothing) to be nothing

    set sw to SimKpipe.kp_pipe_service_writers_core(p2)
    expect is_record(sw) to be yes
    expect SimKpipe.kp_pipe_service_writers_core(nothing) to be nothing

    set sc to SimKpipe.kp_pipe_service_closed_core(p2)
    expect is_record(sc) to be yes
    expect SimKpipe.kp_pipe_service_closed_core(nothing) to be nothing

    set sp to SimKpipe.kp_pipe_service_pending_core(p2)
    expect is_record(sp) to be yes
    expect SimKpipe.kp_pipe_service_pending_core(nothing) to be nothing

    set d_ring to SimKpipe.kpipe_ring_new(4)
    set destroyed to SimKpipe.kpipe_ring_destroy(d_ring)
    expect destroyed to be yes
    expect SimKpipe.kpipe_ring_destroy(nothing) to be no
end

test "kpipe-ringbuf: validation order survives closed endpoints and bounded writes"
    import SimKpipe

    set ring to SimKpipe.kpipe_ring_new(4)
    set filled to SimKpipe.kpipe_ring_write(ring, [1, 2, 3, 4])
    set ring to filled.ring
    set ineligible_bad to SimKpipe.kpipe_ring_write(ring, [5, 6, 300])
    expect ineligible_bad.ok to be no
    expect ineligible_bad.reason to be "full"
    expect ineligible_bad.written to be 0
    expect SimKpipe.kpipe_ring_to_list(ineligible_bad.ring) to be [1, 2, 3, 4]

    set byte_bad to SimKpipe.kpipe_ring_write_byte(SimKpipe.kpipe_ring_new(4), 1.5)
    expect byte_bad.ok to be no
    expect byte_bad.reason to be "bad_byte"
    expect SimKpipe.kpipe_ring_count(byte_bad.ring) to be 0
    set byte_missing to SimKpipe.kpipe_ring_read_byte(nothing)
    expect byte_missing.ok to be no
    expect byte_missing.reason to be "invalid_ring"

    set closed_write to SimKpipe.kpipe_close_write(SimKpipe.kpipe_new(4)).pipe
    set bad_closed to SimKpipe.kpipe_write(closed_write, [1.5])
    expect bad_closed.reason to be "bad_byte"
    expect bad_closed.signal to be 0
    expect bad_closed.pipe.last_reason to be "bad_byte"
    set bad_block to SimKpipe.kpipe_write_block(closed_write, "not_a_list", 19)
    expect bad_block.reason to be "bad_data"
    expect SimKpipe.kpipe_write_waiters(bad_block.pipe) to be 0

    set broken_read to SimKpipe.kpipe_new(4)
    set broken_read.read_open to no
    set no_signal to SimKpipe.kpipe_write(broken_read, [7, 300])
    expect no_signal.reason to be "bad_byte"
    expect no_signal.signal to be 0
    expect no_signal.pipe.sigpipe_pending to be 0
    set did_signal to SimKpipe.kpipe_write(broken_read, [7])
    expect did_signal.reason to be "broken_pipe"
    expect did_signal.signal to be SIGPIPE
    expect did_signal.pipe.sigpipe_pending to be 1

    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    expect opened.ok to be yes
    set table to opened.table
    set closed_peer to SimKpipe.kpipe_table_close(table, opened.read_fd)
    expect closed_peer.ok to be yes
    set table to closed_peer.table
    set bad_table_write to SimKpipe.kpipe_table_write_block(table, opened.write_fd, [1.5], 21)
    expect bad_table_write.reason to be "bad_byte"
    expect bad_table_write.blocked to be no
    expect bad_table_write.signal to be 0
    expect bad_table_write.table.sigpipes to be 0
    expect SimKpipe.kpipe_table_stats(bad_table_write.table).sigpipes to be 0

    set odd_table to SimKpipe.kpipe_table_new(2.5)
    expect odd_table.capacity to be KPIPE_DEFAULT_TABLE_CAPACITY
    expect SimKpipe.kpipe_table_count(odd_table) to be 0
    expect SimKpipe.kpipe_table_lookup(odd_table, "fd").reason to be "bad_fd"
    expect SimKpipe.kpipe_table_stats(odd_table).capacity to be KPIPE_DEFAULT_TABLE_CAPACITY
    expect SimKpipe.kpipe_take_completion_for(SimKpipe.kpipe_new(4), 1, "invalid").ok to be no
end

test "kpipe-ringbuf: recomputed fingerprint and raw key fields cannot bypass ring auth"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [1, 2])
    set ring to written.ring

    set forged to ring
    set forged.count to 1
    set forged._auth to "0000000000000000000000000000000000000000000000000000000000000000"
    set content to hash.sha256(forged.buffer)
    set meta_ok to to_text([
        keys(forged),
        is_text(forged.kind), is_text(forged.key_handle),
        is_number(forged.key_epoch), is_number(forged.key_id),
        is_number(forged.capacity), is_number(forged.chunk_size),
        forged.kind, forged.key_handle, forged.key_epoch, forged.key_id,
        forged.capacity, forged.chunked, forged.chunk_size,
        forged.sealed, forged.head, forged.tail, forged.count,
        forged.high_water, forged.writes, forged.reads,
        forged.bytes_written, forged.bytes_read, forged.full_count,
        forged.empty_count, forged.read_wraps, forged.write_wraps,
        forged.chunk_digests, is_list(forged.chunk_digests),
        is_list(forged.trusted_buffer), is_list(forged.auth_buffer),
        is_list(forged.trusted_chunks), is_list(forged.auth_chunks),
        forged.digest, forged.seal_auth, forged.seal
    ])
    set forged._auth to hash.sha256(meta_ok + "|" + content)
    expect SimKpipe.kp_ring_valid(forged) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(forged) to be no
    expect SimKpipe.kpipe_ring_write(forged, [3]).reason to be "invalid_ring"

    set raw_key_ring to ring
    set raw_key_ring.key to ring.key_handle
    expect SimKpipe.kp_ring_scalar_valid(raw_key_ring) to be no
    expect SimKpipe.kp_ring_valid(raw_key_ring) to be no

    set secret_ring to ring
    set secret_ring.secret to "0000000000000000000000000000000000000000000000000000000000000000"
    expect SimKpipe.kp_ring_scalar_valid(secret_ring) to be no
    expect SimKpipe.kp_ring_valid(secret_ring) to be no
end

test "kpipe-ringbuf: public ring records and stats expose handles but not secret material"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_new(4)
    set written to SimKpipe.kpipe_ring_write(ring, [7, 8])
    set ring to written.ring
    expect is_text(ring.key_handle) to be yes
    expect length(ring.key_handle) to be 64
    expect SimKpipe.kp_ring_hex64_nonzero(ring.key_handle) to be yes
    expect ring.key is nothing to be yes
    expect ring.secret is nothing to be yes
    expect ring.ipad is nothing to be yes
    expect ring.opad is nothing to be yes
    set found_secret_field to no
    for each k in keys(ring)
        if k is "key" or k is "secret" or k is "ipad" or k is "opad" then
            set found_secret_field to yes
        end
    end
    expect found_secret_field to be no
    set scalar to SimKpipe.kp_ring_scalar_text(ring)
    expect is_text(scalar) to be yes
    expect scalar is not ring.key_handle to be yes
    set stats to SimKpipe.kp_ring_key_stats()
    expect stats.key is nothing to be yes
    expect stats.secret is nothing to be yes
    expect stats.ipad is nothing to be yes
    expect stats.opad is nothing to be yes
end

test "kpipe-ringbuf: malformed counts and offsets fail without mutating ring or pipe"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [1, 2, 3]).ring
    set seal to ring.seal_auth
    for each bad in [nothing, -1, 1.5, KPIPE_MAX_SAFE_INT + 1]
        set rr to SimKpipe.kpipe_ring_read(ring, bad)
        expect rr.ok to be no
        expect rr.reason to be "bad_count"
        expect rr.count to be 0
        expect rr.data to be []
        expect rr.ring.seal_auth to be seal
        expect SimKpipe.kpipe_ring_count(rr.ring) to be 3
        expect SimKpipe.kpipe_ring_to_list(rr.ring) to be [1, 2, 3]

        set pk to SimKpipe.kpipe_ring_peek(ring, bad)
        expect pk.ok to be no
        expect pk.reason to be "bad_count"
        expect pk.count to be 0
        expect pk.data to be []
        expect pk.ring.seal_auth to be seal
        expect SimKpipe.kpipe_ring_count(pk.ring) to be 3

        set wr to SimKpipe.kp_ring_write_at(ring, [9], bad)
        expect wr.ok to be no
        expect wr.reason to be "bad_offset"
        expect wr.written to be 0
        expect wr.ring.seal_auth to be seal
        expect SimKpipe.kpipe_ring_count(wr.ring) to be 3
        expect SimKpipe.kpipe_ring_to_list(wr.ring) to be [1, 2, 3]
    end

    set pipe to SimKpipe.kpipe_new(4)
    set filled to SimKpipe.kpipe_write(pipe, [4, 5])
    set pipe to filled.pipe
    set pipe_seal to pipe.buffer.seal_auth
    for each bad in [nothing, -1, 1.5, KPIPE_MAX_SAFE_INT + 1]
        set pr to SimKpipe.kpipe_read(pipe, bad, 41)
        expect pr.ok to be no
        expect pr.reason to be "bad_count"
        expect pr.count to be 0
        expect pr.remaining to be 2
        expect pr.pipe.buffer.seal_auth to be pipe_seal
        expect SimKpipe.kpipe_buffered(pr.pipe) to be 2
        expect SimKpipe.kpipe_read_waiters(pr.pipe) to be 0

        set pbr to SimKpipe.kpipe_read_block(pipe, bad, 41)
        expect pbr.ok to be no
        expect pbr.reason to be "bad_count"
        expect pbr.blocked to be no
        expect SimKpipe.kpipe_read_waiters(pbr.pipe) to be 0
    end
    set zero_read to SimKpipe.kpipe_ring_read(ring, 0)
    expect zero_read.ok to be yes
    expect zero_read.count to be 0
    expect SimKpipe.kpipe_ring_count(zero_read.ring) to be 3
end

test "kpipe-ringbuf: forged closed pipes and released rings fail keyed validation"
    import SimKpipe
    set pipe to SimKpipe.kpipe_new_with_fds(4, 30, 31)
    expect is_record(pipe) to be yes
    set c1 to SimKpipe.kpipe_close_read(pipe)
    expect c1.ok to be yes
    set c2 to SimKpipe.kpipe_close_write(c1.pipe)
    expect c2.ok to be yes
    set closed to c2.pipe
    expect closed.closed to be yes
    expect SimKpipe.kp_pipe_valid(closed) to be yes
    expect SimKpipe.kpipe_stats(closed).capacity to be 4

    set forged_buffer to closed.buffer
    set forged_buffer.key_id to closed.buffer.key_id + 1000
    set forged_buffer.digest to "1111111111111111111111111111111111111111111111111111111111111111"
    set forged_buffer.seal_auth to "2222222222222222222222222222222222222222222222222222222222222222"
    set forged_buffer.seal to "2222222222222222222222222222222222222222222222222222222222222222"
    set forged to closed
    set forged.buffer to forged_buffer
    expect SimKpipe.kp_ring_valid(forged_buffer) to be no
    expect SimKpipe.kp_pipe_valid(forged) to be no
    expect SimKpipe.kpipe_stats(forged).capacity to be 0
    set read_attempt to SimKpipe.kpipe_close_read(forged)
    expect read_attempt.ok to be no
    expect read_attempt.reason to be "invalid_pipe"

    set valid_forged to closed
    set valid_forged.read_waiters to [{tid: 1, count: 1, token: "forged"}]
    expect SimKpipe.kp_pipe_valid(valid_forged) to be no
    expect SimKpipe.kpipe_stats(valid_forged).capacity to be 0
end

test "kpipe-ringbuf: entropy path traversal and symlink aliases are rejected"
    import SimKpipe
    set traversal to SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/../random/uuid")
    expect traversal.ok to be no
    expect traversal.reason to be "entropy_source_untrusted"
    set dotdot to SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/../../kernel/random/uuid")
    expect dotdot.ok to be no
    expect dotdot.reason to be "entropy_source_untrusted"
    set fd_alias to SimKpipe.kp_ring_entropy_read_path("/proc/self/fd/0")
    expect fd_alias.ok to be no
    expect fd_alias.reason to be "entropy_source_untrusted"
    set exe_alias to SimKpipe.kp_ring_entropy_read_path("/proc/self/exe")
    expect exe_alias.ok to be no
    expect exe_alias.reason to be "entropy_source_untrusted"
    set proc_root_alias to SimKpipe.kp_ring_entropy_read_path("/proc/self/root/proc/sys/kernel/random/uuid")
    expect proc_root_alias.ok to be no
    expect proc_root_alias.reason to be "entropy_source_untrusted"
end

test "kpipe-ringbuf: constant-time equality checks every byte without early shape acceptance"
    import SimKpipe
    set base to "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    set first to "10112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
    set middle to "00112233445566778899aaXbccddeeff00112233445566778899aabbccddeeff"
    set middle_ok to "00112233445566778899abbbccddeeff00112233445566778899aabbccddeeff"
    set last to "00112233445566778899aabbccddeeff00112233445566778899aabbccddee00"
    expect SimKpipe.kp_ct_equal_text(base, base) to be yes
    expect SimKpipe.kp_ct_equal_text(base, first) to be no
    expect SimKpipe.kp_ct_equal_text(base, middle_ok) to be no
    expect SimKpipe.kp_ct_equal_text(base, last) to be no
    expect SimKpipe.kp_ct_equal_text(base, middle) to be no
    expect SimKpipe.kp_ct_equal_text(base, "001122") to be no
    expect SimKpipe.kp_ct_equal_text(base, base + "00") to be no
    set base_bytes to hex.decode(base)
    set first_bytes to hex.decode(first)
    set last_bytes to hex.decode(last)
    expect SimKpipe.kp_ct_equal_bytes(base_bytes, base_bytes) to be yes
    expect SimKpipe.kp_ct_equal_bytes(base_bytes, first_bytes) to be no
    expect SimKpipe.kp_ct_equal_bytes(base_bytes, last_bytes) to be no
    expect SimKpipe.kp_ct_equal_bytes(base_bytes, chain(take(base_bytes, 31), [256])) to be no
    expect SimKpipe.kp_ct_equal_bytes(base_bytes, [1]) to be no
    expect SimKpipe.kp_ct_equal_bytes("not-bytes", base_bytes) to be no
end

test "kpipe-ringbuf: constant-time equality rejects matching-invalid encodings"
    import SimKpipe
    set upper_all to "00112233445566778899AABBCCDDEEFF00112233445566778899AABBCCDDEEFF"
    expect SimKpipe.kp_ct_equal_text(upper_all, upper_all) to be no
    set invalid_all to "gggggggggggggggggggggggggggggggggggggggggggggggggggggggggggggggg"
    expect SimKpipe.kp_ct_equal_text(invalid_all, invalid_all) to be no
    set invalid_other to "hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh"
    expect SimKpipe.kp_ct_equal_text(invalid_all, invalid_other) to be no
    set invalid_bytes to []
    set fractional_bytes to []
    set i to 0
    while i < 32
        set invalid_bytes to push(invalid_bytes, 256)
        set fractional_bytes to push(fractional_bytes, 1.5)
        set i to i + 1
    end
    expect SimKpipe.kp_ct_equal_bytes(invalid_bytes, invalid_bytes) to be no
    expect SimKpipe.kp_ct_equal_bytes(fractional_bytes, fractional_bytes) to be no
    set text_bytes to []
    set i to 0
    while i < 32
        set text_bytes to push(text_bytes, "x")
        set i to i + 1
    end
    expect SimKpipe.kp_ct_equal_bytes(text_bytes, text_bytes) to be no
end

test "kpipe-ringbuf: malformed counts and offsets fail closed in core helpers and tables"
    import SimKpipe
    set ring to SimKpipe.kpipe_ring_write(SimKpipe.kpipe_ring_new(4), [1, 2, 3]).ring
    set seal to ring.seal_auth
    set bads to [nothing, -1, 1.5, KPIPE_MAX_SAFE_INT + 1, "3"]
    for each bad in bads
        set rc to SimKpipe.kp_ring_read_core(ring, bad)
        expect rc.ok to be no
        expect rc.reason to be "bad_count"
        expect rc.count to be 0
        expect rc.ring.seal_auth to be seal
        expect SimKpipe.kpipe_ring_count(rc.ring) to be 3
        set pc to SimKpipe.kp_ring_peek_core(ring, bad)
        expect pc.ok to be no
        expect pc.reason to be "bad_count"
        expect pc.count to be 0
        expect pc.data to be []
        set wc to SimKpipe.kp_ring_write_at_core(ring, [9], bad)
        expect wc.ok to be no
        expect wc.reason to be "bad_offset"
        expect wc.written to be 0
        expect wc.ring.seal_auth to be seal
        expect SimKpipe.kpipe_ring_count(wc.ring) to be 3
    end

    set table to SimKpipe.kpipe_table_new(2)
    set opened to SimKpipe.kpipe_table_open(table, 4)
    set table to opened.table
    set wrote to SimKpipe.kpipe_table_write(table, opened.write_fd, [7, 8])
    set table to wrote.table
    expect wrote.ok to be yes
    for each bad in bads
        set tr to SimKpipe.kpipe_table_read(table, opened.read_fd, bad)
        expect tr.ok to be no
        expect tr.reason to be "bad_count"
        expect tr.count to be 0
        expect tr.data to be []
        expect SimKpipe.kpipe_buffered(tr.pipe) to be 2
        expect tr.table.pipes[0].buffer.count to be 2
        set trb to SimKpipe.kpipe_table_read_block(table, opened.read_fd, bad, 55)
        expect trb.ok to be no
        expect trb.reason to be "bad_count"
        expect trb.blocked to be no
        expect SimKpipe.kpipe_buffered(trb.pipe) to be 2
        expect trb.table.pipes[0].buffer.count to be 2
    end
end

test "kpipe-ringbuf: wiped or reinitialized key material invalidates closed pipe records"
    import SimKpipe
    if SimKpipe.kp_ring_key_status() is not "ready" then
        expect SimKpipe.kp_ring_key_reinit() to be yes
    end
    set pipe to SimKpipe.kpipe_new_with_fds(4, 40, 41)
    set closed_read to SimKpipe.kpipe_close_read(pipe)
    set closed to SimKpipe.kpipe_close_write(closed_read.pipe).pipe
    expect SimKpipe.kp_pipe_valid(closed) to be yes
    expect SimKpipe.kpipe_stats(closed).capacity to be 4
    expect SimKpipe.kp_ring_key_wipe() to be yes
    expect SimKpipe.kp_pipe_valid(closed) to be no
    expect SimKpipe.kp_ring_valid(closed.buffer) to be no
    expect SimKpipe.kpipe_stats(closed).capacity to be 0
    expect SimKpipe.kpipe_close_read(closed).reason to be "invalid_pipe"
    expect SimKpipe.kp_ring_key_reinit() to be yes
    expect SimKpipe.kp_ring_key_status() to be "ready"
    expect SimKpipe.kp_pipe_valid(closed) to be no
    expect SimKpipe.kpipe_stats(closed).capacity to be 0
    set fresh to SimKpipe.kpipe_new(4)
    expect SimKpipe.kp_pipe_valid(fresh) to be yes
end

test "kpipe-ringbuf: entropy reader rejects malformed paths and non-canonical aliases"
    import SimKpipe
    expect SimKpipe.kp_ring_entropy_read_path(nothing).reason to be "bad_entropy_path"
    expect SimKpipe.kp_ring_entropy_read_path(123).reason to be "bad_entropy_path"
    expect SimKpipe.kp_ring_entropy_read_path("").reason to be "bad_entropy_path"
    expect SimKpipe.kp_ring_entropy_read_path("/proc//sys/kernel/random/uuid").reason to be "entropy_source_untrusted"
    expect SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/uuid/").reason to be "entropy_source_untrusted"
    expect SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/missing-uuid").reason to be "entropy_source_untrusted"
    expect SimKpipe.kp_ring_entropy_read_path("/proc").reason to be "entropy_source_untrusted"
end

test "kpipe-ringbuf: reservation tokens stay unique across live and pending reservations"
    import SimKpipe
    set base to SimKpipe.kp_global_resource_usage()
    set tokens to []
    for each kind in ["rings", "pipes", "waiters", "completions"]
        set token to SimKpipe.kp_resource_allocate(kind, 1, 3)
        expect is_text(token) to be yes
        expect length(token) > 0 to be yes
        for each prior in tokens
            expect token is not prior to be yes
        end
        set tokens to push(tokens, token)
    end
    set extra_ring to SimKpipe.kp_resource_allocate("rings", 1, 0)
    expect is_text(extra_ring) to be yes
    expect extra_ring is not tokens[0] to be yes
    expect SimKpipe.kp_resource_release("rings", tokens[0], 3) to be yes
    expect SimKpipe.kp_resource_release("rings", tokens[0], 3) to be no
    set usage_mid to SimKpipe.kp_global_resource_usage()
    expect usage_mid.rings to be base.rings + 1
    expect usage_mid.pipes to be base.pipes + 1
    expect usage_mid.waiters to be base.waiters + 1
    expect usage_mid.completions to be base.completions + 1
    expect usage_mid.queued_bytes to be base.queued_bytes + 9
    expect SimKpipe.kp_resource_release("rings", extra_ring, 0) to be yes
    expect SimKpipe.kp_resource_release("pipes", tokens[1], 3) to be yes
    expect SimKpipe.kp_resource_release("waiters", tokens[2], 3) to be yes
    expect SimKpipe.kp_resource_release("completions", tokens[3], 3) to be yes
    set usage_end to SimKpipe.kp_global_resource_usage()
    expect usage_end.rings to be base.rings
    expect usage_end.pipes to be base.pipes
    expect usage_end.waiters to be base.waiters
    expect usage_end.completions to be base.completions
    expect usage_end.queued_bytes to be base.queued_bytes
end

test "kpipe-ringbuf: key state snapshots are detached and wipe leaves aliases unusable"
    import SimKpipe
    if SimKpipe.kp_ring_key_status() is not "ready" then
        expect SimKpipe.kp_ring_key_reinit() to be yes
    end
    set ring to SimKpipe.kpipe_ring_new(8)
    expect is_record(ring) to be yes
    set wrote to SimKpipe.kpipe_ring_write(ring, [4, 5, 6])
    expect wrote.ok to be yes
    set live to wrote.ring
    set live_alias to live
    set stats_before to SimKpipe.kp_ring_key_stats()
    expect stats_before.entries >= 1 to be yes
    set mutable_stats to stats_before
    set mutable_stats.epoch to 9000001
    set mutable_stats.counter to 9000001
    set stats_after_mutation to SimKpipe.kp_ring_key_stats()
    expect stats_after_mutation.epoch is not 9000001 to be yes
    expect stats_after_mutation.counter is not 9000001 to be yes
    set forged to live_alias
    set forged.key_handle to "1111111111111111111111111111111111111111111111111111111111111111"
    expect SimKpipe.kp_ring_valid(forged) to be no
    expect SimKpipe.kp_ring_valid(live) to be yes
    expect SimKpipe.kpipe_ring_to_list(live) to be [4, 5, 6]
    set saved_handle to live.key_handle
    expect SimKpipe.kp_ring_key_wipe() to be yes
    expect SimKpipe.kp_ring_key_status() to be "wiped"
    set wiped_stats to SimKpipe.kp_ring_key_stats()
    expect wiped_stats.entries to be 0
    expect wiped_stats.key is nothing to be yes
    expect wiped_stats.secret is nothing to be yes
    expect SimKpipe.kp_ring_valid(live) to be no
    expect SimKpipe.kp_ring_valid(live_alias) to be no
    expect SimKpipe.kp_ring_auth_metadata_valid(live) to be no
    expect SimKpipe.kp_ring_core_valid(live) to be no
    expect SimKpipe.kpipe_ring_capacity(live) to be 0
    expect SimKpipe.kpipe_ring_write(live, [7]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_read(live, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_peek(live, 1).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_to_list(live) to be []
    expect SimKpipe.kpipe_ring_new(4) to be nothing
    expect SimKpipe.kp_ring_key_status() to be "wiped"
    expect SimKpipe.kp_ring_key_reset() to be yes
    expect SimKpipe.kp_ring_key_status() to be "reset"
    expect SimKpipe.kp_ring_key_reinit() to be yes
    expect SimKpipe.kp_ring_key_status() to be "ready"
    expect SimKpipe.kp_ring_valid(live) to be no
    expect SimKpipe.kp_ring_valid(live_alias) to be no
    set fresh to SimKpipe.kpipe_ring_new(4)
    expect is_record(fresh) to be yes
    expect fresh.key_handle is not saved_handle to be yes
    expect SimKpipe.kpipe_ring_write(live, [9]).reason to be "invalid_ring"
    expect SimKpipe.kpipe_ring_destroy(fresh) to be yes
end

test "kpipe-ringbuf: validated ring aliases and crypto primitives fail closed"
    import SimKpipe
    if SimKpipe.kp_ring_key_status() is not "ready" then
        expect SimKpipe.kp_ring_key_reinit() to be yes
    end
    set ring to SimKpipe.kpipe_ring_new(4)
    expect is_record(ring) to be yes
    set wrote to SimKpipe.kpipe_ring_write(ring, [1, 2])
    set live to wrote.ring
    set seal to live.seal_auth
    set handle to live.key_handle
    set alias_ring to live
    set alias_ring.seal_auth to "2222222222222222222222222222222222222222222222222222222222222222"
    set alias_ring.seal to "2222222222222222222222222222222222222222222222222222222222222222"
    set alias_ring.key_handle to "3333333333333333333333333333333333333333333333333333333333333333"
    expect SimKpipe.kp_ring_valid(alias_ring) to be no
    expect SimKpipe.kp_ring_valid(live) to be yes
    expect live.seal_auth to be seal
    expect live.key_handle to be handle
    set stats to SimKpipe.kp_ring_key_stats()
    set stats_alias to stats
    set stats_alias.epoch to 123
    set stats_alias.counter to 123
    expect SimKpipe.kp_ring_key_stats().epoch is not 123 to be yes
    expect SimKpipe.kp_ring_key_stats().counter is not 123 to be yes
    set selftest to SimKpipe.kp_ring_crypto_selftest()
    expect selftest.ok to be yes
    expect selftest.standard_hmac to be yes
    expect selftest.bounds to be yes
    expect selftest.hmac_text to be yes
    expect SimKpipe.kpipe_ring_destroy(live) to be yes
end

test "kpipe-ringbuf: entropy reads are fresh and path-swap aliases stay rejected"
    import SimKpipe
    set first to SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/uuid")
    set second to SimKpipe.kp_ring_entropy_read_path("/proc/sys/kernel/random/uuid")
    expect first.ok to be yes
    expect second.ok to be yes
    expect length(first.value) to be 36
    expect length(second.value) to be 36
    expect first.value is not second.value to be yes
    expect text.slice(first.value, 8, 1) to be "-"
    expect text.slice(second.value, 23, 1) to be "-"
    for each swapped in [
        "/proc/sys/kernel/random/uuid/",
        "/proc//sys/kernel/random/uuid",
        "/proc/sys/kernel/random/../random/uuid",
        "/proc/self/fd/0",
        "/proc/self/fd/1",
        "/proc/self/root/proc/sys/kernel/random/uuid"
    ]
        set rejected to SimKpipe.kp_ring_entropy_read_path(swapped)
        expect rejected.ok to be no
        expect rejected.reason to be "entropy_source_untrusted"
    end
end
