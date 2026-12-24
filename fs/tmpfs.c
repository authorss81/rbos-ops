#include "tmpfs.h"
#include "vfs_internal.h"

#include "heap.h"
#include "memutil.h"

#define TMPFS_MAX_FILE_BYTES TMPFS_MAX_BYTES_LIMIT
#define TMPFS_BLOCK_SIZE 4096u
#define TMPFS_RADIX_SLOTS 64u
#define TMPFS_RADIX_MASK (TMPFS_RADIX_SLOTS - 1u)
#define TMPFS_RADIX_SHIFT 6u
#define TMPFS_RADIX_ROOT_SHIFT 12u
#define TMPFS_HEAP_RESERVE (32u * 1024u)

struct tmpfs_block {
    uint64_t index;
    uint8_t *data;
    struct tmpfs_block *next;
    uint64_t owner_id;
};

struct tmpfs_radix {
    void *slots[TMPFS_RADIX_SLOTS];
    uint64_t owner_id;
    uint64_t base_index;
    uint32_t level;
    uint32_t reserved;
};

struct tmpfs_inode {
    struct tmpfs_radix *root;
    uint64_t owner_id;
    uint64_t inode_id;
    struct vfs_node *node;
};

struct tmpfs_state {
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
};

static uint64_t tmpfs_owner_serial;

static uint64_t tmpfs_next_owner_id(void)
{
    tmpfs_owner_serial++;
    if (tmpfs_owner_serial == 0 ||
        tmpfs_owner_serial == ~(uint64_t)0) {
        tmpfs_owner_serial = 1;
    }
    return tmpfs_owner_serial;
}

static uint64_t tmpfs_physical_limit(void)
{
    uint64_t max_blocks =
        (TMPFS_MAX_FILE_BYTES / TMPFS_BLOCK_SIZE) +
        TMPFS_MAX_INODES_LIMIT;

    return TMPFS_MAX_FILE_BYTES +
           max_blocks * (TMPFS_BLOCK_SIZE + sizeof(struct tmpfs_block)) +
           (max_blocks + 3u * TMPFS_MAX_INODES_LIMIT) *
               sizeof(struct tmpfs_radix) +
           TMPFS_MAX_INODES_LIMIT * sizeof(struct tmpfs_inode);
}

static int tmpfs_physical_can_add(struct tmpfs_state *state, uint64_t bytes,
                                  uint64_t blocks)
{
    uint64_t limit;

    if (state == 0) {
        return 0;
    }
    limit = tmpfs_physical_limit();
    if (blocks > ~(uint64_t)0 - state->physical_blocks ||
        bytes > ~(uint64_t)0 - state->physical_bytes) {
        return 0;
    }
    if (state->physical_blocks + blocks >
        (UINT64_MAX - state->physical_bytes) / TMPFS_BLOCK_SIZE) {
        return 0;
    }
    if (state->physical_bytes + bytes > limit) {
        return 0;
    }
    if ((state->physical_blocks + blocks) * TMPFS_BLOCK_SIZE >
        state->physical_bytes + bytes) {
        return 0;
    }
    if (bytes > (uint64_t)(~(size_t)0) ||
        heap_free_space() < (size_t)bytes + TMPFS_HEAP_RESERVE) {
        return 0;
    }
    return 1;
}

static void tmpfs_physical_add(struct tmpfs_state *state, uint64_t bytes,
                               uint64_t blocks)
{
    if (state == 0) {
        return;
    }
    if (blocks > ~(uint64_t)0 - state->physical_blocks) {
        state->physical_blocks = ~(uint64_t)0;
    } else {
        state->physical_blocks += blocks;
    }
    if (bytes > ~(uint64_t)0 - state->physical_bytes) {
        state->physical_bytes = ~(uint64_t)0;
    } else {
        state->physical_bytes += bytes;
    }
}

static void tmpfs_physical_sub(struct tmpfs_state *state, uint64_t bytes,
                               uint64_t blocks)
{
    if (state == 0) {
        return;
    }
    state->physical_blocks =
        state->physical_blocks >= blocks ? state->physical_blocks - blocks
                                         : 0;
    state->physical_bytes =
        state->physical_bytes >= bytes ? state->physical_bytes - bytes : 0;
}

static struct tmpfs_state *tmpfs_state_of(struct vfs_node *node)
{
    if (node == 0) {
        return 0;
    }

    return (struct tmpfs_state *)node->fs_data;
}

