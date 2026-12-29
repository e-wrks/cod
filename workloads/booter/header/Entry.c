/* Pack the supplied loans and observe the arguments at the expected
   entry. The emitted call and its formals determine what arrives. */
#include "PublishIR.h"

static bool observe(NativeModule *m) {
    LLVMValueRef marker = LLVMGetNamedFunction(m->module, "stop_at_cut");
    if (!marker) return false;
    LLVMTypeRef unit = LLVMVoidTypeInContext(m->context);
    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(unit, parts, 3, false);
    LLVMValueRef sink = LLVMAddFunction(m->module, "observe_entry", type);
    LLVMUseRef use;
    unsigned entries = 0;
    while ((use = LLVMGetFirstUse(marker))) {
        LLVMValueRef call = LLVMGetUser(use);
        if (!LLVMIsACallInst(call) || LLVMGetCalledValue(call) != marker) return false;
        LLVMBasicBlockRef block = LLVMGetInstructionParent(call);
        LLVMValueRef fn = LLVMGetBasicBlockParent(block);
        if (block != LLVMGetEntryBasicBlock(fn) || LLVMGetFirstInstruction(block) != call ||
            LLVMCountParams(fn) != 2 || LLVMTypeOf(LLVMGetParam(fn, 0)) != m->bytes ||
            LLVMTypeOf(LLVMGetParam(fn, 1)) != m->pointer) return false;
        LLVMPositionBuilderBefore(m->builder, call);
        LLVMValueRef out = LLVMGetParam(fn, 0);
        LLVMValueRef args[] = {LLVMBuildExtractValue(m->builder, out, 0, ""),
                               LLVMBuildExtractValue(m->builder, out, 1, ""), LLVMGetParam(fn, 1)};
        LLVMBuildCall2(m->builder, type, sink, args, 3, "");
        LLVMInstructionEraseFromParent(call);
        ++entries;
    }
    LLVMDeleteFunction(marker);
    return entries == 1;
}

static bool expose(NativeModule *m, LLVMValueRef entry) {
    LLVMTypeRef fields[] = {m->word, m->byte, m->word, m->pointer, m->pointer};
    LLVMTypeRef node[] = {m->bytes, m->pointer};
    if (m->records[0] != LLVMStructTypeInContext(m->context, fields, 5, false) ||
        m->records[1] != LLVMStructTypeInContext(m->context, node, 2, false) || !observe(m)) return false;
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
