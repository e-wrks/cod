/* Pack the live builder owner and offset. The caller owns the readonly point. */
#include "PublishIR.h"

static bool expose(NativeModule *m, LLVMValueRef entry) {
    LLVMTypeRef unit = LLVMVoidTypeInContext(m->context);
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != unit ||
        LLVMCountParams(entry) != 2 || LLVMTypeOf(LLVMGetParam(entry, 0)) != m->bytes ||
        LLVMTypeOf(LLVMGetParam(entry, 1)) != m->pointer) return false;
    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(unit, parts, 3, false);
    LLVMValueRef outer = LLVMAddFunction(m->module, "render", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, outer, ""));
    LLVMValueRef loan = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->bytes), LLVMGetParam(outer, 0), 0, "");
    loan = LLVMBuildInsertValue(m->builder, loan, LLVMGetParam(outer, 1), 1, "");
    LLVMValueRef args[] = {loan, LLVMGetParam(outer, 2)};
    LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, args, 2, "");
    LLVMBuildRetVoid(m->builder);
    return true;
}
