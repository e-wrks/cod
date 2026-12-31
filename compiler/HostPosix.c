/* Private native leaves for the hosted compiler. CoD emits the complete
   module. This provider verifies, links and delivers that module. */
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <spawn.h>
#include <stdio.h>
#include <sys/wait.h>
#include <unistd.h>

#include <llvm-c/Analysis.h>
#include <llvm-c/Core.h>
#include <llvm-c/BitWriter.h>
#include <llvm-c/IRReader.h>

static const unsigned char runtime[] = {
#include "stderr_object.inc"
};

typedef struct {
    LLVMContextRef context;
    LLVMModuleRef module;
} HostModule;

static NativeStatus result(int error) {
    return (NativeStatus){error ? COD_NATIVE_IO : COD_NATIVE_OK, error};
}

NativeStatus cod_new_HostModule(void **out) {
    HostModule *unit = calloc(1, sizeof *unit);
    if (!unit) return result(ENOMEM);
    unit->context = LLVMContextCreate();
    *out = unit;
    return result(0);
}

void cod_dispose_HostModule(void *payload) {
    HostModule *unit = payload;
    if (unit->module) LLVMDisposeModule(unit->module);
    LLVMContextDispose(unit->context);
    free(unit);
}

NativeStatus cod_native_verify_module(void *payload, NativeInput ir) {
    HostModule *unit = payload;
    if (unit->module || !ir.size) return result(EINVAL);
    LLVMMemoryBufferRef bytes = LLVMCreateMemoryBufferWithMemoryRangeCopy(
        (const char *)input_bytes(ir), ir.size, "entry");
    LLVMModuleRef module = NULL;
    char *message = NULL;
    int failed = LLVMParseIRInContext2(unit->context, bytes, &module, &message);
    LLVMDisposeMemoryBuffer(bytes);
    if (message) LLVMDisposeMessage(message);
    if (failed) return result(EINVAL);

    if (LLVMVerifyModule(module, LLVMReturnStatusAction, NULL)) {
        LLVMDisposeModule(module);
        return result(EINVAL);
    }
    unit->module = module;
    return result(0);
}

static int wait_status(pid_t child, int *status) {
    int state;
    while (waitpid(child, &state, 0) < 0) {
        if (errno != EINTR) return errno;
    }
    if (!WIFEXITED(state)) return EIO;
    *status = WEXITSTATUS(state);
    return 0;
}

/* No user flags or executable search. Keep tool output off the program's
   streams. The command reports a failed build through its own writer. */
static int link_image(char *bitcode, char *support, char *image) {
    char *argv[] = {COD_HOST_CC, "-O1", "-pthread", bitcode, support, "-o", image, NULL};
    char *env[] = {NULL};
    posix_spawn_file_actions_t actions;
    int error = posix_spawn_file_actions_init(&actions);
    if (error) return error;
    error = posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
    if (!error) error = posix_spawn_file_actions_adddup2(&actions, STDERR_FILENO, STDOUT_FILENO);
    pid_t child;
    if (!error) error = posix_spawn(&child, argv[0], &actions, NULL, argv, env);
    posix_spawn_file_actions_destroy(&actions);
    if (error) return error;
    int status;
    error = wait_status(child, &status);
    return error ? error : (status ? EIO : 0);
}

static int launch(char *image, uint64_t *code) {
    extern char **environ;
    char *argv[] = {image, NULL};
    pid_t child;
    int error = posix_spawn(&child, image, NULL, NULL, argv, environ);
    if (error) return error;
    int status;
    error = wait_status(child, &status);
    if (!error) *code = (uint64_t)status;
    return error;
}

/* A private file can acquire fd 2 when stderr was closed. Own and close
   it explicitly before spawning the driver or delivering any diagnostic. */
static int write_file(const char *path, const void *data, size_t size) {
    FILE *file = fopen(path, "wb");
    if (!file) return errno;
    int error = fwrite(data, 1, size, file) == size ? 0 : EIO;
    if (fclose(file) && !error) error = errno;
    return error;
}

static int write_bitcode(LLVMModuleRef module, const char *path) {
    LLVMMemoryBufferRef bytes = LLVMWriteBitcodeToMemoryBuffer(module);
    int error = write_file(path, LLVMGetBufferStart(bytes), LLVMGetBufferSize(bytes));
    LLVMDisposeMemoryBuffer(bytes);
    return error;
}

/* Keep the unpublished file on the destination filesystem. Never open
   the user's previous executable for writing or launch it as a fallback. */
static int deliver(HostModule *unit, const char *output, uint64_t *code) {
    if (!unit->module) return EINVAL;
    const char *last = output ? strrchr(output, '/') : NULL;
    int prefix = last ? (int)(last + 1 - output) : 0;
    char stage[PATH_MAX];
    int n = snprintf(stage, sizeof stage, "%s%.*s.cod-XXXXXX",
                     output ? (output[0] == '/' ? "" : "./") : "/tmp/",
                     prefix, output ? output : "");
    if (n < 0 || n >= PATH_MAX - 16) return ENAMETOOLONG;
    if (!mkdtemp(stage)) return errno;
    char bitcode[PATH_MAX], support[PATH_MAX], image[PATH_MAX];
    snprintf(bitcode, sizeof bitcode, "%s/module.bc", stage);
    snprintf(support, sizeof support, "%s/stderr.o", stage);
    snprintf(image, sizeof image, "%s/program", stage);
    int error = write_bitcode(unit->module, bitcode);
    if (!error) error = write_file(support, runtime, sizeof runtime);
    if (!error) error = link_image(bitcode, support, image);
    if (!error) {
        if (!output) error = launch(image, code);
        else if (rename(image, output)) error = errno;
    }
    unlink(image);
    unlink(support);
    unlink(bitcode);
    rmdir(stage);
    return error;
}

NativeStatus cod_native_publish_module(void *payload, NativeInput path) {
    if (path.size >= PATH_MAX) return result(ENAMETOOLONG);
    if (!path.size) return result(EINVAL);
    char output[PATH_MAX];
    memcpy(output, input_bytes(path), path.size);
    if (memchr(output, 0, path.size)) return result(EINVAL);
    output[path.size] = 0;
    return result(deliver(payload, output, NULL));
}

NativeStatus cod_native_run_module(void *payload, uint64_t *code) {
    return result(deliver(payload, NULL, code));
}
