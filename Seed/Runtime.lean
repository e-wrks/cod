namespace Seed.Emit

/-- C11 support for lexical owners, 32- and 64-bit graphs and static byte literals.
    No operation returns a managed address. Only reservation grows the backing. -/
def runtime (types : String) : String := r#"#include <inttypes.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

"# ++ types ++ r#"
typedef struct Frame {
    unsigned char *data;
    uint64_t used;
    bool wide;
    uint64_t root, rules;
    struct Frame *owned, *next;
    Delivery delivery;
    void *handle;
    void (*dispose)(void *);
} Frame;

typedef struct {
    Frame *frame;
    /* Stable base of immutable or borrowed automatic storage.
       Managed targets keep this null across backing movement. */
    const unsigned char *image;
    uint64_t offset;
} Ref;

/* One proven owner can contain several immutable images. */
static inline bool same_target(Ref left, Ref right) {
    return left.image == right.image && left.offset == right.offset;
}

/* Detach each controller while its declaring C block is still live. */
static inline void attach(Frame *frame, Frame *region) {
    region->next = frame->owned;
    frame->owned = region;
}

static inline void release_to(Frame *frame, Frame *prior) {
    while (frame->owned != prior) {
        Frame *region = frame->owned;
        frame->owned = region->next;
        free(region->data);
    }
}

/* A pending return names the live supplier even for false. Each
   intervening activation drains before releasing its backing.
   Only the destination converts the departure to normal delivery. */
typedef struct {
    Frame *target;
    uint64_t value;
    bool failed;
    int io_error;
} Departure;

static inline void cleanup(Frame *frame) {
    if (frame->dispose) frame->dispose(frame->handle);
    release_to(frame, NULL);
    free(frame->data);
}

static inline Departure finish(Frame *frame, Departure status) {
    cleanup(frame);
    if (status.io_error && status.target == frame) status.target = NULL;
    if (!status.failed && status.target == frame) {
        /* Products have already been copied into the invocation's private
           storage. Only scalar departures carry their payload here. */
        if (frame->delivery.kind == WORD_RESULT) *frame->delivery.word = status.value;
        else if (frame->delivery.kind == BOOL_RESULT) *frame->delivery.flag = status.value;
        else if (frame->delivery.kind != PRODUCT_RESULT && frame->delivery.kind != VOID_RESULT)
            return (Departure){.failed = true};
        return (Departure){0};
    }
    return status;
}

/* An ordinary return has no target. Pending exits after a drain still
   go through finish, even when the original return was ordinary. */
static inline Departure success(Frame *frame) {
    cleanup(frame);
    return (Departure){0};
}

static inline uint64_t available(Frame *frame, uint64_t *start) {
    const uint64_t limit = frame->wide ? UINT64_MAX : UINT64_C(1) << 32;
    if (frame->used > limit - 7) return 0;
    *start = frame->used ? (frame->used + 7) & ~UINT64_C(7) : 8;
    uint64_t end = limit < SIZE_MAX ? limit : SIZE_MAX;
    return *start >= end ? 0 : end - *start;
}

