/* Private linked probe. The production reader supplies the line index.
   Keep both counted loans live until the final synchronous invocation. */
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { const unsigned char *data; uint64_t size; } Bytes;
typedef struct { const uint64_t *data; uint64_t count; } Lines;
typedef struct { uint64_t line, column; } Pair;
extern Pair locate(Bytes source, Lines lines, uint64_t offset);

_Noreturn void assertion_failed(void) { _Exit(86); }

_Noreturn void bounds_error(uint64_t index, uint64_t count) {
    fprintf(stderr, "index %" PRIu64 " count %" PRIu64 "\n", index, count);
    fflush(stderr);
    _Exit(87);
}

static int visit(unsigned char *source, uint64_t size, uint64_t *starts, uint64_t count) {
    for (uint64_t i = 0; i < count; ++i)
        if (scanf("%" SCNu64, &starts[i]) != 1) return 64;
    if (getchar() != '\n' || fread(source, 1, size, stdin) != size) return 64;
    uint64_t offset;
    int status;
    while ((status = scanf("%" SCNu64, &offset)) == 1) {
        Pair point = locate((Bytes){source, size}, (Lines){starts, count}, offset);
        printf("%" PRIu64 " %" PRIu64 "\n", point.line, point.column);
    }
    if (status != EOF || ferror(stdin)) return 64;
    return fflush(stdout) || ferror(stdout) ? 74 : 0;
}

int main(void) {
    uint64_t size, count;
    if (scanf("%" SCNu64 "%" SCNu64, &size, &count) != 2 ||
        size > 1000000 || count == 0 || count > size + 1) return 64;
    unsigned char *source = malloc(size ? size : 1);
    uint64_t *starts = calloc(count, sizeof *starts);
    int status = source && starts ? visit(source, size, starts, count) : 1;
    free(starts);
    free(source);
    return status;
}
