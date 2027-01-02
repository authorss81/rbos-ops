#ifndef RBOS_FS_TMPFS_TEST_LAYOUT_H
#define RBOS_FS_TMPFS_TEST_LAYOUT_H

#include <stddef.h>
#include <stdint.h>

/*
 * Private test mirrors for fs/tmpfs.c structures.  Self-tests poke these
 * fields directly to inject corruption, so every mirror field offset and the
 * complete structure size are checked at compile time.  The production tmpfs
 * translation unit also includes this header and asserts its real private
 * structures match these mirrors exactly.
 */
struct vfs_node;
struct tmpfs_test_block;
struct tmpfs_test_radix;
struct tmpfs_test_inode;
struct tmpfs_test_reservation;

struct tmpfs_test_block_data {
    uint64_t magic;
    uint64_t state_owner_id;
    uint64_t owner_id;
    struct tmpfs_test_block *owner;
    struct tmpfs_test_inode *inode_owner;
};

struct tmpfs_test_block {
    uint64_t index;
    uint8_t *data;
    struct tmpfs_test_block *next;
    uint64_t owner_id;
    uint64_t state_owner_id;
    uint64_t magic;
    struct tmpfs_test_inode *inode_owner;
};

struct tmpfs_test_radix {
    void *slots[64];
    uint64_t owner_id;
    uint64_t base_index;
    uint32_t level;
    uint32_t reserved;
    uint64_t state_owner_id;
    uint64_t magic;
    struct tmpfs_test_inode *inode_owner;
};

struct tmpfs_test_inode {
    struct tmpfs_test_radix *root;
    uint64_t owner_id;
    uint64_t inode_id;
    struct vfs_node *node;
    uint64_t state_owner_id;
    uint64_t magic;
    uint64_t sparse_holes;
    uint64_t extents;
};

struct tmpfs_test_reservation {
    uint64_t magic;
    uint64_t state_owner_id;
    uint64_t generation;
    struct vfs_node *child;
    struct tmpfs_test_reservation *next;
    uint64_t tag_low;
    uint64_t tag_high;
};

struct tmpfs_test_state {
    uint64_t max_bytes;
    uint64_t bytes_used;
    uint64_t bytes_peak;
    uint64_t max_inodes;
    uint64_t inodes_used;
    uint64_t physical_blocks;
    uint64_t physical_bytes;
    uint64_t physical_radix_nodes;
    uint64_t physical_inode_structs;
    uint64_t refs;
    uint64_t owner_id;
    uint32_t visit_epoch;
    struct vfs_node *root;
    struct vfs_node *nodes;
    struct vfs_node *detached;
    uint64_t magic;
    uint64_t mutation_version;
    uint64_t validated_version;
    struct vfs_node *validation_cursor;
    struct vfs_node *detached_validation_cursor;
    uint64_t pending_reservations;
    uint64_t validation_scan_version;
    uint64_t validation_block_cursor;
    uint64_t validation_registry_checked;
    uint64_t validation_detached_checked;
    uint64_t auth_key;
    uint64_t auth_key_high;
    uint64_t quarantine_serial;
    uint32_t validation_failed;
    uint32_t quarantine_cleanup;
    uint32_t root_anchored;
    uint64_t generation;
    struct tmpfs_test_reservation *reservations;
};

#define TMPFS_TEST_LAYOUT_ASSERT(type, field, offset)                       \
    _Static_assert(offsetof(struct type, field) == (offset),                \
                   #type "." #field " layout drift")

#define TMPFS_TEST_LAYOUT_SIZE_ASSERT(type, size)                           \
    _Static_assert(sizeof(struct type) == (size), #type " size drift")

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block_data, magic, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block_data, state_owner_id, 8);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block_data, owner_id, 16);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block_data, owner, 24);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block_data, inode_owner, 32);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_block_data, 40);

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, index, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, data, 8);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, next, 16);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, owner_id, 24);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, state_owner_id, 32);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, magic, 40);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_block, inode_owner, 48);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_block, 56);

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, slots, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, owner_id, 512);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, base_index, 520);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, level, 528);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, reserved, 532);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, state_owner_id, 536);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, magic, 544);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_radix, inode_owner, 552);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_radix, 560);

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, root, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, owner_id, 8);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, inode_id, 16);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, node, 24);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, state_owner_id, 32);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, magic, 40);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, sparse_holes, 48);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_inode, extents, 56);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_inode, 64);

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, max_bytes, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, bytes_used, 8);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, bytes_peak, 16);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, max_inodes, 24);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, inodes_used, 32);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, physical_blocks, 40);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, physical_bytes, 48);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, physical_radix_nodes, 56);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, physical_inode_structs, 64);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, refs, 72);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, owner_id, 80);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, visit_epoch, 88);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, root, 96);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, nodes, 104);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, detached, 112);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, magic, 120);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, mutation_version, 128);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validated_version, 136);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_cursor, 144);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, detached_validation_cursor, 152);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, pending_reservations, 160);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_scan_version, 168);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_block_cursor, 176);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_registry_checked, 184);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_detached_checked, 192);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, auth_key, 200);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, auth_key_high, 208);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, quarantine_serial, 216);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, validation_failed, 224);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, quarantine_cleanup, 228);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, root_anchored, 232);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, generation, 240);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_state, reservations, 248);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_state, 256);

TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, magic, 0);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, state_owner_id, 8);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, generation, 16);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, child, 24);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, next, 32);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, tag_low, 40);
TMPFS_TEST_LAYOUT_ASSERT(tmpfs_test_reservation, tag_high, 48);
TMPFS_TEST_LAYOUT_SIZE_ASSERT(tmpfs_test_reservation, 56);

#undef TMPFS_TEST_LAYOUT_ASSERT
#undef TMPFS_TEST_LAYOUT_SIZE_ASSERT

#endif
