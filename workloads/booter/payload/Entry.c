/* Private x86-64 Linux boundary. The input is stable in P. The
   result carries N and the offset of the allocated byte array. */
#include "PublishIR.h"

static bool expose(NativeModule *m, LLVMValueRef entry) {
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->bytes ||
        LLVMCountParams(entry) != 2 ||
        LLVMTypeOf(LLVMGetParam(entry, 0)) != m->bytes ||
        LLVMTypeOf(LLVMGetParam(entry, 1)) != m->pointer) return false;

    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(m->bytes, parts, 3, false);
    LLVMValueRef outer = LLVMAddFunction(m->module, "copy_payload", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, outer, ""));
    LLVMValueRef view = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->bytes), LLVMGetParam(outer, 0), 0, "");
    LLVMValueRef args[] = {
        LLVMBuildInsertValue(m->builder, view, LLVMGetParam(outer, 1), 1, ""),
        LLVMGetParam(outer, 2)
    };
    LLVMBuildRet(m->builder, LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, args, 2, ""));
    return true;
}
