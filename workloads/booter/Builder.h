/* Private single-builder storage shared by the linked observers.
   Input pieces live in separate, stable image or lexical owners. */
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { uint64_t line, column; } Point;
typedef struct { uint64_t size, capacity, data; } Builder;
typedef struct {
    unsigned char *base;
    uint64_t slot, ceiling;
    unsigned calls, moves;
} Owner;

static Owner caller;

static Builder resolve(const Owner *owner, uint64_t slot) {
    Builder b;
    memcpy(&b, owner->base + slot, sizeof b);
    return b;
}

uint64_t append_utf8(Owner *owner, uint64_t slot, const unsigned char *image, uint64_t offset) {
    if (owner != &caller || slot != owner->slot || !slot || offset != 8) abort();
    ++owner->calls;
    uint64_t length;
    memcpy(&length, image + offset, sizeof length);
    const unsigned char *bytes = image + offset + sizeof length;
    Builder b = resolve(owner, slot);
    if (length > owner->ceiling - b.size) {
        fprintf(stderr, "refused byte %u\n", (unsigned)bytes[0]);
        return 0;
    }
    uint64_t need = b.size + length;
    if (need > b.capacity) {
        uint64_t capacity = b.capacity * 2;
        if (capacity < need) capacity = need;
        if (capacity > owner->ceiling) capacity = owner->ceiling;
        unsigned char *next = malloc(b.data + capacity);
        if (!next) return 0;
        memcpy(next, owner->base, b.data + b.size);
        free(owner->base);
        owner->base = next;
        b.capacity = capacity;
        ++owner->moves;
    }
    memcpy(owner->base + b.data + b.size, bytes, length);
    b.size = need;
    memcpy(owner->base + slot, &b, sizeof b);
    return 1;
}

static int finish(int status) {
    Builder b = resolve(&caller, caller.slot);
    fprintf(stderr, "%u calls %u moves\n", caller.calls, caller.moves);
    if (fwrite(caller.base + b.data, 1, b.size, stdout) != b.size || fflush(stdout)) status = 74;
    free(caller.base);
    caller.base = NULL;
    return status;
}

_Noreturn void storage_failed(void) { exit(finish(88)); }

_Noreturn void bounds_error(uint64_t index, uint64_t limit) {
    fprintf(stderr, "bounds %" PRIu64 " %" PRIu64 "\n", index, limit);
    exit(finish(87));
}