static int tmpfs_state_sane_mode(struct tmpfs_state *state,
                                 int allow_pending_ref)
{
    if (state == 0 ||
        heap_pointer_valid(state, sizeof(*state)) == 0) {
        return 0;
    }
    if (state->owner_id == 0 ||
        (state->root != 0 &&
         heap_pointer_valid(state->root, sizeof(struct vfs_node)) == 0)) {
        return 0;
    }
    if (state->max_bytes == 0 ||
        state->max_bytes > TMPFS_MAX_BYTES_LIMIT) {
        return 0;
    }
    if (state->max_inodes == 0 ||
        state->max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }
    if (state->bytes_used > state->max_bytes ||
        state->bytes_peak < state->bytes_used ||
        state->bytes_peak > state->max_bytes) {
        return 0;
    }
    if (state->inodes_used < 1 || state->inodes_used > state->max_inodes) {
        return 0;
    }
    if (state->refs == 0 || state->refs == ~(uint64_t)0) {
        return 0;
    }
    if (allow_pending_ref != 0) {
        if (state->refs + 1u < state->inodes_used) {
            return 0;
        }
    } else if (state->refs != state->inodes_used) {
        return 0;
    }
    if (state->inodes_used == 0) {
        return 0;
    }
    if (state->physical_blocks > ~(uint64_t)0 / TMPFS_BLOCK_SIZE ||
        state->physical_blocks > TMPFS_VALIDATE_MAX_BLOCKS ||
        state->physical_radix_nodes > TMPFS_VALIDATE_MAX_RADIX ||
        state->physical_inode_structs > TMPFS_MAX_INODES_LIMIT ||
        state->physical_bytes > tmpfs_physical_limit()) {
        return 0;
    }
    {
        uint64_t expected =
            state->physical_blocks *
                (sizeof(struct tmpfs_block) + TMPFS_BLOCK_SIZE) +
            state->physical_radix_nodes * sizeof(struct tmpfs_radix) +
            state->physical_inode_structs * sizeof(struct tmpfs_inode);

        if (expected != state->physical_bytes) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_node_fields_valid(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    if (node == 0 || heap_pointer_valid(node, sizeof(*node)) == 0) {
        return 0;
    }
    if (node->type != VFS_NODE_DIR && node->type != VFS_NODE_FILE &&
        node->type != VFS_NODE_DEV) {
        return 0;
    }
    if (node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_quota_counted != 1u || node->fs_registered != 1u) {
        return 0;
    }
    if (node->type == VFS_NODE_DIR) {
        if (node->size != 0 || node->fs_accounted_size != 0 ||
            node->private != 0 || node->data != 0 ||
            node->capacity != 0) {
            return 0;
        }
    } else if (node->type == VFS_NODE_DEV) {
        if (node->size != 0 || node->fs_accounted_size != 0 ||
            node->private != 0 || node->data != 0 ||
            node->capacity != 0) {
            return 0;
        }
    } else {
        if (node->size > TMPFS_MAX_FILE_BYTES ||
            node->fs_accounted_size != node->size ||
            node->fs_accounted_size > state->bytes_used ||
            node->data != 0 || node->capacity != 0) {
            return 0;
        }
    }
    return 1;
}

static struct tmpfs_inode *tmpfs_inode_of(struct vfs_node *node)
{
    if (node == 0 || node->type != VFS_NODE_FILE ||
        heap_pointer_valid(node->private, sizeof(struct tmpfs_inode)) == 0) {
        return 0;
    }
    return (struct tmpfs_inode *)node->private;
}

static int tmpfs_radix_valid_local(struct tmpfs_state *state,
                                   struct tmpfs_radix *node, int shift,
                                   uint64_t base_index, uint64_t max_blocks,
                                   uint64_t owner_id, uint64_t *block_count,
                                   uint64_t *radix_bytes,
                                   uint64_t *radix_count,
                                   uint64_t *block_bytes)
{
    uint32_t slot;
    uint32_t entries = 0;

    if (node == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->owner_id != owner_id ||
        node->base_index != base_index ||
        node->level != (uint32_t)shift ||
        *radix_bytes > ~(uint64_t)0 - sizeof(struct tmpfs_radix)) {
        return 0;
    }
    *radix_bytes += sizeof(struct tmpfs_radix);
    if (radix_count != 0) {
        (*radix_count)++;
    }
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t index;

        if (entry == 0) {
            continue;
        }
        index = base_index + ((uint64_t)slot << (unsigned)shift);
        if (index >= max_blocks) {
            return 0;
        }
        if (shift == 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (heap_pointer_valid(block, sizeof(*block)) == 0 ||
                block->owner_id != owner_id ||
                block->index != index || block->data == 0 ||
                block->next != 0 ||
                heap_pointer_valid(block->data, TMPFS_BLOCK_SIZE) == 0 ||
                *block_count >= max_blocks ||
                *block_bytes >
                    ~(uint64_t)0 -
                        (sizeof(struct tmpfs_block) + TMPFS_BLOCK_SIZE)) {
                return 0;
            }
            (*block_count)++;
            *block_bytes += sizeof(struct tmpfs_block) + TMPFS_BLOCK_SIZE;
        } else if (shift != (int)TMPFS_RADIX_ROOT_SHIFT &&
                   shift != (int)TMPFS_RADIX_SHIFT) {
            return 0;
        } else if (tmpfs_radix_valid_local(
                       state, (struct tmpfs_radix *)entry,
                       shift - (int)TMPFS_RADIX_SHIFT, index,
                       max_blocks, owner_id, block_count, radix_bytes,
                       radix_count, block_bytes) == 0) {
            return 0;
        }
        entries++;
    }
    return entries != 0 ? 1 : 0;
}

static int tmpfs_inode_valid_local(struct tmpfs_state *state,
                                   struct vfs_node *node,
                                   struct tmpfs_inode *inode,
                                   uint64_t *out_bytes,
                                   uint64_t *out_blocks,
                                   uint64_t *out_radix)
{
    uint64_t max_blocks;
    uint64_t block_count = 0;
    uint64_t radix_bytes = 0;
    uint64_t radix_count = 0;
    uint64_t block_bytes = 0;

    if (state == 0 || node == 0 || inode == 0 ||
        heap_pointer_valid(inode, sizeof(*inode)) == 0 ||
        inode->owner_id != state->owner_id ||
        inode->inode_id == 0 || inode->node != node ||
        inode->root == 0 || node->size > TMPFS_MAX_FILE_BYTES) {
        return 0;
    }
    max_blocks =
        (node->size + TMPFS_BLOCK_SIZE - 1u) / TMPFS_BLOCK_SIZE;
    if (max_blocks == 0) {
        return 0;
    }
    if (tmpfs_radix_valid_local(state, inode->root,
                                (int)TMPFS_RADIX_ROOT_SHIFT, 0,
                                max_blocks, inode->inode_id,
                                &block_count, &radix_bytes, &radix_count,
                                &block_bytes) == 0 ||
        block_count > max_blocks) {
        return 0;
    }
    if (radix_bytes > ~(uint64_t)0 - sizeof(struct tmpfs_inode) ||
        radix_bytes + sizeof(struct tmpfs_inode) >
            ~(uint64_t)0 - block_bytes) {
        return 0;
    }
    *out_bytes = radix_bytes + sizeof(struct tmpfs_inode) + block_bytes;
    *out_blocks = block_count;
    if (out_radix != 0) {
        *out_radix = radix_count;
    }
    return 1;
}

static int tmpfs_node_links_valid(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    struct vfs_node *parent;
    struct vfs_node *child;
    uint32_t guard;

    if (state == 0 || node == 0) {
        return 0;
    }
    if (node == state->root) {
        if (node->root_node == 0u || node->parent != 0 ||
            node->next_sibling != 0) {
            return 0;
        }
    } else {
        if (node->root_node != 0u) {
            return 0;
        }
        parent = node->parent;
        if (parent != 0) {
            if (parent == node ||
                heap_pointer_valid(parent, sizeof(*parent)) == 0 ||
                parent->type != VFS_NODE_DIR ||
                parent->ops != tmpfs_ops() ||
                parent->fs_data != state ||
                parent->fs_registered != 1u ||
                parent->fs_quota_counted != 1u) {
                return 0;
            }
            if (parent->first_child == 0 ||
                heap_pointer_valid(parent->first_child,
                                   sizeof(*parent->first_child)) == 0) {
                return 0;
            }
        } else if (node->next_sibling != 0) {
            return 0;
        }
    }
    if (node->next_sibling != 0 &&
        heap_pointer_valid(node->next_sibling,
                           sizeof(*node->next_sibling)) == 0) {
        return 0;
    }
    if (node->first_child != 0) {
        if (node->type != VFS_NODE_DIR) {
            return 0;
        }
        child = node->first_child;
        guard = 0;
        while (child != 0) {
            if (guard >= VFS_MAX_DIR_ENTRIES ||
                child == node ||
                heap_pointer_valid(child, sizeof(*child)) == 0 ||
                child->parent != node ||
                child->root_node != 0u ||
                child->ops != tmpfs_ops() ||
                child->fs_data != state ||
                child->fs_registered != 1u ||
                child->fs_quota_counted != 1u) {
                return 0;
            }
            if (child->next_sibling != 0 &&
                heap_pointer_valid(child->next_sibling,
                                   sizeof(*child->next_sibling)) == 0) {
                return 0;
            }
            child = child->next_sibling;
            guard++;
        }
    }
    return 1;
}

static void tmpfs_detached_add(struct tmpfs_state *state,
                                struct vfs_node *node)
{
    if (state == 0 || node == 0 || node->fs_detached != 0u) {
        return;
    }
    node->fs_detached = 1u;
    node->fs_detached_prev = 0;
    node->fs_detached_next = state->detached;
    if (state->detached != 0 &&
        heap_pointer_valid(state->detached, sizeof(*state->detached)) != 0) {
        state->detached->fs_detached_prev = node;
    }
    state->detached = node;
}

static void tmpfs_detached_remove(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    struct vfs_node *previous;
    struct vfs_node *next;

    if (state == 0 || node == 0 || node->fs_detached == 0u) {
        return;
    }
    previous = node->fs_detached_prev;
    next = node->fs_detached_next;
    if (previous != 0 &&
        heap_pointer_valid(previous, sizeof(*previous)) != 0 &&
        previous->fs_detached_next == node) {
        previous->fs_detached_next = next;
    } else if (state->detached == node) {
        state->detached = next;
    } else {
        struct vfs_node *cursor = state->detached;
        struct vfs_node *prev = 0;
        uint64_t guard = 0;

        while (cursor != 0 && guard <= state->max_inodes) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                break;
            }
            if (cursor == node) {
                if (prev == 0) {
                    state->detached = cursor->fs_detached_next;
                } else {
                    prev->fs_detached_next = cursor->fs_detached_next;
                }
                break;
            }
            prev = cursor;
            cursor = cursor->fs_detached_next;
            guard++;
        }
    }
    if (next != 0 &&
        heap_pointer_valid(next, sizeof(*next)) != 0 &&
        next->fs_detached_prev == node) {
        next->fs_detached_prev = previous;
    }
    node->fs_detached = 0u;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
}

