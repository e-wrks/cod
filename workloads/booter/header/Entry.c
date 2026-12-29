/* Pack the caller's builder, projected issue and both counted inputs.
   The body still decides whether the excerpt can be entered. */
#include "PublishIR.h"

/* Expand the two supplied loans to four C arguments at the link only.
   There is no implementation of the excerpt renderer in this probe. */
static bool expose_observer(NativeModule *m) {
    LLVMValueRef boundary = m->external;
    LLVMTypeRef unit = LLVMVoidTypeInContext(m->context);
    LLVMTypeRef loans[] = {m->bytes, m->bytes, m->word, m->word};
    if (!boundary || !LLVMIsDeclaration(boundary) ||
        LLVMGlobalGetValueType(boundary) != LLVMFunctionType(unit, loans, 4, false)) return false;
    LLVMSetLinkage(boundary, LLVMInternalLinkage);
    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer, m->word, m->word, m->word};
    LLVMTypeRef type = LLVMFunctionType(unit, parts, 6, false);
    LLVMValueRef sink = LLVMAddFunction(m->module, "excerpt", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, boundary, ""));
    LLVMValueRef args[6];
    for (unsigned i = 0; i < 2; ++i) {
        LLVMValueRef loan = LLVMGetParam(boundary, i);
        args[2*i] = LLVMBuildExtractValue(m->builder, loan, 0, "");
        args[2*i+1] = LLVMBuildExtractValue(m->builder, loan, 1, "");
    }
    args[4] = LLVMGetParam(boundary, 2);
    args[5] = LLVMGetParam(boundary, 3);
    LLVMBuildCall2(m->builder, type, sink, args, 6, "");
    LLVMBuildUnreachable(m->builder);
    return true;
}

static bool expose(NativeModule *m, LLVMValueRef entry) {
    if (!expose_observer(m)) return false;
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
