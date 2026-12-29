/* Verify after packing the private adapter, then publish once. */
#include <errno.h>
#include <unistd.h>
#include <llvm-c/BitWriter.h>

static NativeStatus publish_bitcode(NativeModule *m) {
    if (!verified(m)) return invalid;
    LLVMMemoryBufferRef buffer = LLVMWriteBitcodeToMemoryBuffer(m->module);
    if (!buffer) return failed;
    size_t size = LLVMGetBufferSize(buffer);
    ssize_t sent = write(STDOUT_FILENO, LLVMGetBufferStart(buffer), size);
    int cause = sent < 0 ? errno : EIO;
    LLVMDisposeMemoryBuffer(buffer);
    if (sent < 0 || (size_t)sent != size) return (NativeStatus){COD_NATIVE_IO, cause};
    return ok;
}