static int tmpfs_detached_valid(struct tmpfs_state *state)
{
    struct vfs_node *cursor = state != 0 ? state->detached : 0;
    struct vfs_node *previous = 0;
    uint64_t count = 0;
    uint64_t bytes = 0;
    uint64_t blocks = 0;

    while (cursor != 0) {
        if (count >= state->max_inodes ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_detached != 1u ||
            cursor->fs_detached_prev != previous ||
            cursor->fs_registered != 1u ||
            cursor->first_child != 0 ||
            tmpfs_node_fields_valid(state, cursor) == 0 ||
            tmpfs_node_links_valid(state, cursor) == 0) {
            return 0;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            if (tmpfs_inode_valid_local(
                    state, cursor,
                    (struct tmpfs_inode *)cursor->private,
                    &bytes, &blocks, 0) == 0) {
                return 0;
            }
        }
        previous = cursor;
        cursor = cursor->fs_detached_next;
        count++;
    }
    return 1;
}

static int tmpfs_state_valid_full_mode(struct tmpfs_state *state,
                                       int allow_pending_ref);

static int tmpfs_state_valid_mode(struct tmpfs_state *state,
                                  struct vfs_node *node,
                                  int allow_pending_ref)
{
    uint64_t bytes = 0;
    uint64_t blocks = 0;

    if (tmpfs_state_sane_mode(state, allow_pending_ref) == 0 ||
        node == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        tmpfs_node_fields_valid(state, node) == 0 ||
        tmpfs_node_links_valid(state, node) == 0) {
        return 0;
    }
    if (node->type == VFS_NODE_FILE && node->private != 0) {
        if (tmpfs_inode_valid_local(state, node,
                                    (struct tmpfs_inode *)node->private,
                                    &bytes, &blocks, 0) == 0) {
            return 0;
        }
    }
    (void)bytes;
    (void)blocks;
    return tmpfs_state_valid_full_mode(state, allow_pending_ref);
}

static int tmpfs_state_valid(struct tmpfs_state *state,
                             struct vfs_node *node)
{
    return tmpfs_state_valid_mode(state, node, 0);
}

