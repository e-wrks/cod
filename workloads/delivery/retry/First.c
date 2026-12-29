/* Refuse the first record before accepting any bytes. Only the retry
   succeeds. The next two callers each get one refusal of their own. */
#ifdef NDEBUG
#error The delivery observer requires assertions
#endif
#include <assert.h>
#include <errno.h>
#include <unistd.h>

typedef struct { int writes, flushes; } Attempt;
static Attempt attempts[4];
static unsigned opened, closed;
static const NativeStatus ok = {COD_NATIVE_OK, 0};

static void check_exit(void) {
    assert(opened == 4 && closed == 4);
}

NativeStatus cod_new_StandardError(void **out) {
    if (opened == 0) assert(atexit(check_exit) == 0);
    assert(opened == closed && opened < 4);
    *out = &attempts[opened++];
    return ok;
}

NativeStatus cod_native_error_write(void *payload, NativeInput bytes) {
    Attempt *attempt = payload;
    assert(attempt == &attempts[closed] && !attempt->writes);
    ++attempt->writes;
    assert(bytes.size == 2 && !memcmp(input_bytes(bytes), "ok", 2));
    if (closed != 1) return (NativeStatus){COD_NATIVE_IO, EIO};
    assert(write(STDERR_FILENO, input_bytes(bytes), 2) == 2);
    return ok;
}

NativeStatus cod_native_error_flush(void *payload) {
    Attempt *attempt = payload;
    assert(attempt == &attempts[1] && attempt->writes == 1);
    ++attempt->flushes;
    return ok;
}

void cod_dispose_StandardError(void *payload) {
    Attempt *attempt = payload;
    assert(closed < opened && attempt == &attempts[closed]);
    assert(attempt->writes == 1 && attempt->flushes == (closed == 1));
    ++closed;
}
