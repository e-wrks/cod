/* Private LLVM C leaves for prepared synchronous calls.
   CoD chooses the operation, destination and operands of each instruction. */
#include <limits.h>
#include <llvm-c/Analysis.h>
#include <llvm-c/Core.h>
#include <llvm-c/TargetMachine.h>

typedef struct {
    void **items;
    size_t count, capacity;
} Table;

typedef struct {
    LLVMContextRef context;
    LLVMModuleRef module;
    LLVMBuilderRef builder;
    LLVMTypeRef byte, word, bit, pointer, bytes, span, product, views, nested, records[3];
    Table methods, blocks, values;
    LLVMTypeRef *inputs;
    LLVMValueRef *arguments;
    unsigned input_count, argument_count;
    void *session;
    void (*release)(void *);
} NativeModule;

static const NativeStatus ok = {COD_NATIVE_OK, 0};
static const NativeStatus invalid = {COD_NATIVE_BOUNDARY_ERROR, 0};
static const NativeStatus failed = {COD_NATIVE_FAILED, 0};

static NativeStatus append(Table *t, void *item) {
    if (t->count == t->capacity) {
        if (t->capacity > SIZE_MAX / 2 / sizeof *t->items) return failed;
        size_t capacity = t->capacity ? t->capacity * 2 : 8;
        void **items = realloc(t->items, capacity * sizeof *items);
        if (!items) return failed;
        t->capacity = capacity;
        t->items = items;
    }
    t->items[t->count++] = item;
    return ok;
}

static void *at(const Table *t, uint64_t id) {
    return id < t->count ? t->items[id] : NULL;
}

void cod_dispose_NativeModule(void *handle) {
    NativeModule *m = handle;
    free(m->inputs);
    free(m->arguments);
    free(m->methods.items);
    free(m->blocks.items);
    free(m->values.items);
    if (m->builder) LLVMDisposeBuilder(m->builder);
    if (m->module) LLVMDisposeModule(m->module);
    if (m->session) m->release(m->session);
    if (m->context) LLVMContextDispose(m->context);
    free(m);
}

NativeStatus cod_new_NativeModule(void **out) {
    NativeModule *m = calloc(1, sizeof *m);
    if (!m) return failed;
    m->context = LLVMContextCreate();
    if (!m->context) goto rollback;
    m->module = LLVMModuleCreateWithNameInContext("program", m->context);
    m->builder = LLVMCreateBuilderInContext(m->context);
    if (!m->module || !m->builder) goto rollback;
    char *target = LLVMGetDefaultTargetTriple();
    LLVMSetTarget(m->module, target);
    LLVMDisposeMessage(target);
    m->byte = LLVMInt8TypeInContext(m->context);
    m->word = LLVMInt64TypeInContext(m->context);
    m->bit = LLVMInt1TypeInContext(m->context);
    m->pointer = LLVMPointerTypeInContext(m->context, 0);
    LLVMTypeRef loan[] = {m->pointer, m->word};
    LLVMTypeRef span[] = {m->word, m->word};
    m->bytes = LLVMStructTypeInContext(m->context, loan, 2, false);
    LLVMTypeRef views[] = {m->bytes, m->bytes};
    m->views = LLVMStructTypeInContext(m->context, views, 2, false);
    m->nested = LLVMStructTypeInContext(m->context, &m->views, 1, false);
    m->span = LLVMStructTypeInContext(m->context, span, 2, false);
    LLVMTypeRef fields[] = {m->bit, m->word, m->word, m->word};
    m->product = LLVMStructTypeInContext(m->context, fields, 4, false);
    *out = m;
    return ok;
rollback:
    cod_dispose_NativeModule(m);
    return failed;
}

static NativeStatus input_type(NativeModule *m, LLVMTypeRef type) {
    if (m->input_count == UINT_MAX) return invalid;
    size_t size = m->input_count + 1;
    LLVMTypeRef *inputs = realloc(m->inputs, size * sizeof *inputs);
    if (!inputs) return failed;
    m->inputs = inputs;
    m->inputs[m->input_count++] = type;
    return ok;
}

NativeStatus cod_native_ir_span(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->span);
}

NativeStatus cod_native_ir_bytes(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->bytes);
}

NativeStatus cod_native_ir_word(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->word);
}

NativeStatus cod_native_ir_byte(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->byte);
}

NativeStatus cod_native_ir_flag(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->bit);
}

NativeStatus cod_native_ir_views(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->views);
}

NativeStatus cod_native_ir_nested(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->nested);
}

NativeStatus cod_native_ir_pointer(void *handle) {
    NativeModule *m = handle;
    return input_type(m, m->pointer);
}

