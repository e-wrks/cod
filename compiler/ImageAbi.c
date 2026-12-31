/* Private ABI for the generated image. Compile both bundled providers
   in this unit so the compiler can carry one complete target object. */
#include "../bundled/os/file/StandardErrorPosix.c"
#include "../bundled/os/file/InputPosix.c"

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

/* The image keeps the controller stable. A reserve may replace its base
   before a loan starts. Only the synchronous provider uses this pointer. */
typedef struct {
    unsigned char *base;
    uint64_t extent;
} ImageStorage;

unsigned char *output_bytes(NativeOutput output) {
    ImageStorage *owner = output.owner;
    if (!owner || !owner->base || output.offset > owner->extent ||
        output.size > owner->extent - output.offset) abort();
    return owner->base + output.offset;
}

int32_t cod_input_acquire(void **out) {
    void *result = NULL;
    int32_t code = classify(cod_new_InputFile(&result));
    if (code == COD_NATIVE_IO) return COD_NATIVE_BOUNDARY_ERROR;
    if (code != COD_NATIVE_OK) return code;
    if (!result) return COD_NATIVE_BOUNDARY_ERROR;
    *out = result;
    return COD_NATIVE_OK;
}

int32_t cod_input_open(void *handle, const unsigned char *base, uint64_t extent,
                       uint64_t offset, uint64_t size, uint8_t *out) {
    const ImageBytes owner = {base, extent};
    uint8_t present = 2;
    int32_t code = classify(cod_native_input_open(handle, (NativeInput){&owner, offset, size}, &present));
    if (code != COD_NATIVE_OK) return code;
    if (present > 1) return COD_NATIVE_BOUNDARY_ERROR;
    *out = present;
    return COD_NATIVE_OK;
}

int32_t cod_input_size(void *handle, uint64_t *out) {
    uint64_t size = 0;
    int32_t code = classify(cod_native_input_size(handle, &size));
    if (code == COD_NATIVE_OK) *out = size;
    return code;
}

int32_t cod_input_read(void *handle, ImageStorage *owner, uint64_t offset, uint64_t size) {
    return classify(cod_native_input_read_exact(handle, (NativeOutput){owner, offset, size}));
}

int32_t cod_input_finish(void *handle) {
    return classify(cod_native_input_finish(handle));
}