static int tmpfs_tree_visit(struct tmpfs_state *state,
                            struct vfs_node *node, uint32_t epoch,
                            uint32_t depth, uint64_t *visited)
{
    struct vfs_node *child;
    uint32_t children = 0;

    if (state == 0 || node == 0 || depth > TMPFS_VALIDATE_MAX_DEPTH ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->fs_visit_epoch == epoch ||
        node->fs_data != state || node->ops != tmpfs_ops() ||
        node->fs_registered != 1u || node->fs_quota_counted != 1u) {
        return 0;
    }
    node->fs_visit_epoch = epoch;
    if (node->fs_detached != 0u ||
        *visited >= state->inodes_used ||
        *visited >= state->max_inodes) {
        return 0;
    }
    (*visited)++;
    child = node->first_child;
    while (child != 0) {
        if (depth >= TMPFS_VALIDATE_MAX_DEPTH ||
            heap_pointer_valid(child, sizeof(*child)) == 0 ||
            child->parent != node ||
            child->root_node != 0u) {
            return 0;
        }
        if (child->fs_detached == 0u) {
            if (tmpfs_tree_visit(state, child, epoch, depth + 1u,
                                 visited) == 0) {
                return 0;
            }
        }
        children++;
        if (children > VFS_MAX_DIR_ENTRIES) {
            return 0;
        }
        child = child->next_sibling;
        if (child != 0 &&
            heap_pointer_valid(child, sizeof(*child)) == 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_state_valid_full_mode(struct tmpfs_state *state,
                                       int allow_pending_ref)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint32_t epoch;
    uint64_t registered = 0;
    uint64_t bytes_sum = 0;
    uint64_t logical_sum = 0;
    uint64_t blocks_sum = 0;
    uint64_t radix_sum = 0;
    uint64_t inode_structs = 0;
    uint64_t visited = 0;
    uint64_t detached_flagged = 0;
    uint64_t detached_listed = 0;

    if (tmpfs_state_sane_mode(state, allow_pending_ref) == 0) {
        return 0;
    }
    if (state->visit_epoch == ~(uint32_t)0) {
        cursor = state->nodes;
        while (cursor != 0 && registered <= state->max_inodes) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                return 0;
            }
            cursor->fs_visit_epoch = 0;
            cursor = cursor->fs_next;
            registered++;
        }
        state->visit_epoch = 1;
    } else {
        state->visit_epoch++;
    }
    epoch = state->visit_epoch;

    registered = 0;
    {
        uint64_t detached_seen = 0;

        cursor = state->detached;
        while (cursor != 0) {
            if (detached_seen >= state->max_inodes ||
                heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
                cursor->fs_detached != 1u ||
                cursor->fs_registered != 1u ||
                cursor->root_node != 0u ||
                cursor->fs_visit_epoch == epoch) {
                return 0;
            }
            cursor->fs_visit_epoch = epoch;
            detached_seen++;
            cursor = cursor->fs_detached_next;
        }
    }
    cursor = state->nodes;
    while (cursor != 0) {
        uint64_t node_bytes = 0;
        uint64_t node_blocks = 0;
        uint64_t node_radix = 0;

        if (registered >= state->inodes_used ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_prev != previous ||
            cursor->fs_registered != 1u ||
            tmpfs_node_fields_valid(state, cursor) == 0 ||
            tmpfs_node_links_valid(state, cursor) == 0) {
            return 0;
        }
        if ((cursor == state->root) != (cursor->root_node != 0u)) {
            return 0;
        }
        if (cursor->fs_detached != 0u) {
            if (cursor->fs_visit_epoch != epoch) {
                return 0;
            }
            detached_flagged++;
        }
        if (cursor->type == VFS_NODE_FILE && cursor->private != 0) {
            if (tmpfs_inode_valid_local(
                    state, cursor,
                    (struct tmpfs_inode *)cursor->private,
                    &node_bytes, &node_blocks, &node_radix) == 0) {
                return 0;
            }
            inode_structs++;
        }
        if (cursor->fs_accounted_size > ~(uint64_t)0 - logical_sum ||
            node_bytes > ~(uint64_t)0 - bytes_sum ||
            node_blocks > ~(uint64_t)0 - blocks_sum ||
            node_radix > ~(uint64_t)0 - radix_sum) {
            return 0;
        }
        logical_sum += cursor->fs_accounted_size;
        bytes_sum += node_bytes;
        blocks_sum += node_blocks;
        radix_sum += node_radix;
        previous = cursor;
        registered++;
        cursor = cursor->fs_next;
        if (cursor != 0 &&
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
    }
    cursor = state->detached;
    while (cursor != 0) {
        if (detached_listed >= state->max_inodes ||
            heap_pointer_valid(cursor, sizeof(*cursor)) == 0 ||
            cursor->fs_detached != 1u ||
            cursor->fs_detached_next == cursor) {
            return 0;
        }
        detached_listed++;
        cursor = cursor->fs_detached_next;
    }
    if (detached_listed != detached_flagged ||
        tmpfs_detached_valid(state) == 0) {
        return 0;
    }
    if (registered != state->inodes_used ||
        logical_sum != state->bytes_used ||
        inode_structs != state->physical_inode_structs ||
        blocks_sum != state->physical_blocks ||
        radix_sum != state->physical_radix_nodes ||
        bytes_sum != state->physical_bytes) {
        return 0;
    }
    if (state->root != 0) {
        if (heap_pointer_valid(state->root, sizeof(*state->root)) == 0 ||
            state->root->root_node == 0u ||
            state->root->parent != 0 ||
            state->root->next_sibling != 0 ||
            tmpfs_tree_visit(state, state->root, epoch, 0,
                             &visited) == 0) {
            return 0;
        }
    }
    /*
     * A node whose parent directory was torn down while the node itself
     * still had an open descriptor is released from the tree by VFS before
     * the filesystem release callback runs.  Such orphan roots are valid
     * registered nodes (parent == 0, not in the detached list); validate
     * every one of their subtrees with the same bounded traversal.
     */
    cursor = state->nodes;
    while (cursor != 0) {
        if (cursor->parent == 0 && cursor->fs_detached == 0u &&
            cursor != state->root) {
            if (tmpfs_tree_visit(state, cursor, epoch, 0,
                                 &visited) == 0) {
                return 0;
            }
        }
        cursor = cursor->fs_next;
    }
    if (visited + detached_listed != registered) {
        return 0;
    }
    return 1;
}

static int tmpfs_state_valid_full(struct tmpfs_state *state)
{
    return tmpfs_state_valid_full_mode(state, 0);
}

static struct tmpfs_radix *tmpfs_radix_alloc(struct tmpfs_state *state,
                                             uint64_t owner_id,
                                             uint64_t base_index,
                                             uint32_t level)
{
    struct tmpfs_radix *node;

    if (tmpfs_physical_can_add(state, sizeof(struct tmpfs_radix), 0) == 0) {
        return 0;
    }
    node = (struct tmpfs_radix *)kzalloc(sizeof(*node));
    if (node != 0) {
        node->owner_id = owner_id;
        node->base_index = base_index;
        node->level = level;
        tmpfs_physical_add(state, sizeof(*node), 0);
        state->physical_radix_nodes++;
    }
    return node;
}

static void tmpfs_radix_free_node(struct tmpfs_state *state,
                                  struct tmpfs_radix *node)
{
    if (node == 0) {
        return;
    }
    tmpfs_physical_sub(state, sizeof(*node), 0);
    if (state != 0 && state->physical_radix_nodes > 0) {
        state->physical_radix_nodes--;
    }
    kfree(node);
}

static struct tmpfs_block *tmpfs_block_alloc(struct tmpfs_state *state,
                                            uint64_t index,
                                            uint64_t owner_id)
{
    struct tmpfs_block *block;
    uint8_t *data;

    if (tmpfs_physical_can_add(state, sizeof(struct tmpfs_block) +
                                          TMPFS_BLOCK_SIZE,
                               1) == 0) {
        return 0;
    }
    block = (struct tmpfs_block *)kzalloc(sizeof(*block));
    if (block == 0) {
        return 0;
    }
    data = (uint8_t *)kzalloc(TMPFS_BLOCK_SIZE);
    if (data == 0) {
        kfree(block);
        return 0;
    }
    block->index = index;
    block->data = data;
    block->next = 0;
    block->owner_id = owner_id;
    tmpfs_physical_add(state, sizeof(*block) + TMPFS_BLOCK_SIZE, 1);
    return block;
}

static void tmpfs_block_free(struct tmpfs_state *state,
                             struct tmpfs_block *block)
{
    if (block == 0) {
        return;
    }
    if (block->data != 0) {
        kfree(block->data);
        block->data = 0;
    }
    tmpfs_physical_sub(state, sizeof(*block) + TMPFS_BLOCK_SIZE, 1);
    kfree(block);
}

static void tmpfs_block_list_free(struct tmpfs_state *state,
                                  struct tmpfs_block *blocks)
{
    while (blocks != 0) {
        struct tmpfs_block *next = blocks->next;

        tmpfs_block_free(state, blocks);
        blocks = next;
    }
}

static void tmpfs_radix_free_tree_safe(struct tmpfs_state *state,
                                       struct tmpfs_radix *node, int shift,
                                       uint64_t base_index,
                                       uint64_t owner_id)
{
    uint32_t slot;

    if (node == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0 ||
        node->owner_id != owner_id ||
        node->level != (uint32_t)shift ||
        node->base_index != base_index) {
        return;
    }
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];
        uint64_t index;

        if (entry == 0) {
            continue;
        }
        index = base_index + ((uint64_t)slot << (unsigned)shift);
        if (shift == 0) {
            struct tmpfs_block *block = (struct tmpfs_block *)entry;

            if (heap_pointer_valid(block, sizeof(*block)) == 0 ||
                block->owner_id != owner_id ||
                block->index != index || block->next != 0 ||
                block->data == 0 ||
                heap_pointer_valid(block->data, TMPFS_BLOCK_SIZE) == 0) {
                node->slots[slot] = 0;
                continue;
            }
            node->slots[slot] = 0;
            tmpfs_block_free(state, block);
        } else {
            struct tmpfs_radix *child = (struct tmpfs_radix *)entry;

            node->slots[slot] = 0;
            tmpfs_radix_free_tree_safe(
                state, child, shift - (int)TMPFS_RADIX_SHIFT, index,
                owner_id);
        }
    }
    tmpfs_radix_free_node(state, node);
}

static void tmpfs_radix_free_tree(struct tmpfs_state *state,
                                  struct tmpfs_radix *node, int shift,
                                  uint64_t base_index)
{
    if (state == 0 || node == 0 ||
        heap_pointer_valid(node, sizeof(*node)) == 0) {
        return;
    }
    tmpfs_radix_free_tree_safe(state, node, shift, base_index,
                               node->owner_id);
}

static struct tmpfs_inode *tmpfs_inode_alloc(struct tmpfs_state *state)
{
    struct tmpfs_inode *inode;

    if (tmpfs_physical_can_add(state, sizeof(struct tmpfs_inode), 0) == 0) {
        return 0;
    }
    inode = (struct tmpfs_inode *)kzalloc(sizeof(*inode));
    if (inode != 0) {
        inode->owner_id = state->owner_id;
        inode->inode_id = tmpfs_next_owner_id();
        tmpfs_physical_add(state, sizeof(*inode), 0);
        state->physical_inode_structs++;
    }
    return inode;
}

static void tmpfs_inode_free(struct tmpfs_state *state,
                             struct tmpfs_inode *inode)
{
    if (state == 0 || inode == 0 ||
        heap_pointer_valid(inode, sizeof(*inode)) == 0) {
        return;
    }
    if (inode->root != 0) {
        tmpfs_radix_free_tree_safe(state, (struct tmpfs_radix *)inode->root,
                                   TMPFS_RADIX_ROOT_SHIFT, 0,
                                   inode->inode_id);
        inode->root = 0;
    }
    tmpfs_physical_sub(state, sizeof(*inode), 0);
    if (state->physical_inode_structs > 0) {
        state->physical_inode_structs--;
    }
    kfree(inode);
}