/* Finish the selected readonly record before declaring functions. */
NativeStatus cod_native_ir_record(void *handle, uint64_t role) {
    NativeModule *m = handle;
    if (!m->input_count || role >= sizeof m->records / sizeof *m->records ||
        m->records[role] || m->methods.count) return invalid;
    m->records[role] = LLVMStructTypeInContext(m->context, m->inputs, m->input_count, false);
    m->input_count = 0;
    return ok;
}

static NativeStatus declare(NativeModule *m, uint64_t id, LLVMTypeRef result) {
    if (id != m->methods.count) return invalid;
    LLVMTypeRef type = LLVMFunctionType(result, m->inputs, m->input_count, false);
    m->input_count = 0;
    LLVMValueRef f = LLVMAddFunction(m->module, "method", type);
    LLVMSetLinkage(f, LLVMInternalLinkage);
    return append(&m->methods, f);
}

NativeStatus cod_native_ir_void_function(void *handle, uint64_t id) {
    NativeModule *m = handle;
    return declare(m, id, LLVMVoidTypeInContext(m->context));
}

NativeStatus cod_native_ir_function(void *handle, uint64_t id, uint64_t width) {
    NativeModule *m = handle;
    if (width == 8) return declare(m, id, m->byte);
    if (width != 1 && width != 64) return invalid;
    return declare(m, id, width == 1 ? m->bit : m->word);
}

NativeStatus cod_native_ir_product_function(void *handle, uint64_t id) {
    NativeModule *m = handle;
    return declare(m, id, m->product);
}

NativeStatus cod_native_ir_pair_function(void *handle, uint64_t id) {
    NativeModule *m = handle;
    return declare(m, id, m->span);
}

NativeStatus cod_native_ir_loan_function(void *handle, uint64_t id) {
    NativeModule *m = handle;
    return declare(m, id, m->bytes);
}

NativeStatus cod_native_ir_block(void *handle, uint64_t id, uint64_t fn) {
    NativeModule *m = handle;
    LLVMValueRef f = at(&m->methods, fn);
    if (!f || id != m->blocks.count) return invalid;
    return append(&m->blocks, LLVMAppendBasicBlockInContext(m->context, f, ""));
}

NativeStatus cod_native_ir_position(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMBasicBlockRef block = at(&m->blocks, id);
    if (!block || LLVMGetBasicBlockTerminator(block)) return invalid;
    LLVMPositionBuilderAtEnd(m->builder, block);
    return ok;
}

NativeStatus cod_native_ir_parameter(void *handle, uint64_t id, uint64_t fn, uint64_t input) {
    NativeModule *m = handle;
    LLVMValueRef f = at(&m->methods, fn);
    if (!f || id != m->values.count || input >= LLVMCountParams(f)) return invalid;
    return append(&m->values, LLVMGetParam(f, (unsigned)input));
}

static bool open_block(const NativeModule *m) {
    LLVMBasicBlockRef block = LLVMGetInsertBlock(m->builder);
    return block && !LLVMGetBasicBlockTerminator(block);
}

static bool output(const NativeModule *m, uint64_t id) {
    return id == m->values.count && open_block(m);
}

NativeStatus cod_native_ir_fragment(void *handle, uint64_t id) {
    NativeModule *m = handle;
    if (!open_block(m) || id != m->blocks.count) return invalid;
    LLVMValueRef fn = LLVMGetBasicBlockParent(LLVMGetInsertBlock(m->builder));
    return append(&m->blocks, LLVMAppendBasicBlockInContext(m->context, fn, ""));
}

NativeStatus cod_native_ir_extract(void *handle, uint64_t dst, uint64_t source, uint64_t field) {
    NativeModule *m = handle;
    LLVMValueRef value = at(&m->values, source);
    if (!value || !output(m, dst)) return invalid;
    LLVMTypeRef type = LLVMTypeOf(value);
    if (LLVMGetTypeKind(type) != LLVMStructTypeKind ||
        field >= LLVMCountStructElementTypes(type)) return invalid;
    return append(&m->values, LLVMBuildExtractValue(m->builder, value, (unsigned)field, ""));
}

NativeStatus cod_native_ir_argument(void *handle, uint64_t id) {
    NativeModule *m = handle;
    LLVMValueRef value = at(&m->values, id);
    if (!value || m->argument_count == UINT_MAX) return invalid;
    size_t size = m->argument_count + 1;
    LLVMValueRef *args = realloc(m->arguments, size * sizeof *args);
    if (!args) return failed;
    m->arguments = args;
    m->arguments[m->argument_count++] = value;
    return ok;
}

