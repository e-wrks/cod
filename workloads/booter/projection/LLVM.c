/* Private projection workload. The generated CoD unit supplies NativeStatus.
   This entry exports i64 project(i64, i64) for a matching native caller. */
#include <errno.h>
#include <limits.h>
#include <unistd.h>
#include <llvm-c/Analysis.h>
#include <llvm-c/BitWriter.h>
#include <llvm-c/Core.h>
#include <llvm-c/TargetMachine.h>

typedef struct {
    LLVMContextRef context;
    LLVMModuleRef module;
    LLVMBuilderRef builder;
    LLVMValueRef function;
    LLVMTypeRef word;
    LLVMValueRef *values;
    size_t count, capacity;
} Session;

static const NativeStatus ok = {COD_NATIVE_OK, 0};
static const NativeStatus invalid = {COD_NATIVE_BOUNDARY_ERROR, 0};
static const NativeStatus failed = {COD_NATIVE_FAILED, 0};

void cod_dispose_LLVMSession(void *handle) {
    Session *s = handle;
    free(s->values);
    if (s->builder) LLVMDisposeBuilder(s->builder);
    if (s->module) LLVMDisposeModule(s->module);
    if (s->context) LLVMContextDispose(s->context);
    free(s);
}

NativeStatus cod_new_LLVMSession(void **out) {
    Session *s = calloc(1, sizeof *s);
    if (!s) return failed;
    s->context = LLVMContextCreate();
    if (!s->context) goto rollback;
    s->module = LLVMModuleCreateWithNameInContext("pair", s->context);
    s->builder = LLVMCreateBuilderInContext(s->context);
    if (!s->module || !s->builder) goto rollback;
    s->word = LLVMInt64TypeInContext(s->context);
    *out = s;
    return ok;

rollback:
    cod_dispose_LLVMSession(s);
    return failed;
}

NativeStatus cod_native_llvm_open_pair(void *handle) {
    Session *s = handle;
    if (s->function) return invalid;
    char *triple = LLVMGetDefaultTargetTriple();
    LLVMSetTarget(s->module, triple);
    LLVMDisposeMessage(triple);
    LLVMTypeRef args[] = {s->word, s->word};
    LLVMTypeRef signature = LLVMFunctionType(s->word, args, 2, false);
    s->function = LLVMAddFunction(s->module, "project", signature);
    LLVMBasicBlockRef entry = LLVMAppendBasicBlockInContext(s->context, s->function, "entry");
    LLVMPositionBuilderAtEnd(s->builder, entry);
    return ok;
}

static bool open_block(const Session *s) {
    return s->function && !LLVMGetBasicBlockTerminator(LLVMGetInsertBlock(s->builder));
}

/* A position becomes readable only when its value has been built. */
static NativeStatus reserve_output(Session *s, uint64_t output) {
    if (!open_block(s) || output != s->count) return invalid;
    if (s->count == s->capacity) {
        if (s->capacity > SIZE_MAX / 2 / sizeof *s->values) return failed;
        size_t size = s->capacity ? 2 * s->capacity : 4;
        LLVMValueRef *grown = realloc(s->values, size * sizeof *grown);
        if (!grown) return failed;
        s->values = grown;
        s->capacity = size;
    }
    return ok;
}

NativeStatus cod_native_llvm_parameter(void *handle, uint64_t output, uint64_t position) {
    Session *s = handle;
    if (!s->function || position >= LLVMCountParams(s->function)) return invalid;
    NativeStatus status = reserve_output(s, output);
    if (status.code != COD_NATIVE_OK) return status;
    s->values[s->count++] = LLVMGetParam(s->function, (unsigned)position);
    return ok;
}

NativeStatus cod_native_llvm_zero_pair(void *handle, uint64_t output) {
    Session *s = handle;
    NativeStatus status = reserve_output(s, output);
    if (status.code != COD_NATIVE_OK) return status;
    LLVMTypeRef fields[] = {s->word, s->word};
    LLVMTypeRef pair = LLVMStructTypeInContext(s->context, fields, 2, false);
    s->values[s->count++] = LLVMConstNull(pair);
    return ok;
}

static bool word_field(const Session *s, uint64_t aggregate, uint64_t field) {
    if (aggregate >= s->count) return false;
    LLVMTypeRef type = LLVMTypeOf(s->values[aggregate]);
    /* Check the full UInt64 against the unsigned count before narrowing. */
    return LLVMGetTypeKind(type) == LLVMStructTypeKind &&
           field < LLVMCountStructElementTypes(type) &&
           LLVMStructGetTypeAtIndex(type, (unsigned)field) == s->word;
}

NativeStatus cod_native_llvm_insert(void *handle, uint64_t output, uint64_t aggregate,
                                    uint64_t value, uint64_t field) {
    Session *s = handle;
    if (!word_field(s, aggregate, field) || value >= s->count ||
        LLVMTypeOf(s->values[value]) != s->word) return invalid;
    NativeStatus status = reserve_output(s, output);
    if (status.code != COD_NATIVE_OK) return status;
    s->values[s->count++] = LLVMBuildInsertValue(s->builder, s->values[aggregate],
                                                s->values[value], (unsigned)field, "");
    return ok;
}

NativeStatus cod_native_llvm_extract(void *handle, uint64_t output,
                                     uint64_t aggregate, uint64_t field) {
    Session *s = handle;
    if (!word_field(s, aggregate, field)) return invalid;
    NativeStatus status = reserve_output(s, output);
    if (status.code != COD_NATIVE_OK) return status;
    s->values[s->count++] = LLVMBuildExtractValue(s->builder, s->values[aggregate],
                                                 (unsigned)field, "");
    return ok;
}

NativeStatus cod_native_llvm_return(void *handle, uint64_t result) {
    Session *s = handle;
    if (!open_block(s) || result >= s->count || LLVMTypeOf(s->values[result]) != s->word)
        return invalid;
    LLVMBuildRet(s->builder, s->values[result]);
    return ok;
}

NativeStatus cod_native_llvm_publish(void *handle) {
    Session *s = handle;
    if (!s->function) return invalid;
    char *message = NULL;
    LLVMBool error = LLVMVerifyModule(s->module, LLVMReturnStatusAction, &message);
    LLVMDisposeMessage(message);
    if (error) return invalid;

    /* The driver supplies a private regular file and only uses a complete unit. */
    LLVMMemoryBufferRef buffer = LLVMWriteBitcodeToMemoryBuffer(s->module);
    size_t size = LLVMGetBufferSize(buffer);
    ssize_t sent = write(STDOUT_FILENO, LLVMGetBufferStart(buffer), size);
    int cause = sent < 0 ? errno : EIO;
    LLVMDisposeMemoryBuffer(buffer);
    if (sent < 0 || (size_t)sent != size) return (NativeStatus){COD_NATIVE_IO, cause};
    return ok;
}
