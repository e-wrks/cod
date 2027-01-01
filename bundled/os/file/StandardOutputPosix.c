/* Private POSIX.1-2008 provider for a coordinated stdout descriptor.
   The host keeps it open and stable. No pending stdio output, competing
   writer or independent SIGPIPE delivery during this synchronous use. */
#include "StandardWrite.h"

NativeStatus cod_new_StandardOutput(void **out) {
    return borrow_descriptor(STDOUT_FILENO, out);
}

void cod_dispose_StandardOutput(void *payload) {
    free(payload);
}

NativeStatus cod_native_output_write(void *payload, NativeInput bytes) {
    return write_buffer(payload, bytes);
}