static NativeStatus build_call(NativeModule *m, uint64_t fn, const uint64_t *dst) {
    LLVMValueRef f = at(&m->methods, fn);
    if (!f || !open_block(m) || LLVMCountParams(f) != m->argument_count) return invalid;
    LLVMTypeRef result = LLVMGetReturnType(LLVMGlobalGetValueType(f));
    if ((result == LLVMVoidTypeInContext(m->context)) != (dst == NULL) ||
        (dst && *dst != m->values.count)) return invalid;
    for (unsigned i = 0; i < m->argument_count; ++i)
        if (LLVMTypeOf(LLVMGetParam(f, i)) != LLVMTypeOf(m->arguments[i])) return invalid;
    LLVMValueRef call = LLVMBuildCall2(m->builder, LLVMGlobalGetValueType(f), f,
                                       m->arguments, m->argument_count, "");
    m->argument_count = 0;
    return dst ? append(&m->values, call) : ok;
}

NativeStatus cod_native_ir_call(void *handle, uint64_t dst, uint64_t fn) {
    return build_call(handle, fn, &dst);
}

NativeStatus cod_native_ir_call_void(void *handle, uint64_t fn) {
    return build_call(handle, fn, NULL);
}

NativeStatus cod_native_ir_return_void(void *handle) {
    NativeModule *m = handle;
    if (!open_block(m)) return invalid;
    LLVMValueRef fn = LLVMGetBasicBlockParent(LLVMGetInsertBlock(m->builder));
    if (LLVMGetReturnType(LLVMGlobalGetValueType(fn)) != LLVMVoidTypeInContext(m->context)) return invalid;
    LLVMBuildRetVoid(m->builder);
    return ok;
}

NativeStatus cod_native_ir_return(void *handle, uint64_t value) {
    NativeModule *m = handle;
    LLVMValueRef v = at(&m->values, value);
    if (!v || !open_block(m)) return invalid;
    LLVMValueRef fn = LLVMGetBasicBlockParent(LLVMGetInsertBlock(m->builder));
    if (LLVMTypeOf(v) != LLVMGetReturnType(LLVMGlobalGetValueType(fn))) return invalid;
    LLVMBuildRet(m->builder, v);
    return ok;
}

static bool local_block(const NativeModule *m, LLVMBasicBlockRef block) {
    return block && open_block(m) &&
           LLVMGetBasicBlockParent(LLVMGetInsertBlock(m->builder)) == LLVMGetBasicBlockParent(block);
}

NativeStatus cod_native_ir_branch(void *handle, uint64_t test, uint64_t yes, uint64_t no) {
    NativeModule *m = handle;
    LLVMValueRef cond = at(&m->values, test);
    LLVMBasicBlockRef a = at(&m->blocks, yes), b = at(&m->blocks, no);
    if (!cond || LLVMTypeOf(cond) != m->bit || !local_block(m, a) || !local_block(m, b))
        return invalid;
    LLVMBuildCondBr(m->builder, cond, a, b);
    return ok;
}

NativeStatus cod_native_ir_jump(void *handle, uint64_t dst) {
    NativeModule *m = handle;
    LLVMBasicBlockRef block = at(&m->blocks, dst);
    if (!local_block(m, block)) return invalid;
    LLVMBuildBr(m->builder, block);
    return ok;
}

static bool has_type(LLVMValueRef value, LLVMTypeRef type) {
    return value && LLVMTypeOf(value) == type;
}

NativeStatus cod_native_ir_subtract(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!has_type(a, m->word) || !has_type(b, m->word) || !output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildSub(m->builder, a, b, ""));
}

NativeStatus cod_native_ir_add(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!has_type(a, m->word) || !has_type(b, m->word) || !output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildAdd(m->builder, a, b, ""));
}

NativeStatus cod_native_ir_divide(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!has_type(a, m->word) || !has_type(b, m->word) || !output(m, dst) ||
        !LLVMIsAConstantInt(b) || LLVMConstIntGetZExtValue(b) == 0) return invalid;
    return append(&m->values, LLVMBuildUDiv(m->builder, a, b, ""));
}

NativeStatus cod_native_ir_remainder(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!has_type(a, m->word) || !has_type(b, m->word) || !output(m, dst) ||
        !LLVMIsAConstantInt(b) || LLVMConstIntGetZExtValue(b) == 0) return invalid;
    return append(&m->values, LLVMBuildURem(m->builder, a, b, ""));
}

/* The image and the explicit lexical owner both have stable storage.
   Offset 8 identifies a length word followed by exactly that many bytes. */
static LLVMValueRef text_loan(NativeModule *m, LLVMValueRef owner) {
    LLVMValueRef value = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->bytes), owner, 0, "");
    return LLVMBuildInsertValue(m->builder, value, LLVMConstInt(m->word, 8, false), 1, "");
}

NativeStatus cod_native_ir_image(void *handle, NativeInput bytes, uint64_t *dst) {
    NativeModule *m = handle;
    if (!open_block(m) || bytes.size > 256) return invalid;
    LLVMValueRef fields[] = {
        LLVMConstNull(m->word), LLVMConstInt(m->word, bytes.size, false),
        LLVMConstStringInContext(m->context, (const char *)input_bytes(bytes), (unsigned)bytes.size, true)
    };
    LLVMValueRef init = LLVMConstStructInContext(m->context, fields, 3, false);
    LLVMValueRef image = LLVMAddGlobal(m->module, LLVMTypeOf(init), "text");
    LLVMSetInitializer(image, init);
    LLVMSetLinkage(image, LLVMPrivateLinkage);
    LLVMSetGlobalConstant(image, true);
    LLVMSetAlignment(image, 8);
    *dst = m->values.count;
    return append(&m->values, text_loan(m, image));
}

