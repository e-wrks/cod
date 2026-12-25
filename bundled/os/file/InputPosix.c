/* Compile with the generated C interface and POSIX.1-2008. */
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <sys/stat.h>
#include <unistd.h>

typedef struct {
    int fd;
    uint64_t size;
} InputFile;

static NativeStatus io_failure(int error) {
    return (NativeStatus){COD_NATIVE_IO, error};
}

NativeStatus cod_new_InputFile(void **out) {
    InputFile *file = malloc(sizeof *file);
    if (!file) return (NativeStatus){COD_NATIVE_FAILED, 0};
    *file = (InputFile){.fd = -1};
    *out = file;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

void cod_dispose_InputFile(void *payload) {
    InputFile *file = payload;
    if (file->fd >= 0) close(file->fd);
    free(file);
}

NativeStatus cod_native_input_open(void *payload, NativeInput path, uint8_t *present) {
    InputFile *file = payload;
    if (!path.size || path.size >= SIZE_MAX || memchr(input_bytes(path), 0, path.size))
        return io_failure(EINVAL);
    char *name = malloc(path.size + 1);
    if (!name) return (NativeStatus){COD_NATIVE_FAILED, 0};
    memcpy(name, input_bytes(path), path.size);
    name[path.size] = 0;
    /* Opening a non-regular input must not wait for a writer. */
    int fd;
    do {
        fd = open(name, O_RDONLY | O_NONBLOCK);
    } while (fd < 0 && errno == EINTR);
    int error = fd < 0 ? errno : 0;
    if (error == ENOENT) {
        struct stat entry;
        /* A dangling final link still occupies this candidate. */
        if (lstat(name, &entry) < 0 && errno == ENOENT) {
            free(name);
            *present = 0;
            return (NativeStatus){COD_NATIVE_OK, 0};
        }
    }
    free(name);
    if (error) return io_failure(error);
    file->fd = fd;
    *present = 1;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

NativeStatus cod_native_input_size(void *payload, uint64_t *size) {
    InputFile *file = payload;
    struct stat info;
    if (fstat(file->fd, &info) < 0) return io_failure(errno);
    if (S_ISDIR(info.st_mode)) return io_failure(EISDIR);
    if (!S_ISREG(info.st_mode) || info.st_size < 0) return io_failure(EINVAL);
    file->size = (uint64_t)info.st_size;
    *size = file->size;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

NativeStatus cod_native_input_read_exact(void *payload, NativeOutput bytes) {
    InputFile *file = payload;
    if (bytes.size != file->size) return io_failure(EINVAL);
    uint64_t done = 0;
    while (done < bytes.size) {
        uint64_t count = bytes.size - done;
        if (count > SSIZE_MAX) count = SSIZE_MAX;
        ssize_t n = read(file->fd, output_bytes(bytes) + done, count);
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) return io_failure(errno);
        if (!n) return io_failure(EIO);
        done += (uint64_t)n;
    }
    unsigned char extra;
    ssize_t n;
    do {
        n = read(file->fd, &extra, 1);
    } while (n < 0 && errno == EINTR);
    if (n < 0) return io_failure(errno);
    if (n) return io_failure(EIO);
    return (NativeStatus){COD_NATIVE_OK, 0};
}

NativeStatus cod_native_input_finish(void *payload) {
    InputFile *file = payload;
    struct stat info;
    if (fstat(file->fd, &info) < 0) return io_failure(errno);
    if (info.st_size < 0 || (uint64_t)info.st_size != file->size) return io_failure(EIO);
    int fd = file->fd;
    file->fd = -1;
    if (close(fd) < 0) return io_failure(errno);
    return (NativeStatus){COD_NATIVE_OK, 0};
}
