namespace Seed.Emit

/-- C11 support for lexical owners, 32- and 64-bit graphs and static byte literals.
    No operation returns a managed address. Only reservation grows the backing. -/
def runtime : String := r#"#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct Frame {
    unsigned char *data;
    uint64_t used;
    bool wide;
    uint64_t root;
    struct Frame *owned, *next;
} Frame;

typedef struct {
    Frame *frame;
    const unsigned char *image;
    uint64_t offset;
} Ref;

/* Controllers for region bindings live until the enclosing activation exits. */
static inline void attach(Frame *frame, Frame *region) {
    region->next = frame->owned;
    frame->owned = region;
}

static inline int finish(Frame *frame, int status) {
    for (Frame *region = frame->owned; region; region = region->next)
        free(region->data);
    free(frame->data);
    return status;
}

static inline bool reserve(Frame *frame, uint64_t bytes, Ref *result) {
    const uint64_t limit = frame->wide ? UINT64_MAX : UINT64_C(1) << 32;
    if (frame->used > limit - 7) return false;
    uint64_t start = frame->used ? (frame->used + 7) & ~UINT64_C(7) : 8;
    if (start >= limit || bytes > limit - start || start + bytes > SIZE_MAX) return false;
    unsigned char *data = realloc(frame->data, (size_t)(start + bytes));
    if (!data) return false;
    if (!frame->used) memcpy(data, "CoDframe", 8);
    frame->data = data;
    frame->used = start + bytes;
    *result = (Ref){frame, NULL, start};
    return true;
}

/* The stored offset names a target in the containing object's owner. */
static inline Ref read_edge(Ref base, uint64_t delta) {
    uint64_t offset;
    if (base.frame->wide) {
        memcpy(&offset, base.frame->data + base.offset + delta, sizeof offset);
    } else {
        uint32_t narrow;
        memcpy(&narrow, base.frame->data + base.offset + delta, sizeof narrow);
        offset = narrow;
    }
    return (Ref){base.frame, NULL, offset};
}

static inline void write_edge(Ref base, uint64_t delta, uint64_t offset) {
    if (base.frame->wide) {
        memcpy(base.frame->data + base.offset + delta, &offset, sizeof offset);
    } else {
        /* The stored selection belongs to this same bounded graph. */
        uint32_t narrow = (uint32_t)offset;
        memcpy(base.frame->data + base.offset + delta, &narrow, sizeof narrow);
    }
}

static inline uint64_t read64(Ref base, uint64_t delta) {
    uint64_t n;
    memcpy(&n, (base.frame ? base.frame->data : base.image) + base.offset + delta, 8);
    return n;
}

static inline bool element(Ref base, uint64_t index, uint32_t width,
                           uint64_t *delta, const char *site) {
    uint64_t size = read64(base, 0);
    if (index >= size) {
        fprintf(stderr, "%s: IndexOutOfBoundsError: %" PRIu64 " outside [0, %" PRIu64 ")\n",
                site, index, size);
        return false;
    }
    /* A successful reservation or static literal fits the whole array. */
    *delta = 8 + index * width;
    return true;
}

static inline uint8_t read8(Ref base, uint64_t delta) {
    return (base.frame ? base.frame->data : base.image)[base.offset + delta];
}

/* std:text-storage.try_decode_utf8. A miss leaves the Rune slot intact. */
static inline bool decode_utf8(uint32_t *dest, uint64_t first, uint64_t limit,
                               Ref bytes, uint64_t *width) {
    if (first > limit || limit > read64(bytes, 0)) return false;
    *width = 0;
    if (first == limit) return true;
    uint8_t lead = read8(bytes, 8 + first);
    uint32_t n, point;
    if (lead < 0x80) { n = 1; point = lead; }
    else if (lead >= 0xc2 && lead <= 0xdf) { n = 2; point = lead & 31; }
    else if (lead >= 0xe0 && lead <= 0xef) { n = 3; point = lead & 15; }
    else if (lead >= 0xf0 && lead <= 0xf4) { n = 4; point = lead & 7; }
    else return true;
    if (n > limit - first) return true;
    for (uint32_t j = 1; j < n; ++j) {
        uint8_t b = read8(bytes, 8 + first + j);
        if ((b & 0xc0) != 0x80) return true;
        point = (point << 6) | (b & 63);
    }
    if ((n == 3 && point < 0x800) || (n == 4 && point < 0x10000) ||
        (point >= 0xd800 && point <= 0xdfff) || point > 0x10ffff) return true;
    *dest = point;
    *width = n;
    return true;
}

static inline void write64(Ref base, uint64_t delta, uint64_t value) {
    memcpy(base.frame->data + base.offset + delta, &value, 8);
}

static inline void write8(Ref base, uint64_t delta, uint8_t value) {
    base.frame->data[base.offset + delta] = value;
}

static inline bool array_fill(Frame *frame, uint64_t count, uint32_t width,
                              uint64_t fill, Ref *result) {
    if (count > (UINT32_MAX - 8) / width) return false;
    if (!reserve(frame, 8 + count * width, result)) return false;
    write64(*result, 0, count);
    for (uint64_t i = 0; i < count; ++i) {
        uint64_t delta = 8 + width * i;
        if (width == 1) write8(*result, delta, (uint8_t)fill);
        else write64(*result, delta, fill);
    }
    return true;
}

"#

end Seed.Emit
