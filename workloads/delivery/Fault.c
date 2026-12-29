/* Test provider for the nested caller. Keep a distinct session per borrow
   so a write through the wrong installation is visible even on success. */
#ifdef NDEBUG
#error The delivery observer requires assertions
#endif
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>

typedef struct {
    int writes, flushes;
    unsigned char pending[512];
    size_t used;
} Session;

static Session host, command;
static int attempts, releases;
static const NativeStatus ok = {COD_NATIVE_OK, 0};
static const NativeStatus failure = {COD_NATIVE_IO, EIO};

static int fault(const char *name) {
    return !strcmp(getenv("FAULT"), name);
}

static void check_exit(void) {
    assert(attempts == 2 && releases == (fault("acquire") ? 1 : 2));
    assert(host.writes == 1 && host.flushes == 1);
    int written = fault("acquire") ? 0 : fault("first") || fault("partial") ? 1 : 2;
    assert(command.writes == written);
    assert(command.flushes == (fault("flush") || fault("none")));
}

NativeStatus cod_new_StandardError(void **out) {
    if (++attempts == 1) {
        assert(atexit(check_exit) == 0);
        *out = &host;
    } else {
        assert(attempts == 2);
        if (fault("acquire")) return failure;
        *out = &command;
    }
    return ok;
}

void cod_dispose_StandardError(void *payload) {
    if (payload == &command) assert(releases == 0);
    else assert(payload == &host && host.flushes == 1);
    ++releases;
}

NativeStatus cod_native_error_write(void *payload, NativeInput bytes) {
    Session *session = payload;
    ++session->writes;
    const unsigned char *data = input_bytes(bytes);
    if (session == &host) {
        assert(releases == !fault("acquire"));
        assert(bytes.size == 5 && !memcmp(data, "host\n", 5));
    } else {
        assert(session == &command && releases == 0);
        if (fault("first") || (fault("second") && session->writes == 2)) return failure;
        if (fault("partial")) {
            assert(bytes.size > 7 && write(2, data, 7) == 7);
            return failure;
        }
        if (fault("flush")) {
            assert(bytes.size <= sizeof session->pending - session->used);
            memcpy(session->pending + session->used, data, bytes.size);
            session->used += bytes.size;
            return ok;
        }
    }
    assert(write(2, data, bytes.size) == (ssize_t)bytes.size);
    return ok;
}

NativeStatus cod_native_error_flush(void *payload) {
    Session *session = payload;
    ++session->flushes;
    if (session == &command && fault("flush")) {
        assert(session->writes == 2 && session->used > 0);
        /* A read-only descriptor rejects the first attempted drain. */
        int fd = open("/dev/null", O_RDONLY);
        assert(fd >= 0);
        assert(write(fd, session->pending, session->used) == -1 && errno == EBADF);
        close(fd);
        return (NativeStatus){COD_NATIVE_IO, EBADF};
    }
    return ok;
}
