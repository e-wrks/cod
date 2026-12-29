/* Inputs are supplied by the caller. No lookup, formatting or indexing. */
#include "../Builder.h"
#include <stdbool.h>

/* The list bodies are outside this cut. Supply distinct live heads
   in the same fixture owner as the diagnostic. */
typedef struct { unsigned char identity; } Custom;
typedef struct { unsigned char identity; } Expected;
typedef struct {
    uint64_t offset;
    uint8_t unexpected;
    uint64_t unexpected_past;
    const Expected *expected;
    const Custom *custom;
} Issue;

static struct { Issue issue; Expected expected; Custom custom; } fixture;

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

#include "Span.h"

_Noreturn void observe_entry(Owner *owner, uint64_t slot, const void *argument) {
    if (owner != &caller || slot != caller.slot) abort();
    if (argument == &fixture.issue) fputs("expected\n", stderr);
    else if (argument == &fixture.custom && argument == fixture.issue.custom) fputs("custom\n", stderr);
    else abort();
    exit(finish(0));
}

_Noreturn void assertion_failed(void) { exit(finish(86)); }

int main(int argc, char **argv) {
    uint64_t count, prefix;
    Issue *issue = &fixture.issue;
    for (int i = 1; i < argc; ++i) {
        if (!strcmp(argv[i], "--bytes") && !issue->unexpected) issue->unexpected = 1;
        else if (!strcmp(argv[i], "--end") && !issue->unexpected) issue->unexpected = 2;
        else if (!strcmp(argv[i], "--custom")) issue->custom = &fixture.custom;
        else if (!strcmp(argv[i], "--expected")) issue->expected = &fixture.expected;
        else return 2;
    }
    if (scanf("%" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64,
              &size, &count, &issue->offset, &issue->unexpected_past,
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
    if (report(&caller, caller.slot, issue, source, size, starts, count)) abort();
    fprintf(stderr, "false\n");
    return finish(0);
}