static struct tmpfs_block *tmpfs_radix_get(struct tmpfs_inode *inode,
                                           uint64_t index)
{
    struct tmpfs_radix *node;
    uint32_t shift;

    if (inode == 0 || inode->root == 0) {
        return 0;
    }
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return 0;
    }
    node = (struct tmpfs_radix *)inode->root->slots[
        (index >> TMPFS_RADIX_ROOT_SHIFT) & TMPFS_RADIX_MASK];
    if (node == 0) {
        return 0;
    }
    shift = TMPFS_RADIX_ROOT_SHIFT - TMPFS_RADIX_SHIFT;
    node = (struct tmpfs_radix *)node->slots[(index >> shift) &
                                             TMPFS_RADIX_MASK];
    if (node == 0) {
        return 0;
    }
    return (struct tmpfs_block *)node->slots[index & TMPFS_RADIX_MASK];
}

static int tmpfs_radix_node_empty(struct tmpfs_radix *node)
{
    uint32_t slot;

    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        if (node->slots[slot] != 0) {
            return 0;
        }
    }
    return 1;
}

static int tmpfs_radix_insert_rec(struct tmpfs_state *state,
                                  struct tmpfs_radix **nodep,
                                  uint64_t index, int shift,
                                  struct tmpfs_block *block,
                                  uint64_t owner_id,
                                  uint64_t base_index)
{
    struct tmpfs_radix *node = *nodep;
    int created = 0;
    uint32_t slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);

    if (node == 0) {
        node = tmpfs_radix_alloc(state, owner_id, base_index,
                                 (uint32_t)shift);
        if (node == 0) {
            return -1;
        }
        *nodep = node;
        created = 1;
    }
    if (shift == 0) {
        if (node->slots[slot] != 0) {
            if (created != 0) {
                tmpfs_radix_free_node(state, node);
                *nodep = 0;
            }
            return -1;
        }
        node->slots[slot] = block;
        return 0;
    }
    {
        struct tmpfs_radix *child =
            (struct tmpfs_radix *)node->slots[slot];
        struct tmpfs_radix **childp = &child;
        uint64_t child_base =
            base_index +
            ((uint64_t)slot << (unsigned)shift);

        if (tmpfs_radix_insert_rec(state, childp, index,
                                   shift - (int)TMPFS_RADIX_SHIFT,
                                   block, owner_id, child_base) != 0) {
            if (created != 0) {
                tmpfs_radix_free_node(state, node);
                *nodep = 0;
            }
            return -1;
        }
        node->slots[slot] = child;
    }
    return 0;
}

static int tmpfs_radix_insert(struct tmpfs_state *state,
                              struct tmpfs_inode *inode, uint64_t index,
                              struct tmpfs_block *block)
{
    if (state == 0 || inode == 0 || block == 0) {
        return -1;
    }
    if (index > (TMPFS_MAX_FILE_BYTES - 1u) / TMPFS_BLOCK_SIZE) {
        return -1;
    }
    return tmpfs_radix_insert_rec(state, &inode->root, index,
                                  TMPFS_RADIX_ROOT_SHIFT, block,
                                  inode->inode_id, 0);
}

static struct tmpfs_block *tmpfs_radix_remove_rec(struct tmpfs_state *state,
                                                  struct tmpfs_radix **nodep,
                                                  uint64_t index, int shift)
{
    struct tmpfs_radix *node = *nodep;
    struct tmpfs_block *block;
    uint32_t slot;

    if (node == 0) {
        return 0;
    }
    slot = (uint32_t)((index >> shift) & TMPFS_RADIX_MASK);
    if (shift == 0) {
        block = (struct tmpfs_block *)node->slots[slot];
        if (block == 0) {
            return 0;
        }
        node->slots[slot] = 0;
        if (tmpfs_radix_node_empty(node) != 0) {
            tmpfs_radix_free_node(state, node);
            *nodep = 0;
        }
        return block;
    }
    {
        struct tmpfs_radix *child =
            (struct tmpfs_radix *)node->slots[slot];

        if (child == 0) {
            return 0;
        }
        block = tmpfs_radix_remove_rec(state, &child, index,
                                       shift - (int)TMPFS_RADIX_SHIFT);
        if (block == 0) {
            return 0;
        }
        node->slots[slot] = child;
        if (tmpfs_radix_node_empty(node) != 0) {
            tmpfs_radix_free_node(state, node);
            *nodep = 0;
        }
    }
    return block;
}

static struct tmpfs_block *tmpfs_radix_remove(struct tmpfs_state *state,
                                              struct tmpfs_inode *inode,
                                              uint64_t index)
{
    if (state == 0 || inode == 0 || inode->root == 0) {
        return 0;
    }
    return tmpfs_radix_remove_rec(state, &inode->root, index,
                                  TMPFS_RADIX_ROOT_SHIFT);
}

static void tmpfs_radix_trim_rec(struct tmpfs_state *state,
                                 struct tmpfs_radix **nodep, int shift,
                                 uint64_t base, uint64_t keep)
{
    struct tmpfs_radix *node = *nodep;
    int changed = 0;
    uint32_t slot;

    if (node == 0) {
        return;
    }
    for (slot = 0; slot < TMPFS_RADIX_SLOTS; ++slot) {
        void *entry = node->slots[slot];

        if (entry == 0) {
            continue;
        }
        if (shift == 0) {
            if (base + (uint64_t)slot >= keep) {
                node->slots[slot] = 0;
                tmpfs_block_free(state, (struct tmpfs_block *)entry);
                changed = 1;
            }
        } else {
            uint64_t child_base =
                base + ((uint64_t)slot << (unsigned)shift);
            uint64_t span = 1ULL << (unsigned)shift;

            if (child_base >= keep) {
                node->slots[slot] = 0;
                tmpfs_radix_free_tree(
                    state, (struct tmpfs_radix *)entry,
                    shift - (int)TMPFS_RADIX_SHIFT, child_base);
                changed = 1;
            } else if (child_base + span <= keep) {
                continue;
            } else {
                struct tmpfs_radix *child =
                    (struct tmpfs_radix *)entry;

                tmpfs_radix_trim_rec(
                    state, &child, shift - (int)TMPFS_RADIX_SHIFT,
                    child_base, keep);
                node->slots[slot] = child;
                changed = 1;
            }
        }
    }
    if (changed != 0 && tmpfs_radix_node_empty(node) != 0) {
        tmpfs_radix_free_node(state, node);
        *nodep = 0;
    }
}

static void tmpfs_radix_trim(struct tmpfs_state *state,
                             struct tmpfs_inode *inode, uint64_t keep)
{
    if (inode == 0) {
        return;
    }
    if (keep == 0) {
        if (inode->root != 0) {
            tmpfs_radix_free_tree(state, inode->root,
                                  TMPFS_RADIX_ROOT_SHIFT, 0);
            inode->root = 0;
        }
        return;
    }
    if (inode->root != 0) {
        tmpfs_radix_trim_rec(state, &inode->root, TMPFS_RADIX_ROOT_SHIFT,
                             0, keep);
    }
}