static LLVMValueRef text_header(NativeModule *m, LLVMValueRef text) {
    LLVMValueRef base = LLVMBuildExtractValue(m->builder, text, 0, "");
    LLVMValueRef offset = LLVMBuildExtractValue(m->builder, text, 1, "");
    return LLVMBuildGEP2(m->builder, m->byte, base, &offset, 1, "");
}

NativeStatus cod_native_ir_size(void *handle, uint64_t dst, uint64_t src) {
    NativeModule *m = handle;
    LLVMValueRef text = at(&m->values, src);
    /* Only image literals have the checked ASCII extent in this cut. */
    if (!output(m, dst) || !has_type(text, m->bytes) || !LLVMIsConstant(text)) return invalid;
    return append(&m->values, LLVMBuildLoad2(m->builder, m->word, text_header(m, text), ""));
}

/* Only reached after the emitted first <= past <= size guards. */
NativeStatus cod_native_ir_slice(void *handle, uint64_t dst, uint64_t src, uint64_t first, uint64_t past) {
    NativeModule *m = handle;
    LLVMValueRef text = at(&m->values, src), a = at(&m->values, first), b = at(&m->values, past);
    if (!output(m, dst) || !has_type(text, m->bytes) || !has_type(a, m->word) || !has_type(b, m->word))
        return invalid;
    LLVMBuilderRef build = m->builder;
    LLVMValueRef header = text_header(m, text);
    LLVMValueRef start = LLVMBuildAdd(build, LLVMConstInt(m->word, 8, false), a, "");
    LLVMValueRef data = LLVMBuildGEP2(build, m->byte, header, &start, 1, "");
    LLVMValueRef size = LLVMBuildSub(build, b, a, "");
    LLVMValueRef storage = LLVMBuildAdd(build, LLVMConstInt(m->word, 16, false), size, "");
    LLVMValueRef owner = LLVMBuildArrayAlloca(build, m->byte, storage, "");
    LLVMSetAlignment(owner, 8);
    LLVMValueRef one = LLVMConstInt(m->word, 1, false), two = LLVMConstInt(m->word, 2, false);
    LLVMBuildStore(build, size, LLVMBuildGEP2(build, m->word, owner, &one, 1, ""));
    LLVMBuildMemCpy(build, LLVMBuildGEP2(build, m->word, owner, &two, 1, ""), 1, data, 1, size);
    return append(&m->values, text_loan(m, owner));
}

NativeStatus cod_native_ir_append(void *handle, uint64_t dst, uint64_t receiver, uint64_t piece) {
    NativeModule *m = handle;
    LLVMValueRef out = at(&m->values, receiver), text = at(&m->values, piece);
    if (!output(m, dst) || !has_type(out, m->bytes) || !has_type(text, m->bytes)) return invalid;
    LLVMTypeRef fields[] = {m->pointer, m->word, m->pointer, m->word};
    LLVMTypeRef type = LLVMFunctionType(m->word, fields, 4, false);
    LLVMValueRef leaf = LLVMGetNamedFunction(m->module, "append_utf8");
    if (!leaf) leaf = LLVMAddFunction(m->module, "append_utf8", type);
    if (LLVMGlobalGetValueType(leaf) != type) return invalid;
    LLVMValueRef args[] = {LLVMBuildExtractValue(m->builder, out, 0, ""),
                           LLVMBuildExtractValue(m->builder, out, 1, ""),
                           LLVMBuildExtractValue(m->builder, text, 0, ""),
                           LLVMBuildExtractValue(m->builder, text, 1, "")};
    LLVMValueRef stored = LLVMBuildCall2(m->builder, type, leaf, args, 4, "");
    return append(&m->values, LLVMBuildICmp(m->builder, LLVMIntNE, stored, LLVMConstNull(m->word), ""));
}

