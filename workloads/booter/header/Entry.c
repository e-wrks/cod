/* Pack the supplied loans for the private entry. */
#include "PublishIR.h"

static bool expose(NativeModule *m, LLVMValueRef entry) {
    LLVMTypeRef fields[] = {m->word, m->byte, m->word, m->pointer, m->pointer};
    LLVMTypeRef node[] = {m->bytes, m->pointer};
    LLVMTypeRef tagged[] = {m->byte, m->bytes, m->pointer};
    if (m->records[0] != LLVMStructTypeInContext(m->context, fields, 5, false) ||
        m->records[1] != LLVMStructTypeInContext(m->context, node, 2, false) ||
        m->records[2] != LLVMStructTypeInContext(m->context, tagged, 3, false)) return false;
    LLVMTypeRef expected[] = {m->bytes, m->pointer, m->bytes, m->bytes};
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->bit || LLVMCountParams(entry) != 4)
        return false;
    for (unsigned i = 0; i < 4; ++i)
        if (LLVMTypeOf(LLVMGetParam(entry, i)) != expected[i]) return false;

    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer, m->pointer, m->word, m->pointer, m->word};
    LLVMTypeRef type = LLVMFunctionType(m->bit, parts, 7, false);
    LLVMValueRef outer = LLVMAddFunction(m->module, "report", type);
    unsigned zeroext = LLVMGetEnumAttributeKindForName("zeroext", 7);
    LLVMAddAttributeAtIndex(outer, LLVMAttributeReturnIndex,
                            LLVMCreateEnumAttribute(m->context, zeroext, 0));
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, outer, ""));
    LLVMValueRef args[4];
    unsigned part = 0;
    for (unsigned i = 0; i < 4; ++i) {
        if (expected[i] == m->pointer) {
            args[i] = LLVMGetParam(outer, part++);
        } else {
            LLVMValueRef view = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->bytes),
                                                     LLVMGetParam(outer, part++), 0, "");
            args[i] = LLVMBuildInsertValue(m->builder, view, LLVMGetParam(outer, part++), 1, "");
        }
    }
    LLVMValueRef result = LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, args, 4, "");
    LLVMBuildRet(m->builder, result);
    return true;
}