static int tmpfs_read(struct vfs_node *node, uint64_t offset, void *buffer,
                      uint32_t length, uint32_t *out_length)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    uint64_t end;
    uint64_t first_block;
    uint64_t last_block;
    uint64_t block_index;
    VFS_LOCK_GUARD();

    if (node == 0 || out_length == 0) {
        return -1;
    }
    *out_length = 0;
    if (node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (tmpfs_state_valid(state, node) == 0) {
        return -1;
    }
    if (length == 0) {
        return 0;
    }
    if (buffer == 0) {
        return -1;
    }
    if (offset >= node->size) {
        return 0;
    }

    if ((uint64_t)length > node->size - offset) {
        length = (uint32_t)(node->size - offset);
    }
    if (length > TMPFS_MAX_IO_BYTES) {
        return -1;
    }
    end = offset + (uint64_t)length;
    inode = tmpfs_inode_of(node);
    first_block = offset / TMPFS_BLOCK_SIZE;
    last_block = (end - 1u) / TMPFS_BLOCK_SIZE;
    if (inode != 0 && inode->root != 0) {
        for (block_index = first_block; block_index <= last_block;
             ++block_index) {
            struct tmpfs_block *block =
                tmpfs_radix_get(inode, block_index);

            if (block != 0 &&
                (block->index != block_index || block->data == 0)) {
                return -1;
            }
        }
    }
    memset(buffer, 0, length);
    if (inode == 0 || inode->root == 0) {
        *out_length = length;
        return 0;
    }
    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            tmpfs_radix_get(inode, block_index);
        uint64_t block_start;
        uint64_t read_start;
        uint64_t read_end;

        if (block == 0) {
            continue;
        }
        block_start = block_index * TMPFS_BLOCK_SIZE;
        read_start = block_start > offset ? block_start : offset;
        read_end = block_start + TMPFS_BLOCK_SIZE < end
                       ? block_start + TMPFS_BLOCK_SIZE
                       : end;
        memcpy((uint8_t *)buffer + (read_start - offset),
               block->data + (read_start - block_start),
               (size_t)(read_end - read_start));
    }

    *out_length = length;
    return 0;
}

static void tmpfs_rollback_blocks(struct tmpfs_state *state,
                                  struct tmpfs_inode *inode,
                                  struct tmpfs_block *blocks)
{
    while (blocks != 0) {
        struct tmpfs_block *next = blocks->next;
        struct tmpfs_block *removed =
            tmpfs_radix_remove(state, inode, blocks->index);

        if (removed == blocks) {
            tmpfs_block_free(state, blocks);
        } else {
            if (removed != 0) {
                tmpfs_block_free(state, removed);
            }
            tmpfs_block_free(state, blocks);
        }
        blocks = next;
    }
}

static int tmpfs_write(struct vfs_node *node, uint64_t offset,
                       const void *buffer, uint32_t length,
                       uint32_t *out_length)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    struct tmpfs_block *prepared = 0;
    struct tmpfs_block *inserted = 0;
    uint64_t old_size;
    uint64_t new_size;
    uint64_t end;
    uint64_t delta;
    uint64_t first_block;
    uint64_t last_block;
    uint64_t block_index;
    int new_inode = 0;
    VFS_LOCK_GUARD();

    if (node == 0 || out_length == 0) {
        return -1;
    }
    *out_length = 0;
    if (node->type != VFS_NODE_FILE) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (tmpfs_state_valid(state, node) == 0) {
        return -1;
    }
    if (offset > TMPFS_MAX_FILE_BYTES ||
        (uint64_t)length > TMPFS_MAX_FILE_BYTES - offset) {
        return -1;
    }
    if (length == 0) {
        return 0;
    }
    if (buffer == 0 || length > TMPFS_MAX_IO_BYTES) {
        return -1;
    }

    old_size = node->size;
    end = offset + (uint64_t)length;
    new_size = end > old_size ? end : old_size;
    delta = new_size - old_size;
    if (delta > state->max_bytes - state->bytes_used) {
        return -1;
    }

    inode = tmpfs_inode_of(node);
    if (inode == 0) {
        inode = tmpfs_inode_alloc(state);
        if (inode == 0) {
            return -1;
        }
        new_inode = 1;
    }

    first_block = offset / TMPFS_BLOCK_SIZE;
    last_block = (end - 1u) / TMPFS_BLOCK_SIZE;
    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *existing =
            tmpfs_radix_get(inode, block_index);
        struct tmpfs_block *block;

        if (existing != 0) {
            if (existing->index != block_index ||
                existing->data == 0) {
                tmpfs_block_list_free(state, prepared);
                if (new_inode != 0) {
                    tmpfs_inode_free(state, inode);
                }
                return -1;
            }
            continue;
        }
        block = tmpfs_block_alloc(state, block_index, inode->inode_id);
        if (block == 0) {
            tmpfs_block_list_free(state, prepared);
            if (new_inode != 0) {
                tmpfs_inode_free(state, inode);
            }
            return -1;
        }
        block->next = prepared;
        prepared = block;
    }

    while (prepared != 0) {
        struct tmpfs_block *block = prepared;
        struct tmpfs_block *remaining = prepared->next;

        block->next = 0;
        if (tmpfs_radix_insert(state, inode, block->index, block) != 0) {
            tmpfs_block_free(state, block);
            tmpfs_block_list_free(state, remaining);
            tmpfs_rollback_blocks(state, inode, inserted);
            if (new_inode != 0) {
                tmpfs_inode_free(state, inode);
            }
            return -1;
        }
        block->next = inserted;
        inserted = block;
        prepared = remaining;
    }

    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            tmpfs_radix_get(inode, block_index);

        if (block == 0 || block->index != block_index ||
            block->data == 0) {
            tmpfs_rollback_blocks(state, inode, inserted);
            if (new_inode != 0) {
                tmpfs_inode_free(state, inode);
            }
            return -1;
        }
    }

    for (block_index = first_block; block_index <= last_block;
         ++block_index) {
        struct tmpfs_block *block =
            tmpfs_radix_get(inode, block_index);
        uint64_t block_start = block_index * TMPFS_BLOCK_SIZE;
        uint64_t write_start =
            block_start > offset ? block_start : offset;
        uint64_t write_end =
            block_start + TMPFS_BLOCK_SIZE < end
                ? block_start + TMPFS_BLOCK_SIZE
                : end;
        uint64_t source = write_start - offset;
        uint64_t target = write_start - block_start;

        memcpy(block->data + target,
               (const uint8_t *)buffer + source,
               (size_t)(write_end - write_start));
    }

    /*
     * The temporary rollback list reused block->next while preparing and
     * inserting blocks.  Persisted radix-tree blocks must always have a
     * cleared link so structural validation can reject malformed chains.
     */
    while (inserted != 0) {
        struct tmpfs_block *next = inserted->next;

        inserted->next = 0;
        inserted = next;
    }

    if (new_inode != 0) {
        inode->node = node;
        node->private = inode;
    }
    node->size = new_size;
    node->fs_accounted_size = new_size;
    state->bytes_used += delta;
    if (state->bytes_used > state->bytes_peak) {
        state->bytes_peak = state->bytes_used;
    }
    *out_length = length;
    return 0;
}

