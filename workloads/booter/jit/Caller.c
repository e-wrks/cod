/* Private linked probe. The production reader supplies the line index.
   Keep both counted loans live until the final synchronous invocation. */
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { const unsigned char *data; uint64_t size; } Bytes;
typedef struct { const uint64_t *data; uint64_t count; } Lines;
typedef struct { uint64_t line, column; } Pair;
extern void locate(Bytes source, Lines lines, uint64_t first, uint64_t past,
                   Pair *start, Pair *finish);

/* The failure sink can still inspect both of the caller's live records. */
static Pair points[2];

static void observe(FILE *stream) {
    fprintf(stream, "%" PRIu64 " %" PRIu64 " %" PRIu64 " %" PRIu64 "\n",
            points[0].line, points[0].column, points[1].line, points[1].column);
}

_Noreturn void assertion_failed(void) {
    observe(stderr);
    fflush(stderr);
    _Exit(86);
}

_Noreturn void bounds_error(uint64_t index, uint64_t count) {
    fprintf(stderr, "index %" PRIu64 " count %" PRIu64 "\n", index, count);
    observe(stderr);
    fflush(stderr);
    _Exit(87);
}

static int visit(unsigned char *source, uint64_t size, uint64_t *starts, uint64_t count, Pair *finish) {
    for (uint64_t i = 0; i < count; ++i)
        if (scanf("%" SCNu64, &starts[i]) != 1) return 64;
    if (getchar() != '\n' || fread(source, 1, size, stdin) != size) return 64;
    uint64_t first, past;
    int status;
    while ((status = scanf("%" SCNu64 "%" SCNu64, &first, &past)) == 2) {
        points[0] = (Pair){101, 102};
        points[1] = (Pair){201, 202};
        locate((Bytes){source, size}, (Lines){starts, count}, first, past, points, finish);
        observe(stdout);
    }
    if (status != EOF || ferror(stdin)) return 64;
    return fflush(stdout) || ferror(stdout) ? 74 : 0;
}

int main(int argc, char **argv) {
    if (argc != 1 && (argc != 2 || strcmp(argv[1], "--alias"))) return 64;
    uint64_t size, count;
    if (scanf("%" SCNu64 "%" SCNu64, &size, &count) != 2 ||
        size > 1000000 || count == 0 || count > size + 1) return 64;
    unsigned char *source = malloc(size ? size : 1);
    uint64_t *starts = calloc(count, sizeof *starts);
    Pair *finish = argc == 2 ? points : points + 1;
    int status = source && starts ? visit(source, size, starts, count, finish) : 1;
    free(starts);
    free(source);
    return status;
}
