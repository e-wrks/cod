/* Private ABI for the generated image. Compile the bundled implementation
   in this unit so the compiler can carry one complete target object. */
#include "../bundled/os/file/StandardErrorPosix.c"

typedef struct {
    const unsigned char *base;
    uint64_t extent;
} ImageBytes;

const unsigned char *input_bytes(NativeInput input) {
    const ImageBytes *owner = input.owner;
    if (!owner || !owner->base || input.offset > owner->extent ||
        input.size > owner->extent - input.offset) abort();
    return owner->base + input.offset;
}

/* The checked handler observes only the category, never the error number. */
_Static_assert(COD_NATIVE_OK == 0 && COD_NATIVE_IO == 1 && COD_NATIVE_FAILED == 2 &&
               COD_NATIVE_BOUNDARY_ERROR == 3, "LLVM status cases");

static int32_t classify(NativeStatus s) {
    if (s.code == COD_NATIVE_OK && s.os_error == 0) return COD_NATIVE_OK;
    if (s.code == COD_NATIVE_IO && s.os_error > 0) return COD_NATIVE_IO;
    if (s.code == COD_NATIVE_FAILED && s.os_error == 0) return COD_NATIVE_FAILED;
    return COD_NATIVE_BOUNDARY_ERROR;
}

int32_t cod_stderr_acquire(void **out) {
    void *result = NULL;
    int32_t code = classify(cod_new_StandardError(&result));
    if (code != COD_NATIVE_OK) return code;
    if (!result) return COD_NATIVE_BOUNDARY_ERROR;
    *out = result;
    return COD_NATIVE_OK;
}

int32_t cod_stderr_write(void *handle, const unsigned char *base, uint64_t extent) {
    const ImageBytes owner = {base, extent};
    return classify(cod_native_error_write(handle, (NativeInput){&owner, 0, extent}));
}

int32_t cod_stderr_flush(void *handle) {
    return classify(cod_native_error_flush(handle));
}
