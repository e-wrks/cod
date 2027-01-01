/* Borrow fd 0 exclusively. Never close it or change its status flags.
   Only the byte counts survive a writable loan. */
#include <errno.h>
#include <limits.h>
#include <unistd.h>

typedef struct {
    uint64_t total, count;
} StandardInput;

NativeStatus cod_new_StandardInput(void **out) {
    StandardInput *stream = calloc(1, sizeof *stream);
    if (!stream) return (NativeStatus){COD_NATIVE_FAILED, 0};
    *out = stream;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

void cod_dispose_StandardInput(void *payload) {
    free(payload);
}

NativeStatus cod_native_stdin_fill(void *payload, NativeOutput bytes) {
    StandardInput *stream = payload;
    stream->count = 0;
    while (stream->count < bytes.size) {
        uint64_t room = bytes.size - stream->count;
        if (room > SSIZE_MAX) room = SSIZE_MAX;
        ssize_t n = read(STDIN_FILENO, output_bytes(bytes) + stream->count, room);
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) return (NativeStatus){COD_NATIVE_IO, errno};
        if (!n) break;
        if ((uint64_t)n > SIZE_MAX - stream->total)
            return (NativeStatus){COD_NATIVE_IO, EOVERFLOW};
        stream->total += (uint64_t)n;
        stream->count += (uint64_t)n;
    }
    return (NativeStatus){COD_NATIVE_OK, 0};
}

NativeStatus cod_native_stdin_count(void *payload, uint64_t *count) {
    StandardInput *stream = payload;
    *count = stream->count;
    return (NativeStatus){COD_NATIVE_OK, 0};
}
