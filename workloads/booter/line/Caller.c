/* Observe a supplied source, index and offset. Do not locate or
   validate the line here. Keep both loans live through each call. */
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { uint64_t line, column; } Point;
extern bool try_line(const unsigned char *, uint64_t, const uint64_t *, uint64_t,
                     uint64_t, Point *, uint64_t *);
static Point point;
static uint64_t past;

static void report(FILE *stream, const char *outcome) {
    fprintf(stream, "%s %" PRIu64 " %" PRIu64 " %" PRIu64 "\n", outcome, point.line, point.column, past);
}

_Noreturn void assertion_failed(void) {
    report(stderr, "assert");
    fflush(stderr);
    _Exit(86);
}

_Noreturn void bounds_error(uint64_t index, uint64_t count) {
    fprintf(stderr, "index %" PRIu64 " count %" PRIu64 " ", index, count);
    report(stderr, "bounds");
    fflush(stderr);
    _Exit(87);
}

static int visit(unsigned char *text, uint64_t size, uint64_t *lines, uint64_t count) {
    for (uint64_t i = 0; i < count; ++i)
        if (scanf("%" SCNu64, &lines[i]) != 1) return 64;
    if (getchar() != '\n' || fread(text, 1, size, stdin) != size) return 64;
    int status;
    uint64_t offset;
    while ((status = scanf("%" SCNu64, &offset)) == 1) {
        point = (Point){101, 102};
        past = 103;
        bool found = try_line(text, size, lines, count, offset, &point, &past);
        report(stdout, found ? "true" : "false");
    }
    if (status != EOF) return 64;
    return ferror(stdin) || ferror(stdout) || fflush(stdout) ? 74 : 0;
}

int main(void) {
    uint64_t size, count;
    if (scanf("%" SCNu64 " %" SCNu64, &size, &count) != 2 ||
        count > SIZE_MAX / sizeof(uint64_t)) return 64;
    unsigned char *text = malloc(size ? size : 1);
    uint64_t *lines = malloc((count ? count : 1) * sizeof *lines);
    int status = text && lines ? visit(text, size, lines, count) : 74;
    free(lines);
    free(text);
    return status;
}
