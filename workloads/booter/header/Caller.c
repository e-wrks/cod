/* Inputs are supplied by the caller. No lookup, formatting or indexing. */
#include "../Builder.h"
#include <stdbool.h>

typedef struct { uint64_t offset, unexpected_past; } Issue;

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

_Noreturn void excerpt(Owner *out, uint64_t slot, const unsigned char *text, uint64_t count,
                       uint64_t first, uint64_t past) {
    if (out != &caller || slot != caller.slot || text != source || count != size) abort();
    fprintf(stderr, "excerpt %" PRIu64 " %" PRIu64 "\n", first, past);
    exit(finish(0));
}

_Noreturn void assertion_failed(void) { exit(finish(86)); }

int main(void) {
    uint64_t count, prefix;
    Issue issue;
    if (scanf("%" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64,
              &size, &count, &issue.offset, &issue.unexpected_past,
              &caller.slot, &caller.ceiling, &prefix) != 7 ||
        size > sizeof source || count > sizeof starts / sizeof *starts || !caller.slot ||
        caller.slot > 4096 || caller.ceiling > 4096 || prefix > caller.ceiling) return 2;
    for (uint64_t i = 0; i < count; ++i)
        if (scanf("%" SCNu64, &starts[i]) != 1) return 2;
    if (getchar() != '\n' || fread(source, 1, size, stdin) != size) return 2;
    Builder b = {prefix, prefix, caller.slot + sizeof b};
    caller.base = calloc(1, b.data + b.capacity);
    if (!caller.base) return 1;
    memcpy(caller.base + caller.slot, &b, sizeof b);
    if (fread(caller.base + b.data, 1, prefix, stdin) != prefix) {
        free(caller.base);
        return 2;
    }
    if (report(&caller, caller.slot, &issue, source, size, starts, count)) abort();
    fprintf(stderr, "false\n");
    return finish(0);
}
