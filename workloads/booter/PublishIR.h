#include "compiler/core/LLVM.c"
#include <errno.h>
#include <unistd.h>

static bool expose(NativeModule *m, LLVMValueRef entry);

NativeStatus cod_native_ir_publish(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMValueRef entry = at(&m->methods, id);
    if (!entry || m->argument_count || m->input_count || !expose(m, entry) || !verified(m)) return invalid;
    char *ir = LLVMPrintModuleToString(m->module);
    if (!ir) return failed;
    size_t size = strlen(ir);
    ssize_t sent = write(STDOUT_FILENO, ir, size);
    int cause = sent < 0 ? errno : EIO;
    LLVMDisposeMessage(ir);
    if (sent < 0 || (size_t)sent != size) return (NativeStatus){COD_NATIVE_IO, cause};
    return ok;
}
