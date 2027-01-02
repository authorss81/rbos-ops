#ifndef TMPFS_TEST_LAYOUT_H
#define TMPFS_TEST_LAYOUT_H

#include <stdint.h>

struct tmpfs_block;
struct tmpfs_inode;
struct tmpfs_radix;
struct tmpfs_reservation;
struct vfs_node;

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
    struct tmpfs_inode *inode_owner;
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
    struct tmpfs_reservation *reservations;
};

#endif
