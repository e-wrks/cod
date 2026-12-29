/* One output for this process. The host still owns stdout. */
NativeStatus cod_new_Emission(void **handle) {
    *handle = stdout;
    return (NativeStatus){COD_NATIVE_OK, 0};
}

void cod_dispose_Emission(void *handle) { (void)handle; }

NativeStatus cod_native_write_unit(void *handle, NativeInput bytes) {
    FILE *out = handle;
    if (fwrite(input_bytes(bytes), 1, bytes.size, out) != bytes.size || fflush(out))
        return (NativeStatus){COD_NATIVE_IO, errno};
    return (NativeStatus){COD_NATIVE_OK, 0};
}
