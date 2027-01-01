/* Shared synchronous delivery to a borrowed POSIX standard descriptor. */
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>

typedef struct { int fd; } Descriptor;

static NativeStatus delivery_error(int code) {
    return (NativeStatus){COD_NATIVE_IO, code};
}

/* Block only in this thread. A positive short count from a broken pipe
   can also leave SIGPIPE pending. Never replay any part of a record. */
static int send_record(int fd, const void *data, size_t size) {
    sigset_t pipe, before, pending;
    sigemptyset(&pipe);
    sigaddset(&pipe, SIGPIPE);
    int rc = pthread_sigmask(SIG_BLOCK, &pipe, &before);
    if (rc) return rc;
    if (sigpending(&pending)) {
        rc = errno;
    } else if (sigismember(&pending, SIGPIPE)) {
        /* sigpending cannot separate host process and thread signals. */
        rc = EBUSY;
    } else {
        ssize_t wrote = write(fd, data, size);
        if (wrote < 0) rc = errno;
        else if ((size_t)wrote != size) rc = EIO;
        if (rc == EPIPE || (wrote > 0 && (size_t)wrote < size)) {
            const struct timespec now = {0, 0};
            while (sigtimedwait(&pipe, NULL, &now) < 0 && errno == EINTR) {}
        }
    }
    int restore = pthread_sigmask(SIG_SETMASK, &before, NULL);
    return rc ? rc : restore;
}

static NativeStatus borrow_descriptor(int fd, void **out) {
    int flags = fcntl(fd, F_GETFL);
    if (flags < 0) return delivery_error(errno);
    if ((flags & O_ACCMODE) == O_RDONLY) return delivery_error(EBADF);
    Descriptor *session = malloc(sizeof *session);
    if (!session) return (NativeStatus){COD_NATIVE_FAILED, 0};
    session->fd = fd;
    *out = session;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

static NativeStatus write_buffer(void *payload, NativeInput bytes) {
    Descriptor *session = payload;
    if (bytes.size > SSIZE_MAX) return delivery_error(EOVERFLOW);
    int rc = send_record(session->fd, input_bytes(bytes), (size_t)bytes.size);
    if (rc) return delivery_error(rc);
    return (NativeStatus){COD_NATIVE_OK, 0};
}
