/* Private x86-64 Linux boundary. Clang passes each of the three
   aggregates in two registers. Only pack the operands and widen the
   Boolean return according to the caller's emitted declaration. */
#include <errno.h>
#include <unistd.h>
#include <llvm-c/BitWriter.h>
#include "compiler/core/LLVM.c"

static bool adapt_entry(NativeModule *m, LLVMValueRef entry) {
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->bit ||
        LLVMCountParams(entry) != 3 ||
        LLVMTypeOf(LLVMGetParam(entry, 0)) != m->bytes ||
        LLVMTypeOf(LLVMGetParam(entry, 1)) != m->span ||
        LLVMTypeOf(LLVMGetParam(entry, 2)) != m->bytes) return false;

    LLVMTypeRef parts[] = {m->pointer, m->word, m->word, m->word, m->pointer, m->word};
    LLVMTypeRef type = LLVMFunctionType(m->bit, parts, 6, false);
    LLVMValueRef adapter = LLVMAddFunction(m->module, "word", type);
    unsigned zeroext = LLVMGetEnumAttributeKindForName("zeroext", 7);
    LLVMAddAttributeAtIndex(adapter, LLVMAttributeReturnIndex,
                            LLVMCreateEnumAttribute(m->context, zeroext, 0));
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, adapter, ""));
    LLVMValueRef args[3];
    for (unsigned i = 0; i < 3; ++i) {
        LLVMValueRef pair = LLVMGetUndef(LLVMTypeOf(LLVMGetParam(entry, i)));
        pair = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(adapter, i * 2), 0, "");
        args[i] = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(adapter, i * 2 + 1), 1, "");
    }
    LLVMValueRef result = LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, args, 3, "");
    LLVMBuildRet(m->builder, result);
    return true;
}

NativeStatus cod_native_ir_publish(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMValueRef entry = at(&m->methods, id);
    if (!entry || m->argument_count || m->input_count || !adapt_entry(m, entry)) return invalid;
    if (!verified(m)) return invalid;
    LLVMMemoryBufferRef buffer = LLVMWriteBitcodeToMemoryBuffer(m->module);
    size_t size = LLVMGetBufferSize(buffer);
    ssize_t sent = write(STDOUT_FILENO, LLVMGetBufferStart(buffer), size);
    int cause = sent < 0 ? errno : EIO;
    LLVMDisposeMemoryBuffer(buffer);
    if (sent < 0 || (size_t)sent != size) return (NativeStatus){COD_NATIVE_IO, cause};
    return ok;
}