static NativeStatus span_call(NativeModule *m, uint64_t dst, const uint64_t *builder,
                              uint64_t source, uint64_t first, uint64_t past) {
    LLVMValueRef bytes = at(&m->values, source), a = at(&m->values, first), b = at(&m->values, past);
    LLVMValueRef out = builder ? at(&m->values, *builder) : NULL;
    if (!output(m, dst) || !has_type(bytes, m->bytes) || !has_type(a, m->word) || !has_type(b, m->word) ||
        (builder && !has_type(out, m->bytes))) return invalid;
    LLVMTypeRef fields[] = {m->pointer, m->word, m->pointer, m->word, m->word, m->word};
    unsigned start = builder ? 0 : 2;
    LLVMTypeRef type = LLVMFunctionType(m->word, fields + start, 6 - start, false);
    const char *symbol = builder ? "append_span" : "valid_span";
    LLVMValueRef leaf = LLVMGetNamedFunction(m->module, symbol);
    if (!leaf) leaf = LLVMAddFunction(m->module, symbol, type);
    if (LLVMGlobalGetValueType(leaf) != type) return invalid;
    LLVMValueRef args[6];
    if (builder) {
        args[0] = LLVMBuildExtractValue(m->builder, out, 0, "");
        args[1] = LLVMBuildExtractValue(m->builder, out, 1, "");
    }
    args[2] = LLVMBuildExtractValue(m->builder, bytes, 0, "");
    args[3] = LLVMBuildExtractValue(m->builder, bytes, 1, "");
    args[4] = a;
    args[5] = b;
    LLVMValueRef result = LLVMBuildCall2(m->builder, type, leaf, args + start, 6 - start, "");
    return append(&m->values, LLVMBuildICmp(m->builder, LLVMIntNE, result, LLVMConstNull(m->word), ""));
}

NativeStatus cod_native_ir_validate(void *handle, uint64_t dst, uint64_t source, uint64_t first, uint64_t past) {
    return span_call(handle, dst, NULL, source, first, past);
}

NativeStatus cod_native_ir_append_span(void *handle, uint64_t dst, uint64_t builder, uint64_t source,
                                      uint64_t first, uint64_t past) {
    return span_call(handle, dst, &builder, source, first, past);
}

NativeStatus cod_native_ir_equal(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!a || !b || !output(m, dst) || LLVMTypeOf(a) != LLVMTypeOf(b) ||
        LLVMGetTypeKind(LLVMTypeOf(a)) != LLVMIntegerTypeKind) return invalid;
    return append(&m->values, LLVMBuildICmp(m->builder, LLVMIntEQ, a, b, ""));
}

NativeStatus cod_native_ir_less(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if ((!has_type(a, m->word) && !has_type(a, m->byte)) ||
        !has_type(b, LLVMTypeOf(a)) || !output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildICmp(m->builder, LLVMIntULT, a, b, ""));
}

NativeStatus cod_native_ir_at_most(void *handle, uint64_t dst, uint64_t left, uint64_t right) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, left), b = at(&m->values, right);
    if (!has_type(a, m->word) || !has_type(b, m->word) || !output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildICmp(m->builder, LLVMIntULE, a, b, ""));
}

static NativeStatus read_element(NativeModule *m, uint64_t dst, uint64_t base, uint64_t offset,
                                 LLVMTypeRef type) {
    LLVMValueRef ptr = at(&m->values, base), i = at(&m->values, offset);
    if (!has_type(ptr, m->pointer) || !LLVMIsAExtractValueInst(ptr) ||
        !has_type(i, m->word) || !output(m, dst)) return invalid;
    LLVMValueRef addr = LLVMBuildGEP2(m->builder, type, ptr, &i, 1, "");
    return append(&m->values, LLVMBuildLoad2(m->builder, type, addr, ""));
}

NativeStatus cod_native_ir_byte_at(void *handle, uint64_t dst, uint64_t base, uint64_t offset) {
    NativeModule *m = handle;
    return read_element(m, dst, base, offset, m->byte);
}

NativeStatus cod_native_ir_word_at(void *handle, uint64_t dst, uint64_t base, uint64_t offset) {
    NativeModule *m = handle;
    return read_element(m, dst, base, offset, m->word);
}

NativeStatus cod_native_ir_pair(void *handle, uint64_t dst, uint64_t a, uint64_t b) {
    NativeModule *m = handle;
    LLVMValueRef first = at(&m->values, a), second = at(&m->values, b);
    if (!has_type(first, m->word) || !has_type(second, m->word) || !output(m, dst)) return invalid;
    LLVMValueRef pair = LLVMBuildInsertValue(m->builder, LLVMGetUndef(m->span), first, 0, "");
    return append(&m->values, LLVMBuildInsertValue(m->builder, pair, second, 1, ""));
}

/* Only for the standalone target with no installed handler. */
static NativeStatus departure(NativeModule *m, const char *name) {
    if (!open_block(m)) return invalid;
    LLVMTypeRef type = LLVMFunctionType(LLVMVoidTypeInContext(m->context), NULL, 0, false);
    LLVMValueRef sink = LLVMGetNamedFunction(m->module, name);
    if (!sink) sink = LLVMAddFunction(m->module, name, type);
    if (LLVMGlobalGetValueType(sink) != type) return invalid;
    LLVMBuildCall2(m->builder, type, sink, NULL, 0, "");
    LLVMBuildUnreachable(m->builder);
    return ok;
}