static int tmpfs_truncate(struct vfs_node *node, uint64_t size)
{
    struct tmpfs_state *state;
    struct tmpfs_inode *inode;
    uint64_t old_size;
    VFS_LOCK_GUARD();

    if (node == 0 || node->type != VFS_NODE_FILE ||
        size > TMPFS_MAX_FILE_BYTES) {
        return -1;
    }

    state = tmpfs_state_of(node);
    if (tmpfs_state_valid(state, node) == 0) {
        return -1;
    }

    old_size = node->size;
    if (size > old_size) {
        uint64_t delta = size - old_size;

        if (delta > state->max_bytes - state->bytes_used) {
            return -1;
        }
    } else if (size < old_size) {
        uint64_t released = old_size - size;

        if (released > state->bytes_used) {
            return -1;
        }
    }

    inode = tmpfs_inode_of(node);
    if (size < old_size && inode != 0) {
        if (size == 0) {
            node->private = 0;
            tmpfs_inode_free(state, inode);
            inode = 0;
        } else {
            uint64_t keep_blocks =
                (size + TMPFS_BLOCK_SIZE - 1u) / TMPFS_BLOCK_SIZE;

            tmpfs_radix_trim(state, inode, keep_blocks);
            if (inode->root == 0) {
                node->private = 0;
                tmpfs_inode_free(state, inode);
                inode = 0;
            }
        }
    }

    if (size > 0 && (size % TMPFS_BLOCK_SIZE) != 0 && inode != 0) {
        struct tmpfs_block *tail =
            tmpfs_radix_get(inode, size / TMPFS_BLOCK_SIZE);

        if (tail != 0 && tail->data != 0) {
            uint32_t offset = (uint32_t)(size % TMPFS_BLOCK_SIZE);

            memset(tail->data + offset, 0, TMPFS_BLOCK_SIZE - offset);
        }
    }

    if (size >= old_size) {
        state->bytes_used += size - old_size;
    } else {
        state->bytes_used -= old_size - size;
    }
    node->size = size;
    node->fs_accounted_size = size;
    if (state->bytes_used > state->bytes_peak) {
        state->bytes_peak = state->bytes_used;
    }
    return 0;
}

static int tmpfs_remove(struct vfs_node *node)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    if (node == 0) {
        return -1;
    }
    state = tmpfs_state_of(node);
    if (tmpfs_state_valid(state, node) == 0) {
        return -1;
    }
    if (node->type == VFS_NODE_DIR) {
        if (node->first_child != 0 || node->parent == 0) {
            return -1;
        }
        tmpfs_detached_add(state, node);
        return 0;
    }
    if (node->type != VFS_NODE_FILE && node->type != VFS_NODE_DEV) {
        return -1;
    }
    if (node->type == VFS_NODE_FILE && node->private != 0 &&
        tmpfs_inode_of(node) == 0) {
        return -1;
    }
    tmpfs_detached_add(state, node);
    return 0;
}

static int tmpfs_reserve_node(struct vfs_node *fs_root)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(fs_root);
    if (tmpfs_state_valid(state, fs_root) == 0 ||
        state->inodes_used >= state->max_inodes) {
        return -1;
    }
    state->inodes_used++;
    return 0;
}

static void tmpfs_registry_add(struct tmpfs_state *state,
                                struct vfs_node *node)
{
    node->fs_prev = 0;
    node->fs_next = state->nodes;
    if (state->nodes != 0) {
        state->nodes->fs_prev = node;
    }
    state->nodes = node;
    node->fs_registered = 1u;
}

static void tmpfs_registry_remove(struct tmpfs_state *state,
                                   struct vfs_node *node)
{
    struct vfs_node *previous = node->fs_prev;
    struct vfs_node *next = node->fs_next;

    if (previous != 0 &&
        heap_pointer_valid(previous, sizeof(*previous)) != 0 &&
        previous->fs_next == node) {
        previous->fs_next = next;
    } else if (state->nodes == node) {
        state->nodes = next;
    } else {
        struct vfs_node *cursor = state->nodes;
        struct vfs_node *prev = 0;
        uint64_t guard = 0;

        while (cursor != 0 && guard <= state->max_inodes) {
            if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
                break;
            }
            if (cursor == node) {
                if (prev == 0) {
                    state->nodes = cursor->fs_next;
                } else {
                    prev->fs_next = cursor->fs_next;
                }
                break;
            }
            prev = cursor;
            cursor = cursor->fs_next;
            guard++;
        }
    }
    if (next != 0 &&
        heap_pointer_valid(next, sizeof(*next)) != 0 &&
        next->fs_prev == node) {
        next->fs_prev = previous;
    }
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_registered = 0u;
}

static int tmpfs_registry_contains(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    struct vfs_node *cursor;
    uint64_t guard = 0;

    if (state == 0 || node == 0) {
        return 0;
    }
    cursor = state->nodes;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor == node) {
            return 1;
        }
        cursor = cursor->fs_next;
        guard++;
    }
    return 0;
}

static int tmpfs_detached_contains(struct tmpfs_state *state,
                                    struct vfs_node *node)
{
    struct vfs_node *cursor;
    uint64_t guard = 0;

    if (state == 0 || node == 0) {
        return 0;
    }
    cursor = state->detached;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            return 0;
        }
        if (cursor == node) {
            return 1;
        }
        cursor = cursor->fs_detached_next;
        guard++;
    }
    return 0;
}

static int tmpfs_registry_unlink_node(struct tmpfs_state *state,
                                       struct vfs_node *node)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint64_t guard = 0;

    if (state == 0 || node == 0) {
        return 0;
    }
    cursor = state->nodes;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            break;
        }
        next = cursor->fs_next;
        if (cursor == node) {
            if (previous == 0) {
                state->nodes = next;
            } else {
                previous->fs_next = next;
            }
            if (next != 0 &&
                heap_pointer_valid(next, sizeof(*next)) != 0) {
                next->fs_prev = previous;
            }
            node->fs_next = 0;
            node->fs_prev = 0;
            node->fs_registered = 0u;
            return 1;
        }
        previous = cursor;
        cursor = next;
        guard++;
    }
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_registered = 0u;
    return 0;
}

static int tmpfs_detached_unlink_node(struct tmpfs_state *state,
                                       struct vfs_node *node)
{
    struct vfs_node *cursor;
    struct vfs_node *previous = 0;
    uint64_t guard = 0;

    if (state == 0 || node == 0) {
        return 0;
    }
    cursor = state->detached;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            break;
        }
        next = cursor->fs_detached_next;
        if (cursor == node) {
            if (previous == 0) {
                state->detached = next;
            } else {
                previous->fs_detached_next = next;
            }
            if (next != 0 &&
                heap_pointer_valid(next, sizeof(*next)) != 0) {
                next->fs_detached_prev = previous;
            }
            node->fs_detached = 0u;
            node->fs_detached_next = 0;
            node->fs_detached_prev = 0;
            return 1;
        }
        previous = cursor;
        cursor = next;
        guard++;
    }
    node->fs_detached = 0u;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
    return 0;
}

static void tmpfs_node_clear_fs_fields(struct vfs_node *node, int clear_private)
{
    if (node == 0) {
        return;
    }
    if (clear_private != 0) {
        node->private = 0;
    }
    node->fs_accounted_size = 0;
    node->fs_quota_counted = 0;
    node->fs_data = 0;
    node->fs_registered = 0;
    node->fs_next = 0;
    node->fs_prev = 0;
    node->fs_detached = 0;
    node->fs_detached_next = 0;
    node->fs_detached_prev = 0;
}

