/* Private x86-64 Linux adapter. One immutable revision supplies all four
   views. The call and its result use scalar buffers only at this boundary. */
#include "compiler/core/LLVM.c"
#include "bundled/os/file/InputPosix.c"
#include "workloads/booter/Sink.c"
#include <llvm-c/ExecutionEngine.h>
#include <llvm-c/Target.h>

#if !defined(__x86_64__) || !defined(__linux__) || defined(__ILP32__)
#error "the pilot uses the x86-64 Linux LP64 target"
#endif

typedef void (*Assign)(uint64_t *, const uint8_t *, uint64_t, const uint8_t *, uint64_t,
                       const uint8_t *, uint64_t, const uint8_t *, uint64_t,
                       uint64_t, const uint64_t *);
typedef struct {
    uint8_t *data;
    uint64_t size;
} View;
typedef struct {
    LLVMExecutionEngineRef engine;
    Assign assign;
    uint64_t actuals[12], plan[4];
    unsigned items;
    bool executed;
    View source, names[3];
    unsigned count;
} Session;

static void release(void *payload) {
    Session *s = payload;
    if (s->engine) LLVMDisposeExecutionEngine(s->engine);
    free(s->source.data);
    free(s);
}

static LLVMValueRef address(NativeModule *m, LLVMValueRef words, unsigned i) {
    LLVMValueRef index = LLVMConstInt(m->word, i, false);
    return LLVMBuildGEP2(m->builder, m->word, words, &index, 1, "");
}

static bool adapter(NativeModule *m, LLVMValueRef entry) {
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->product ||
        LLVMCountParams(entry) != 14) return false;
    LLVMTypeRef parts[] = {m->pointer, m->pointer, m->word, m->pointer, m->word,
                           m->pointer, m->word, m->pointer, m->word, m->word, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(LLVMVoidTypeInContext(m->context), parts, 11, false);
    LLVMValueRef shim = LLVMAddFunction(m->module, "assign", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, shim, ""));
    LLVMValueRef args[14];
    for (unsigned i = 0; i < 4; ++i) {
        LLVMValueRef pair = LLVMGetUndef(m->bytes);
        pair = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(shim, 1 + 2 * i), 0, "");
        args[i] = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(shim, 2 + 2 * i), 1, "");
    }
    args[4] = LLVMGetParam(shim, 9);
    LLVMValueRef actuals = LLVMGetParam(shim, 10);
    for (unsigned i = 0; i < 3; ++i) {
        LLVMValueRef item[4];
        for (unsigned j = 0; j < 4; ++j)
            item[j] = LLVMBuildLoad2(m->builder, m->word, address(m, actuals, 4 * i + j), "");
        args[5 + 3 * i] = LLVMBuildTrunc(m->builder, item[0], m->bit, "");
        args[6 + 3 * i] = LLVMBuildTrunc(m->builder, item[1], m->bit, "");
        LLVMValueRef pair = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->span), item[2], 0, "");
        args[7 + 3 * i] = LLVMBuildInsertValue(m->builder, pair, item[3], 1, "");
    }
    for (unsigned i = 0; i < 14; ++i)
        if (LLVMTypeOf(LLVMGetParam(entry, i)) != LLVMTypeOf(args[i])) return false;
    LLVMValueRef result = LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry),
                                         entry, args, 14, "");
    for (unsigned i = 0; i < 4; ++i) {
        LLVMValueRef part = LLVMBuildExtractValue(m->builder, result, i, "");
        if (!i) part = LLVMBuildZExt(m->builder, part, m->word, "");
        LLVMBuildStore(m->builder, part, address(m, LLVMGetParam(shim, 0), i));
    }
    LLVMBuildRetVoid(m->builder);
    return true;
}

