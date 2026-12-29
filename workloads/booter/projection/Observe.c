/* Same provider, observe disposal in a separate run. No change to writes. */
#define cod_dispose_LLVMSession release_session
#include "LLVM.c"
#undef cod_dispose_LLVMSession

void cod_dispose_LLVMSession(void *handle) {
    size_t count = ((Session *)handle)->count;
    release_session(handle);
    fprintf(stderr, "released %zu\n", count);
}