static void tmpfs_state_scrub_and_free(struct tmpfs_state *state)
{
    struct vfs_node *cursor;
    uint64_t guard;

    if (state == 0 || heap_pointer_valid(state, sizeof(*state)) == 0) {
        return;
    }
    cursor = state->nodes;
    guard = 0;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            break;
        }
        next = cursor->fs_next;
        if (cursor->private != 0 &&
            heap_pointer_valid(cursor->private,
                               sizeof(struct tmpfs_inode)) != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)cursor->private;

            if (inode->node == cursor &&
                inode->owner_id == state->owner_id) {
                tmpfs_inode_free(state, inode);
            }
        }
        tmpfs_node_clear_fs_fields(cursor, 1);
        cursor = next;
        guard++;
    }
    cursor = state->detached;
    guard = 0;
    while (cursor != 0 && guard <= TMPFS_MAX_INODES_LIMIT) {
        struct vfs_node *next;

        if (heap_pointer_valid(cursor, sizeof(*cursor)) == 0) {
            break;
        }
        next = cursor->fs_detached_next;
        if (cursor->private != 0 &&
            heap_pointer_valid(cursor->private,
                               sizeof(struct tmpfs_inode)) != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)cursor->private;

            if (inode->node == cursor &&
                inode->owner_id == state->owner_id) {
                tmpfs_inode_free(state, inode);
            }
        }
        tmpfs_node_clear_fs_fields(cursor, 1);
        cursor = next;
        guard++;
    }
    state->nodes = 0;
    state->detached = 0;
    state->root = 0;
    kfree(state);
}

static void tmpfs_retain(struct vfs_node *node)
{
    struct tmpfs_state *state;
    int added = 0;
    VFS_LOCK_GUARD();

    if (node == 0) {
        return;
    }
    state = tmpfs_state_of(node);
    if (tmpfs_state_sane_mode(state, 1) == 0) {
        return;
    }
    if (node->fs_registered == 0u) {
        if (node->fs_data != state || node->fs_quota_counted != 1u ||
            node->ops != tmpfs_ops()) {
            return;
        }
        tmpfs_registry_add(state, node);
        added = 1;
    }
    if (tmpfs_state_valid_mode(state, node, added) == 0 ||
        tmpfs_detached_valid(state) == 0) {
        if (added != 0) {
            tmpfs_registry_remove(state, node);
        }
        return;
    }
    if (state->refs < ~(uint64_t)0) {
        state->refs++;
    }
}

static void tmpfs_release(struct vfs_node *node)
{
    struct tmpfs_state *state;
    uint64_t accounted = 0;
    VFS_LOCK_GUARD();

    if (node == 0) {
        return;
    }
    state = tmpfs_state_of(node);
    if (state == 0) {
        return;
    }
    if (heap_pointer_valid(state, sizeof(*state)) == 0) {
        tmpfs_node_clear_fs_fields(node, 1);
        return;
    }
    if (tmpfs_state_valid_mode(state, node, 0) == 0) {
        /*
         * Fail closed: remove the dying node from whatever state queues
         * actually contain it, release its quota/ref share, and free the
         * shared state when the final reference is gone.  Unregistered fake
         * nodes never perturb counters belonging to live filesystem state.
         */
        int registered = tmpfs_registry_contains(state, node);
        int detached = tmpfs_detached_contains(state, node);

        if (detached != 0) {
            (void)tmpfs_detached_unlink_node(state, node);
        }
        if (registered == 0) {
            if (state->root == node) {
                state->root = 0;
            }
            tmpfs_node_clear_fs_fields(node, 1);
            return;
        }
        (void)tmpfs_registry_unlink_node(state, node);
        if (state->root == node) {
            state->root = 0;
        }
        accounted = node->fs_accounted_size;
        if (node->private != 0 &&
            heap_pointer_valid(node->private,
                               sizeof(struct tmpfs_inode)) != 0) {
            struct tmpfs_inode *inode =
                (struct tmpfs_inode *)node->private;

            if (inode->node == node &&
                inode->owner_id == state->owner_id) {
                tmpfs_inode_free(state, inode);
            }
        }
        if (state->bytes_used >= accounted) {
            state->bytes_used -= accounted;
        } else {
            state->bytes_used = 0;
        }
        if (state->inodes_used > 0) {
            state->inodes_used--;
        }
        if (state->refs > 0) {
            state->refs--;
        }
        tmpfs_node_clear_fs_fields(node, 1);
        if (state->refs == 0) {
            tmpfs_state_scrub_and_free(state);
        }
        return;
    }

    if (node->fs_detached != 0u) {
        tmpfs_detached_remove(state, node);
    }
    tmpfs_registry_remove(state, node);
    accounted = node->fs_accounted_size;
    if (node->private != 0) {
        struct tmpfs_inode *inode = (struct tmpfs_inode *)node->private;

        node->private = 0;
        tmpfs_inode_free(state, inode);
    }
    if (state->bytes_used >= accounted) {
        state->bytes_used -= accounted;
    } else {
        state->bytes_used = 0;
    }
    if (state->inodes_used > 0) {
        state->inodes_used--;
    }
    if (state->root == node) {
        state->root = 0;
    }
    tmpfs_node_clear_fs_fields(node, 1);
    if (state->refs > 0) {
        state->refs--;
    }
    if (state->refs == 0) {
        tmpfs_state_scrub_and_free(state);
    }
}

static const struct vfs_ops tmpfs_file_ops = {
    tmpfs_read,
    tmpfs_write,
    tmpfs_truncate,
    tmpfs_remove,
    0,
    0,
    tmpfs_retain,
    tmpfs_release,
    tmpfs_reserve_node
};

const struct vfs_ops *tmpfs_ops(void)
{
    return &tmpfs_file_ops;
}

struct vfs_node *tmpfs_create_root_with_limits(uint64_t max_bytes,
                                                uint64_t max_inodes)
{
    struct tmpfs_state *state;
    struct vfs_node *root;
    VFS_LOCK_GUARD();

    /*
     * Reject out-of-range limits explicitly.  Silently substituting the much
     * smaller defaults hides misconfiguration and creates unexpected quota
     * failures (or downgraded isolation) for the caller.
     */
    if (max_bytes == 0 || max_bytes > TMPFS_MAX_BYTES_LIMIT ||
        max_inodes == 0 || max_inodes > TMPFS_MAX_INODES_LIMIT) {
        return 0;
    }

    state = (struct tmpfs_state *)kzalloc(sizeof(*state));
    if (state == 0) {
        return 0;
    }
    state->max_bytes = max_bytes;
    state->max_inodes = max_inodes;
    state->inodes_used = 1;
    state->refs = 1;
    state->owner_id = tmpfs_next_owner_id();

    root = vfs_node_create_root("/", VFS_NODE_DIR, 0755u);
    if (root == 0) {
        kfree(state);
        return 0;
    }
    root->ops = &tmpfs_file_ops;
    root->private = 0;
    root->fs_data = state;
    root->fs_quota_counted = 1;
    state->root = root;
    tmpfs_registry_add(state, root);
    return root;
}

struct vfs_node *tmpfs_create_root(uint64_t max_bytes)
{
    return tmpfs_create_root_with_limits(max_bytes,
                                         TMPFS_DEFAULT_MAX_INODES);
}

uint64_t tmpfs_bytes_used(struct vfs_node *root)
{
    struct tmpfs_state *state;
    uint64_t used;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full(state) == 0) {
        return 0;
    }
    used = state->bytes_used;
    return used;
}

uint64_t tmpfs_inodes_used(struct vfs_node *root)
{
    struct tmpfs_state *state;
    uint64_t used;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full(state) == 0) {
        return 0;
    }
    used = state->inodes_used;
    return used;
}

uint64_t tmpfs_max_bytes(struct vfs_node *root)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full(state) == 0) {
        return 0;
    }
    return state->max_bytes;
}

uint64_t tmpfs_max_inodes(struct vfs_node *root)
{
    struct tmpfs_state *state;
    VFS_LOCK_GUARD();

    state = tmpfs_state_of(root);
    if (state == 0 || state->root != root ||
        tmpfs_state_valid_full(state) == 0) {
        return 0;
    }
    return state->max_inodes;
}
