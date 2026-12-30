#ifndef COD_NATIVE_H
#define COD_NATIVE_H

#include <stdint.h>
#include <stdlib.h>

typedef enum {
    COD_NATIVE_OK, COD_NATIVE_IO, COD_NATIVE_FAILED, COD_NATIVE_BOUNDARY_ERROR
} NativeCode;
typedef struct { NativeCode code; int os_error; } NativeStatus;

/* One synchronous readonly loan. Only input_bytes resolves the location. */
typedef struct {
    const void *owner;
    uint64_t offset, size;
    uint8_t regional;
} NativeInput;

typedef struct {
    void *owner;
    uint64_t offset, size;
} NativeOutput;

#ifdef __cplusplus
extern "C" {
#endif
const unsigned char *input_bytes(NativeInput);
unsigned char *output_bytes(NativeOutput);
#ifdef __cplusplus
}
#endif

#endif
