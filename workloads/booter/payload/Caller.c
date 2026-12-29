/* Private storage and observer. P is a stable view until the call
   returns. Each reservation moves N, including an empty allocation. */
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { unsigned char *base; size_t used, limit; } Owner;
typedef struct { const Owner *owner; uint64_t offset; } Saved;
typedef struct { const unsigned char *base; uint64_t count; } Source;
extern Saved copy_payload(Source, Owner *);

static Owner region;
static Saved saved[64];
static size_t delivered;
static uint64_t pending;
static unsigned char input[65536];

static bool move(Owner *owner, size_t capacity) {
    unsigned char *fresh = malloc(capacity);
    if (!fresh) return false;
    if (owner->base) {
        memcpy(fresh, owner->base, owner->used);
        free(owner->base);
    }
    owner->base = fresh;
    return true;
}

uint64_t reserve_bytes(Owner *owner, uint64_t count, uint64_t fill) {
    if (owner != &region || pending || fill > UINT8_MAX) abort();
    size_t left = owner->limit - owner->used;
    if (left < sizeof count || count > left - sizeof count) return 0;
    size_t offset = owner->used, size = offset + sizeof count + count;
    if (!move(owner, size)) return 0;
    memcpy(owner->base + offset, &count, sizeof count);
    memset(owner->base + offset + sizeof count, (int)fill, count);
    owner->used = size;
    pending = offset;
    return offset;
}

uint64_t byte_count(const Owner *owner, uint64_t offset) {
    uint64_t size;
    if (owner != &region || !offset || offset > owner->used ||
        owner->used - offset < sizeof size) abort();
    memcpy(&size, owner->base + offset, sizeof size);
    if (size > owner->used - offset - sizeof size) abort();
    return size;
}

void write_byte(Owner *owner, uint64_t offset, uint64_t index, uint64_t value) {
    if (offset != pending || value > UINT8_MAX || index >= byte_count(owner, offset)) abort();
    owner->base[offset + sizeof(uint64_t) + index] = (unsigned char)value;
}

/* Only the instrumented IR calls this after source reads. Force the
   previous allocation base to expire before the immediate store. */
void observed(int event) {
    fputc(event, stderr);
    if (event == 'R' && !move(&region, region.used)) abort();
}

static void show(FILE *out, const Owner *owner, uint64_t offset) {
    uint64_t size = byte_count(owner, offset);
    fprintf(out, "%" PRIu64 " %" PRIu64 " ", offset, size);
    for (uint64_t i = 0; i < size; ++i)
        fprintf(out, "%02x", (unsigned)owner->base[offset + sizeof size + i]);
    fputc('\n', out);
}

static _Noreturn void finish(int status) {
    for (size_t i = 0; i < delivered; ++i) show(stdout, saved[i].owner, saved[i].offset);
    if (pending) {
        fputs("unfinished ", stderr);
        show(stderr, &region, pending);
    }
    free(region.base);
    if (fflush(stdout) || fflush(stderr)) status = 74;
    exit(status);
}

_Noreturn void reservation_failed(void) {
    fputs("reservation\n", stderr);
    finish(88);
}

_Noreturn void bounds_error(uint64_t index, uint64_t count) {
    fprintf(stderr, "index %" PRIu64 " count %" PRIu64 "\n", index, count);
    finish(87);
}

int main(void) {
    size_t calls;
    if (scanf("%zu%zu", &region.limit, &calls) != 2 || !region.limit || calls > 64) return 64;
    region.used = 1;
    while (delivered < calls) {
        size_t count;
        if (scanf("%zu", &count) != 1 || count > sizeof input || getchar() != '\n' ||
            fread(input, 1, count, stdin) != count) finish(64);
        Saved ref = copy_payload((Source){input, count}, &region);
        if (ref.owner != &region || !pending || ref.offset != pending) abort();
        saved[delivered++] = ref;
        pending = 0;
        memset(input, 0xa5, count);
    }
    finish(0);
}
