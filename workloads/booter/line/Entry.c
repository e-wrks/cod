/* Private x86-64 Linux observer boundary. No source inputs at construction.
   Pack the two counted loans and pass both destinations through unchanged. */
#include "PublishIR.h"

static bool expose(NativeModule *m, LLVMValueRef entry) {
    LLVMTypeRef expected[] = {m->bytes, m->bytes, m->word, m->pointer, m->pointer};
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->bit ||
        LLVMCountParams(entry) != 5) return false;
    for (unsigned i = 0; i < 5; ++i)
        if (LLVMTypeOf(LLVMGetParam(entry, i)) != expected[i]) return false;

    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer, m->word, m->word, m->pointer, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(m->bit, parts, 7, false);
    LLVMValueRef outer = LLVMAddFunction(m->module, "try_line", type);
    unsigned zeroext = LLVMGetEnumAttributeKindForName("zeroext", 7);
    LLVMAddAttributeAtIndex(outer, LLVMAttributeReturnIndex,
                            LLVMCreateEnumAttribute(m->context, zeroext, 0));
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, outer, ""));
    LLVMValueRef args[5];
    for (unsigned i = 0; i < 2; ++i) {
        LLVMValueRef view = LLVMGetUndef(m->bytes);
        view = LLVMBuildInsertValue(m->builder, view, LLVMGetParam(outer, 2 * i), 0, "");
        args[i] = LLVMBuildInsertValue(m->builder, view, LLVMGetParam(outer, 2 * i + 1), 1, "");
    }
    for (unsigned i = 2; i < 5; ++i) args[i] = LLVMGetParam(outer, i + 2);
    LLVMValueRef result = LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, args, 5, "");
    LLVMBuildRet(m->builder, result);
    return true;
}
