namespace Seed.Emit

/-- C11 support for the default 32-bit lexical owners and static byte literals.
    No operation returns a managed address. Only reservation grows the backing. -/
def runtime : String := r#"#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    unsigned char *data;
    uint64_t used;
} Frame;

typedef struct {
    Frame *frame;
    const unsigned char *image;
    uint32_t offset;
} Ref;

static inline int finish(Frame *frame, int status) {
    free(frame->data);
    return status;
}

static inline bool reserve(Frame *frame, uint64_t bytes, Ref *result) {
    const uint64_t limit = UINT64_C(1) << 32;
    uint64_t start = frame->used ? (frame->used + 7) & ~UINT64_C(7) : 8;
    if (start >= limit || bytes > limit - start || start + bytes > SIZE_MAX) return false;
    unsigned char *data = realloc(frame->data, (size_t)(start + bytes));
    if (!data) return false;
    if (!frame->used) memcpy(data, "CoDframe", 8);
    frame->data = data;
    frame->used = start + bytes;
    *result = (Ref){frame, NULL, (uint32_t)start};
    return true;
}

static inline uint64_t read64(Ref base, uint32_t delta) {
    uint64_t n;
    memcpy(&n, (base.frame ? base.frame->data : base.image) + base.offset + delta, 8);
    return n;
}

static inline bool element(Ref base, uint64_t index, uint32_t width,
                           uint32_t *delta, const char *site) {
    uint64_t size = read64(base, 0);
    if (index >= size) {
        fprintf(stderr, "%s: IndexOutOfBoundsError: %" PRIu64 " outside [0, %" PRIu64 ")\n",
                site, index, size);
        return false;
    }
    /* A successful reservation or static literal fits the whole array. */
    *delta = (uint32_t)(8 + index * width);
    return true;
}

static inline uint8_t read8(Ref base, uint32_t delta) {
    return (base.frame ? base.frame->data : base.image)[base.offset + delta];
}

static inline void write64(Ref base, uint32_t delta, uint64_t value) {
    memcpy(base.frame->data + base.offset + delta, &value, 8);
}

static inline void write8(Ref base, uint32_t delta, uint8_t value) {
    base.frame->data[base.offset + delta] = value;
}

static inline bool array_fill(Frame *frame, uint64_t count, uint32_t width,
                              uint64_t fill, Ref *result) {
    if (count > (UINT32_MAX - 8) / width) return false;
    if (!reserve(frame, 8 + count * width, result)) return false;
    write64(*result, 0, count);
    for (uint64_t i = 0; i < count; ++i) {
        uint32_t delta = (uint32_t)(8 + width * i);
        if (width == 1) write8(*result, delta, (uint8_t)fill);
        else write64(*result, delta, fill);
    }
    return true;
}

"#

end Seed.Emit