NativeStatus cod_native_ir_compile(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMValueRef entry = at(&m->methods, id);
    if (!m->module || !entry || m->argument_count || m->input_count ||
        !adapter(m, entry) || !verified(m)) return invalid;
    LLVMLinkInMCJIT();
    if (LLVMInitializeNativeTarget() || LLVMInitializeNativeAsmPrinter()) return failed;
    Session *s = calloc(1, sizeof *s);
    if (!s) return failed;
    m->session = s;
    m->release = release;
    LLVMDisposeBuilder(m->builder);
    m->builder = NULL;
    /* LLVM 23.1.7 EngineBuilder takes ownership even if create() fails. */
    LLVMModuleRef module = m->module;
    m->module = NULL;
    char *message = NULL;
    if (LLVMCreateJITCompilerForModule(&s->engine, module, 1, &message)) {
        finish_message(message, true);
        return failed;
    }
    uint64_t address = LLVMGetFunctionAddress(s->engine, "assign");
    if (LLVMExecutionEngineGetErrMsg(s->engine, &message)) {
        finish_message(message, true);
        return failed;
    }
    if (!address) return failed;
    s->assign = (Assign)(uintptr_t)address;
    return ok;
}

NativeStatus cod_native_ir_copy(void *handle, NativeInput bytes) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || !s->assign || s->source.data) return invalid;
    uint8_t *data = malloc(bytes.size ? bytes.size : 1);
    if (!data) return failed;
    if (bytes.size) memcpy(data, input_bytes(bytes), bytes.size);
    s->source = (View){data, bytes.size};
    return ok;
}

NativeStatus cod_native_ir_view(void *handle, uint64_t first, uint64_t past) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || !s->source.data || s->count == 3 || first > past || past > s->source.size)
        return invalid;
    s->names[s->count++] = (View){s->source.data + first, past - first};
    return ok;
}

NativeStatus cod_native_ir_actual(void *handle, uint64_t present, uint64_t labelled,
                                  uint64_t first, uint64_t past) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || !s->source.data || s->items == 3 || present > 1 || labelled > 1 ||
        first > past || past > s->source.size) return invalid;
    uint64_t *item = &s->actuals[4 * s->items++];
    item[0] = present;
    item[1] = labelled;
    item[2] = first;
    item[3] = past;
    return ok;
}

NativeStatus cod_native_ir_bind(void *handle, uint64_t arity, uint64_t *out) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || s->count != 3 || s->items != 3 || s->executed) return invalid;
    s->assign(s->plan, s->source.data, s->source.size,
              s->names[0].data, s->names[0].size, s->names[1].data, s->names[1].size,
              s->names[2].data, s->names[2].size, arity, s->actuals);
    s->executed = true;
    *out = s->plan[0];
    return ok;
}

NativeStatus cod_native_ir_result(void *handle, uint64_t index, uint64_t *out) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || !s->executed || !s->plan[0] || index >= 3) return invalid;
    *out = s->plan[1 + index];
    return ok;
}

#include "../Bitcode.h"

/* Clang splits each counted input. Pass the remaining arguments through
   unchanged, including two possibly identical destination pointers. */
NativeStatus cod_native_ir_publish(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMValueRef entry = at(&m->methods, id);
    LLVMTypeRef unit = LLVMVoidTypeInContext(m->context);
    if (!m->module || !entry || m->argument_count || m->input_count ||
        LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != unit ||
        LLVMCountParams(entry) != 5) return invalid;
    LLVMTypeRef parts[] = {m->pointer, m->word, m->pointer, m->word,
                           m->word, m->word, m->pointer, m->pointer};
    LLVMTypeRef type = LLVMFunctionType(unit, parts, 8, false);
    LLVMValueRef boundary = LLVMAddFunction(m->module, "locate", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, boundary, ""));
    LLVMValueRef inputs[5], views = LLVMGetUndef(m->views);
    for (unsigned i = 0; i < 2; ++i) {
        LLVMValueRef view = LLVMGetUndef(m->bytes);
        view = LLVMBuildInsertValue(m->builder, view, LLVMGetParam(boundary, 2*i), 0, "");
        view = LLVMBuildInsertValue(m->builder, view, LLVMGetParam(boundary, 2*i+1), 1, "");
        views = LLVMBuildInsertValue(m->builder, views, view, i, "");
    }
    inputs[0] = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->nested), views, 0, "");
    for (unsigned i = 1; i < 5; ++i) inputs[i] = LLVMGetParam(boundary, i + 3);
    for (unsigned i = 0; i < 5; ++i)
        if (LLVMTypeOf(LLVMGetParam(entry, i)) != LLVMTypeOf(inputs[i])) return invalid;
    LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry), entry, inputs, 5, "");
    LLVMBuildRetVoid(m->builder);
    return publish_bitcode(m);
}
