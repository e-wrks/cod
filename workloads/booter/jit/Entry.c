/* Private x86-64 Linux adapter. One immutable revision supplies all four
   views. The five aggregates stay intact inside the emitted program. */
#include "compiler/core/LLVM.c"
#include "bundled/os/file/InputPosix.c"
#include <llvm-c/ExecutionEngine.h>
#include <llvm-c/Target.h>

#if !defined(__x86_64__) || !defined(__linux__) || defined(__ILP32__)
#error "the pilot uses the x86-64 Linux LP64 target"
#endif

typedef uint64_t (*Choose)(const uint8_t *, uint64_t, uint64_t, uint64_t,
                           const uint8_t *, uint64_t, const uint8_t *, uint64_t,
                           const uint8_t *, uint64_t);
typedef struct {
    uint8_t *data;
    uint64_t size;
} View;
typedef struct {
    LLVMExecutionEngineRef engine;
    Choose choose;
    View source, names[3];
    unsigned count;
} Session;

static void release(void *payload) {
    Session *s = payload;
    if (s->engine) LLVMDisposeExecutionEngine(s->engine);
    free(s->source.data);
    free(s);
}

static bool adapter(NativeModule *m, LLVMValueRef entry) {
    if (LLVMGetReturnType(LLVMGlobalGetValueType(entry)) != m->word ||
        LLVMCountParams(entry) != 5) return false;
    LLVMTypeRef parts[10];
    for (unsigned i = 0; i < 5; ++i) {
        if (LLVMTypeOf(LLVMGetParam(entry, i)) != (i == 1 ? m->span : m->bytes))
            return false;
        parts[2 * i] = i == 1 ? m->word : m->pointer;
        parts[2 * i + 1] = m->word;
    }
    LLVMTypeRef type = LLVMFunctionType(m->word, parts, 10, false);
    LLVMValueRef shim = LLVMAddFunction(m->module, "choose", type);
    LLVMPositionBuilderAtEnd(m->builder, LLVMAppendBasicBlockInContext(m->context, shim, ""));
    LLVMValueRef args[5];
    for (unsigned i = 0; i < 5; ++i) {
        LLVMValueRef pair = LLVMGetUndef(LLVMTypeOf(LLVMGetParam(entry, i)));
        pair = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(shim, 2 * i), 0, "");
        args[i] = LLVMBuildInsertValue(m->builder, pair, LLVMGetParam(shim, 2 * i + 1), 1, "");
    }
    LLVMBuildRet(m->builder, LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(entry),
                                            entry, args, 5, ""));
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
    /* LLVM 19.1.7 EngineBuilder takes ownership even if create() fails. */
    LLVMModuleRef module = m->module;
    m->module = NULL;
    char *message = NULL;
    if (LLVMCreateJITCompilerForModule(&s->engine, module, 1, &message)) {
        if (message) {
            fputs(message, stderr);
            LLVMDisposeMessage(message);
        }
        return failed;
    }
    uint64_t address = LLVMGetFunctionAddress(s->engine, "choose");
    if (LLVMExecutionEngineGetErrMsg(s->engine, &message)) {
        fputs(message, stderr);
        LLVMDisposeMessage(message);
        return failed;
    }
    if (!address) return failed;
    s->choose = (Choose)(uintptr_t)address;
    return ok;
}

NativeStatus cod_native_ir_copy(void *handle, NativeInput bytes) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || !s->choose || s->source.data) return invalid;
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

NativeStatus cod_native_ir_apply(void *handle, uint64_t first, uint64_t past, uint64_t *out) {
    Session *s = ((NativeModule *)handle)->session;
    if (!s || s->count != 3 || first > past || past > s->source.size) return invalid;
    *out = s->choose(s->source.data, s->source.size, first, past,
                     s->names[0].data, s->names[0].size, s->names[1].data, s->names[1].size,
                     s->names[2].data, s->names[2].size);
    return ok;
}