NativeStatus cod_native_ir_assertion_failed(void *handle) {
    return departure(handle, "assertion_failed");
}

NativeStatus cod_native_ir_storage_failed(void *handle) {
    return departure(handle, "storage_failed");
}

NativeStatus cod_native_ir_reservation_failed(void *handle) {
    return departure(handle, "reservation_failed");
}

/* Regional arrays use {owner, offset}. The offset survives movement.
   Pass byte arguments as words at the private C boundary. */
static LLVMValueRef storage_call(NativeModule *m, const char *name, LLVMTypeRef result,
                                 LLVMValueRef args[], unsigned count) {
    LLVMTypeRef fields[] = {m->pointer, m->word, m->word, m->word};
    if (count > 4) return NULL;
    for (unsigned i = 0; i < count; ++i)
        if (!has_type(args[i], fields[i])) return NULL;
    LLVMTypeRef type = LLVMFunctionType(result, fields, count, false);
    LLVMValueRef fn = LLVMGetNamedFunction(m->module, name);
    if (!fn) fn = LLVMAddFunction(m->module, name, type);
    if (LLVMGlobalGetValueType(fn) != type) return NULL;
    return LLVMBuildCall2(m->builder, type, fn, args, count, "");
}

NativeStatus cod_native_ir_reserve_bytes(void *handle, uint64_t dst, uint64_t region,
                                         uint64_t count, uint64_t fill) {
    NativeModule *m = handle;
    LLVMValueRef byte = at(&m->values, fill);
    if (!output(m, dst) || !has_type(byte, m->byte)) return invalid;
    LLVMValueRef args[] = {at(&m->values, region), at(&m->values, count),
                           LLVMBuildZExt(m->builder, byte, m->word, "")};
    LLVMValueRef offset = storage_call(m, "reserve_bytes", m->word, args, 3);
    return offset ? append(&m->values, offset) : invalid;
}

static NativeStatus aggregate(NativeModule *m, LLVMTypeRef type, LLVMValueRef a, LLVMValueRef b) {
    LLVMValueRef pair = LLVMBuildInsertValue(m->builder, LLVMGetUndef(type), a, 0, "");
    return append(&m->values, LLVMBuildInsertValue(m->builder, pair, b, 1, ""));
}

NativeStatus cod_native_ir_byte_loan(void *handle, uint64_t dst, uint64_t region, uint64_t offset) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, region), b = at(&m->values, offset);
    if (!output(m, dst) || !has_type(a, m->pointer) || !has_type(b, m->word)) return invalid;
    return aggregate(m, m->bytes, a, b);
}

NativeStatus cod_native_ir_read_bytes(void *handle, uint64_t dst, uint64_t loan) {
    NativeModule *m = handle;
    LLVMValueRef ref = at(&m->values, loan);
    if (!output(m, dst) || !has_type(ref, m->bytes)) return invalid;
    return append(&m->values, ref);
}

NativeStatus cod_native_ir_byte_count(void *handle, uint64_t dst, uint64_t loan) {
    NativeModule *m = handle;
    LLVMValueRef ref = at(&m->values, loan);
    if (!output(m, dst) || !has_type(ref, m->bytes)) return invalid;
    LLVMValueRef args[] = {LLVMBuildExtractValue(m->builder, ref, 0, ""),
                           LLVMBuildExtractValue(m->builder, ref, 1, "")};
    LLVMValueRef size = storage_call(m, "byte_count", m->word, args, 2);
    return size ? append(&m->values, size) : invalid;
}

static LLVMTypeRef byte_destination(NativeModule *m) {
    LLVMTypeRef fields[] = {m->bytes, m->word};
    return LLVMStructTypeInContext(m->context, fields, 2, false);
}

NativeStatus cod_native_ir_byte_destination(void *handle, uint64_t dst, uint64_t loan, uint64_t index) {
    NativeModule *m = handle;
    LLVMValueRef a = at(&m->values, loan), b = at(&m->values, index);
    if (!output(m, dst) || !has_type(a, m->bytes) || !has_type(b, m->word)) return invalid;
    return aggregate(m, byte_destination(m), a, b);
}

NativeStatus cod_native_ir_write_byte(void *handle, uint64_t dest, uint64_t value) {
    NativeModule *m = handle;
    LLVMValueRef slot = at(&m->values, dest), byte = at(&m->values, value);
    if (!open_block(m) || !has_type(slot, byte_destination(m)) || !has_type(byte, m->byte)) return invalid;
    LLVMValueRef loan = LLVMBuildExtractValue(m->builder, slot, 0, "");
    LLVMValueRef args[] = {LLVMBuildExtractValue(m->builder, loan, 0, ""),
                           LLVMBuildExtractValue(m->builder, loan, 1, ""),
                           LLVMBuildExtractValue(m->builder, slot, 1, ""),
                           LLVMBuildZExt(m->builder, byte, m->word, "")};
    return storage_call(m, "write_byte", LLVMVoidTypeInContext(m->context), args, 4) ? ok : invalid;
}

