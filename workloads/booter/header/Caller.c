/* Inputs are supplied by the caller. No lookup, formatting or indexing. */
#include "../Builder.h"
#include <stdbool.h>

/* The issue and both supplied chains stay live in one owner. */
typedef struct { const unsigned char *data; uint64_t size; } Bytes;
typedef struct Custom { Bytes bytes; const struct Custom *next; } Custom;
typedef struct Expected { uint8_t kind; Bytes bytes; const struct Expected *next; } Expected;
typedef struct {
    uint64_t offset;
    uint8_t unexpected;
    uint64_t unexpected_past;
    const Expected *expected;
    const Custom *custom;
} Issue;

enum { MaxMessages = 32 };
static struct {
    Issue issue;
    Expected expected[MaxMessages];
    unsigned char names[MaxMessages][256];
    uint64_t items;
    Custom custom[MaxMessages];
    unsigned char payload[MaxMessages][256];
    uint64_t supplied;
} fixture;

extern bool report(Owner *, uint64_t, const Issue *, const unsigned char *, uint64_t,
                   const uint64_t *, uint64_t);

static unsigned char source[65536];
static uint64_t size;
static uint64_t starts[65537];

/* The instrumented copy only, while both locals are live. */
void snapshot(bool found, const Point *position, const uint64_t *past) {
    fprintf(stderr, "lookup %u %" PRIu64 " %" PRIu64 " %" PRIu64 "\n",
            (unsigned)found, position->line, position->column, *past);
}

static bool live(const unsigned char *base, uint64_t count) {
    if (base == source) return count == size;
    for (uint64_t i = 0; i < fixture.items; ++i)
        if (base == fixture.names[i]) return count == fixture.expected[i].bytes.size;
    for (uint64_t i = 0; i < fixture.supplied; ++i)
        if (base == fixture.payload[i]) return count == fixture.custom[i].bytes.size;
    return false;
}

#include "Span.h"

_Noreturn void assertion_failed(void) { exit(finish(86)); }

int main(int argc, char **argv) {
    uint64_t count, prefix;
    Issue *issue = &fixture.issue;
    bool messages = false, expected = false;
    for (int i = 1; i < argc; ++i) {
        if (!strcmp(argv[i], "--bytes") && !issue->unexpected) issue->unexpected = 1;
        else if (!strcmp(argv[i], "--end") && !issue->unexpected) issue->unexpected = 2;
        else if (!strcmp(argv[i], "--messages") && !messages) messages = true;
        else if (!strcmp(argv[i], "--expected") && !expected) expected = true;
        else return 2;
    }
    if (scanf("%" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64,
              &size, &count, &issue->offset, &issue->unexpected_past,
              &caller.slot, &caller.ceiling, &prefix) != 7 ||
        size > sizeof source || count > sizeof starts / sizeof *starts || !caller.slot ||
        caller.slot > 4096 || caller.ceiling > 4096 || prefix > caller.ceiling) return 2;
    for (uint64_t i = 0; i < count; ++i)
        if (scanf("%" SCNu64, &starts[i]) != 1) return 2;
    if (messages) {
        if (scanf("%" SCNu64, &fixture.supplied) != 1 || fixture.supplied > MaxMessages) return 2;
        for (uint64_t i = 0; i < fixture.supplied; ++i) {
            Custom *node = &fixture.custom[i];
            if (scanf("%" SCNu64, &node->bytes.size) != 1 ||
                node->bytes.size > sizeof fixture.payload[i]) return 2;
            node->bytes.data = fixture.payload[i];
            if (i) fixture.custom[i - 1].next = node;
            else issue->custom = node;
        }
    }
    if (expected) {
        if (scanf("%" SCNu64, &fixture.items) != 1 || fixture.items > MaxMessages) return 2;
        for (uint64_t i = 0; i < fixture.items; ++i) {
            Expected *node = &fixture.expected[i];
            uint64_t kind;
            if (scanf("%" SCNu64 " %" SCNu64, &kind, &node->bytes.size) != 2 ||
                kind > 2 || node->bytes.size > sizeof fixture.names[i]) return 2;
            node->kind = (uint8_t)kind;
            node->bytes.data = fixture.names[i];
            if (i) fixture.expected[i - 1].next = node;
            else issue->expected = node;
        }
    }
    if (getchar() != '\n' || fread(source, 1, size, stdin) != size) return 2;
    for (uint64_t i = 0; i < fixture.supplied; ++i) {
        uint64_t n = fixture.custom[i].bytes.size;
        if (fread(fixture.payload[i], 1, n, stdin) != n) return 2;
    }
    for (uint64_t i = 0; i < fixture.items; ++i) {
        uint64_t n = fixture.expected[i].bytes.size;
        if (fread(fixture.names[i], 1, n, stdin) != n) return 2;
    }
    Builder b = {prefix, prefix, caller.slot + sizeof b};
    caller.base = calloc(1, b.data + b.capacity);
    if (!caller.base) return 1;
    memcpy(caller.base + caller.slot, &b, sizeof b);
    if (fread(caller.base + b.data, 1, prefix, stdin) != prefix) {
        free(caller.base);
        return 2;
    }
    bool result = report(&caller, caller.slot, issue, source, size, starts, count);
    fprintf(stderr, "%s\n", result ? "true" : "false");
    return finish(0);
}
