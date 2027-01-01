/* Private POSIX.1-2008 provider for a coordinated stderr descriptor.
   The host keeps it open and stable. No pending stdio output, competing
   writer or independent SIGPIPE delivery during this synchronous use. */
#include "StandardWrite.h"

NativeStatus cod_new_StandardError(void **out) {
    return borrow_descriptor(STDERR_FILENO, out);
}

void cod_dispose_StandardError(void *payload) {
    free(payload);
}

NativeStatus cod_native_error_write(void *payload, NativeInput bytes) {
    return write_buffer(payload, bytes);
}

NativeStatus cod_native_error_flush(void *payload) {
    /* This provider queues nothing. It does not flush host stdio. */
    (void)payload;
    return (NativeStatus){COD_NATIVE_OK, 0};
}