NativeStatus cod_native_ir_bounds_error(void *handle, uint64_t index, uint64_t count) {
    NativeModule *m = handle;
    LLVMValueRef args[] = {at(&m->values, index), at(&m->values, count)};
    if (!open_block(m) || !has_type(args[0], m->word) || !has_type(args[1], m->word)) return invalid;
    LLVMTypeRef fields[] = {m->word, m->word};
    LLVMTypeRef type = LLVMFunctionType(LLVMVoidTypeInContext(m->context), fields, 2, false);
    LLVMValueRef sink = LLVMGetNamedFunction(m->module, "bounds_error");
    if (!sink) sink = LLVMAddFunction(m->module, "bounds_error", type);
    if (LLVMGlobalGetValueType(sink) != type) return invalid;
    LLVMBuildCall2(m->builder, type, sink, args, 2, "");
    LLVMBuildUnreachable(m->builder);
    return ok;
}

NativeStatus cod_native_ir_product(void *handle, uint64_t dst, uint64_t accepted,
                                   uint64_t a, uint64_t b, uint64_t c) {
    NativeModule *m = handle;
    LLVMValueRef fields[] = {at(&m->values, accepted), at(&m->values, a),
                             at(&m->values, b), at(&m->values, c)};
    if (!output(m, dst)) return invalid;
    for (unsigned i = 0; i < 4; ++i)
        if (!has_type(fields[i], LLVMStructGetTypeAtIndex(m->product, i))) return invalid;
    LLVMValueRef value = LLVMGetUndef(m->product);
    for (unsigned i = 0; i < 4; ++i)
        value = LLVMBuildInsertValue(m->builder, value, fields[i], i, "");
    return append(&m->values, value);
}

NativeStatus cod_native_ir_constant(void *handle, uint64_t dst, uint64_t value) {
    NativeModule *m = handle;
    if (!output(m, dst)) return invalid;
    return append(&m->values, LLVMConstInt(m->word, value, false));
}

NativeStatus cod_native_ir_byte_constant(void *handle, uint64_t dst, uint64_t value) {
    NativeModule *m = handle;
    if (!output(m, dst) || value > UINT8_MAX) return invalid;
    return append(&m->values, LLVMConstInt(m->byte, value, false));
}

NativeStatus cod_native_ir_widen_byte(void *handle, uint64_t dst, uint64_t src) {
    NativeModule *m = handle;
    LLVMValueRef byte = at(&m->values, src);
    if (!output(m, dst) || !has_type(byte, m->byte)) return invalid;
    return append(&m->values, LLVMBuildZExt(m->builder, byte, m->word, ""));
}

NativeStatus cod_native_ir_bit(void *handle, uint64_t dst, uint64_t bit) {
    NativeModule *m = handle;
    if (!output(m, dst) || bit > 1) return invalid;
    return append(&m->values, LLVMConstInt(m->bit, bit, false));
}

NativeStatus cod_native_ir_local(void *handle, uint64_t dst) {
    NativeModule *m = handle;
    if (!output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildAlloca(m->builder, m->word, ""));
}

NativeStatus cod_native_ir_pair_slot(void *handle, uint64_t dst) {
    NativeModule *m = handle;
    if (!output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildAlloca(m->builder, m->span, ""));
}

static bool pair_loan(NativeModule *m, LLVMValueRef base) {
    return has_type(base, m->pointer) && (LLVMIsAArgument(base) ||
           (LLVMIsAAllocaInst(base) && LLVMGetAllocatedType(base) == m->span));
}

NativeStatus cod_native_ir_readonly(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef base = at(&m->values, source);
    if (!output(m, dst) || !pair_loan(m, base)) return invalid;
    return append(&m->values, base);
}

NativeStatus cod_native_ir_absent(void *handle, uint64_t dst) {
    NativeModule *m = handle;
    if (!output(m, dst)) return invalid;
    return append(&m->values, LLVMConstNull(m->pointer));
}

NativeStatus cod_native_ir_link_slot(void *handle, uint64_t dst) {
    NativeModule *m = handle;
    if (!output(m, dst)) return invalid;
    return append(&m->values, LLVMBuildAlloca(m->builder, m->pointer, ""));
}

static bool link_slot(NativeModule *m, LLVMValueRef slot) {
    return slot && LLVMIsAAllocaInst(slot) && LLVMGetAllocatedType(slot) == m->pointer;
}

NativeStatus cod_native_ir_save_link(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef slot = at(&m->values, dst), value = at(&m->values, source);
    if (!open_block(m) || !link_slot(m, slot) || !has_type(value, m->pointer)) return invalid;
    LLVMBuildStore(m->builder, value, slot);
    return ok;
}