static inline bool reserve(Frame *frame, uint64_t bytes, Ref *result) {
    uint64_t start;
    if (!bytes || bytes > available(frame, &start)) return false;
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

static inline int32_t read32(Ref base, uint64_t delta) {
    int32_t n;
    memcpy(&n, (base.frame ? base.frame->data : base.image) + base.offset + delta, sizeof n);
    return n;
}

static inline uint64_t read64(Ref base, uint64_t delta) {
    uint64_t n;
    memcpy(&n, (base.frame ? base.frame->data : base.image) + base.offset + delta, 8);
    return n;
}

static inline bool element(Ref base, uint64_t index, uint64_t width,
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

static inline void write32(Ref base, uint64_t delta, int32_t value) {
    memcpy(base.frame->data + base.offset + delta, &value, sizeof value);
}

static inline void write64(Ref base, uint64_t delta, uint64_t value) {
    memcpy(base.frame->data + base.offset + delta, &value, 8);
}

static inline void write8(Ref base, uint64_t delta, uint8_t value) {
    base.frame->data[base.offset + delta] = value;
}

/* The owner and the defining rule together identify a singleton.
   Only offsets survive a reservation. Publish the initialized entry last. */
static inline bool rule_receiver(Frame *owner, uint64_t rule, Ref *out) {
    Ref entry = {owner, NULL, owner->rules};
    while (entry.offset) {
        if (read64(entry, 0) == rule) {
            *out = entry;
            return true;
        }
        entry = read_edge(entry, 8);
    }
    if (!reserve(owner, owner->wide ? 16 : 12, &entry)) return false;
    write64(entry, 0, rule);
    write_edge(entry, 8, owner->rules);
    owner->rules = entry.offset;
    *out = entry;
    return true;
}

static inline bool reserve_array(Frame *frame, uint64_t count, uint64_t width, Ref *result) {
    if (count > (UINT64_MAX - 8) / width) return false;
    if (!reserve(frame, 8 + count * width, result)) return false;
    write64(*result, 0, count);
    return true;
}

/* A piece captures only a selection and the original extent. A reservation
   can move either input, even when source and destination are distinct. */
typedef struct { Ref bytes; uint64_t size; } Piece;

static inline Piece text_piece(Ref text) {
    uint64_t size = read64(text, 0);
    text.offset += 8;
    return (Piece){text, size};
}

static inline Piece builder_piece(Ref builder) {
    return (Piece){read_edge(builder, 16), read64(builder, 0)};
}

static inline void copy_piece(Ref dest, uint64_t delta, Piece piece) {
    if (!piece.size) return;
    Ref src = piece.bytes;
    memmove(dest.frame->data + dest.offset + delta,
            (src.frame ? src.frame->data : src.image) + src.offset, (size_t)piece.size);
}

static inline bool init_builder(Frame *owner, Ref *out) {
    /* Two UInt64 counts and one graph-width link, aligned to eight bytes. */
    if (!reserve(owner, 24, out)) return false;
    write64(*out, 0, 0);
    write64(*out, 8, 0);
    write_edge(*out, 16, 0);
    return true;
}

static inline bool append_utf8(Ref out, Piece piece) {
    if (!piece.size) return true;
    Piece old = builder_piece(out);
    if (piece.size > UINT64_MAX - old.size) return false;
    uint64_t need = old.size + piece.size, capacity = read64(out, 8);
    Ref dest = old.bytes;
    if (need > capacity) {
        uint64_t start, room = available(out.frame, &start);
        if (need > room) return false;
        uint64_t grown = capacity <= room / 2 ? capacity * 2 : need;
        if (grown < need) grown = need;
        if (!reserve(out.frame, grown, &dest)) return false;
        copy_piece(dest, 0, old);
        write64(out, 8, grown);
        write_edge(out, 16, dest.offset);
    }
    copy_piece(dest, old.size, piece);
    write64(out, 0, need);
    return true;
}

static inline bool freeze_text(Frame *owner, Piece piece, Ref *result) {
    if (!reserve_array(owner, piece.size, 1, result)) return false;
    copy_piece(*result, 8, piece);
    return true;
}

/* Validate the whole selection before the first write. The decoder
   distinguishes a malformed scalar (zero width) from a bounds failure. */
static inline bool valid_span(Ref bytes, uint64_t first, uint64_t past) {
    if (first > past || past > read64(bytes, 0)) return false;
    while (first < past) {
        uint32_t rune;
        uint64_t width;
        if (!decode_utf8(&rune, first, past, bytes, &width) || !width) return false;
        first += width;
    }
    return true;
}

static inline Piece byte_span(Ref bytes, uint64_t first, uint64_t past) {
    bytes.offset += 8 + first;
    return (Piece){bytes, past - first};
}

static inline bool text_bounds(Ref text, uint64_t first, uint64_t past) {
    /* String is well formed. Check both endpoints even for an empty slice. */
    uint64_t size = read64(text, 0);
    return first <= past && past <= size &&
        (first == size || (read8(text, 8 + first) & 0xc0) != 0x80) &&
        (past == size || (read8(text, 8 + past) & 0xc0) != 0x80);
}

/* Synchronous native loans of named managed byte arrays. Validate the
   header and extent before exposing the offset, including an empty slice. */
typedef struct { const Frame *owner; uint64_t offset, size; } NativeInput;
typedef struct { Frame *owner; uint64_t offset, size; } NativeOutput;

static inline bool byte_extent(Ref r, uint64_t *size) {
    if (!r.frame || !r.offset || r.offset % 8 || r.offset > r.frame->used ||
        r.frame->used - r.offset < 8) return false;
    *size = read64(r, 0);
    return *size <= r.frame->used - r.offset - 8;
}

static inline const unsigned char *input_bytes(NativeInput loan) {
    return loan.owner->data + loan.offset;
}
static inline unsigned char *output_bytes(NativeOutput loan) {
    return loan.owner->data + loan.offset;
}

typedef enum {
    COD_NATIVE_OK, COD_NATIVE_IO, COD_NATIVE_FAILED, COD_NATIVE_BOUNDARY_ERROR
} NativeCode;
typedef struct { NativeCode code; int os_error; } NativeStatus;

static inline Departure native_failure(NativeStatus status) {
    if (status.code == COD_NATIVE_IO && status.os_error > 0)
        return (Departure){.failed = true, .io_error = status.os_error};
    fputs(status.code == COD_NATIVE_FAILED ? "COD_NATIVE_FAILED\n" :
          "COD_NATIVE_BOUNDARY_ERROR\n", stderr);
    return (Departure){.failed = true};
}

"#

/-- Only a program that reads launch arguments needs this host adapter.
    Both the table and its texts keep offsets while reserve_array can move them. -/
def launchMain : String := r#"static bool prepare_arguments(Frame *owner, int argc, char **argv, Ref *args) {
    const uint64_t width = owner->wide ? 8 : 4;
    if (!reserve_array(owner, argc, width, args)) return false;
    for (int i = 0; i < argc; ++i) {
        uint64_t n = strlen(argv[i]);
        Ref text;
        if (!reserve_array(owner, n, 1, &text)) return false;
        memcpy(owner->data + text.offset + 8, argv[i], n);
        if (!valid_span(text, 0, n)) return false;
        write_edge(*args, 8 + i * width, text.offset);
    }
    return true;
}

int main(int argc, char **argv) {
    Frame launch = {0};
    Ref arguments;
    if (!prepare_arguments(&launch, argc, argv, &arguments)) {
        cleanup(&launch);
        return EXIT_FAILURE;
    }
    Departure d = start(arguments);
    cleanup(&launch);
"#

end Seed.Emit
