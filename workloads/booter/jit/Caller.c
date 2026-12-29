/* Consume the result only after the call has returned. This private
   probe has no handler for an assertion failure. */
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { const uint64_t *data; uint64_t count; } Lines;
typedef struct { uint64_t line, column; } Pair;
extern Pair locate(Lines lines, uint64_t low, uint64_t offset);

_Noreturn void assertion_failed(void) { _Exit(86); }

int main(void) {
    /* Starts for "abcdef\nabc". The runner supplies the already selected
       predecessor and a valid byte position, including EOF. */
    static const uint64_t starts[] = {0, 7};
    uint64_t low, offset;
    if (scanf("%" SCNu64 " %" SCNu64, &low, &offset) != 2) return 64;
    Pair result = locate((Lines){starts, 2}, low, offset);
    printf("%" PRIu64 " %" PRIu64 "\n", result.line, result.column);
    return fflush(stdout) == 0 ? 0 : 74;
}