NativeStatus cod_native_ir_load_link(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef slot = at(&m->values, source);
    if (!output(m, dst) || !link_slot(m, slot)) return invalid;
    return append(&m->values, LLVMBuildLoad2(m->builder, m->pointer, slot, ""));
}

NativeStatus cod_native_ir_present(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef link = at(&m->values, source);
    if (!output(m, dst) || !has_type(link, m->pointer)) return invalid;
    return append(&m->values, LLVMBuildIsNotNull(m->builder, link, ""));
}

NativeStatus cod_native_ir_reborrow(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef link = at(&m->values, source);
    if (!output(m, dst) || !has_type(link, m->pointer)) return invalid;
    return append(&m->values, link);
}

NativeStatus cod_native_ir_load(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef slot = at(&m->values, source);
    if (!slot || !LLVMIsAAllocaInst(slot) || LLVMGetAllocatedType(slot) != m->word || !output(m, dst))
        return invalid;
    return append(&m->values, LLVMBuildLoad2(m->builder, m->word, slot, ""));
}

NativeStatus cod_native_ir_load_field(void *handle, uint64_t dst, uint64_t source, uint64_t field) {
    NativeModule *m = handle;
    LLVMValueRef base = at(&m->values, source);
    if (!output(m, dst) || !pair_loan(m, base) ||
        field >= LLVMCountStructElementTypes(m->span)) return invalid;
    LLVMValueRef address = LLVMBuildStructGEP2(m->builder, m->span, base, (unsigned)field, "");
    return append(&m->values, LLVMBuildLoad2(m->builder, m->word, address, ""));
}

NativeStatus cod_native_ir_member(void *handle, uint64_t dst, uint64_t source, uint64_t role, uint64_t field) {
    NativeModule *m = handle;
    LLVMValueRef base = at(&m->values, source);
    if (!output(m, dst) || !has_type(base, m->pointer) || role >= sizeof m->records / sizeof *m->records ||
        !(LLVMIsAArgument(base) || LLVMIsALoadInst(base))) return invalid;
    LLVMTypeRef layout = m->records[role];
    if (!layout || field >= LLVMCountStructElementTypes(layout)) return invalid;
    LLVMTypeRef type = LLVMStructGetTypeAtIndex(layout, (unsigned)field);
    LLVMValueRef address = LLVMBuildStructGEP2(m->builder, layout, base, (unsigned)field, "");
    return append(&m->values, LLVMBuildLoad2(m->builder, type, address, ""));
}

NativeStatus cod_native_ir_write_loan(void *handle, uint64_t dst, uint64_t src) {
    NativeModule *m = handle;
    LLVMValueRef base = at(&m->values, dst), value = at(&m->values, src);
    if (!open_block(m) || !has_type(base, m->pointer) ||
        !(LLVMIsAArgument(base) || (LLVMIsAAllocaInst(base) && LLVMGetAllocatedType(base) == m->word)) ||
        !has_type(value, m->word)) return invalid;
    LLVMBuildStore(m->builder, value, base);
    return ok;
}

NativeStatus cod_native_ir_store_field(void *handle, uint64_t dst, uint64_t field, uint64_t src) {
    NativeModule *m = handle;
    LLVMValueRef base = at(&m->values, dst), value = at(&m->values, src);
    if (!open_block(m) || !pair_loan(m, base) || field >= LLVMCountStructElementTypes(m->span) ||
        !has_type(value, m->word)) return invalid;
    LLVMValueRef address = LLVMBuildStructGEP2(m->builder, m->span, base, (unsigned)field, "");
    LLVMBuildStore(m->builder, value, address);
    return ok;
}

NativeStatus cod_native_ir_store(void *handle, uint64_t dest, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef slot = at(&m->values, dest), value = at(&m->values, source);
    if (!slot || !LLVMIsAAllocaInst(slot) || LLVMGetAllocatedType(slot) != m->word ||
        !has_type(value, m->word) || !open_block(m))
        return invalid;
    LLVMBuildStore(m->builder, value, slot);
    return ok;
}

/* Failure is reported by the LLVM status even when the diagnostic
   allocation fails. Keep cleanup independent of the message. */
static void finish_message(char *message, bool error) {
    if (!message) return;
    if (error) fputs(message, stderr);
    LLVMDisposeMessage(message);
}

static bool verified(NativeModule *m) {
    char *message = NULL;
    LLVMBool error = LLVMVerifyModule(m->module, LLVMReturnStatusAction, &message);
    finish_message(message, error);
    return !error;
}

NativeStatus cod_native_ir_same_word(void *handle, uint64_t dst, uint64_t source) {
    NativeModule *m = handle;
    LLVMValueRef value = at(&m->values, source);
    if (!has_type(value, m->word) || !output(m, dst)) return invalid;
    return append(&m->values, value);
}
