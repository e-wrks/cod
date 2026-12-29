/* Consume the CoD reader's index and visit every byte span, then EOF. */
int main(void) {
    uint64_t n, count;
    if (scanf("%" SCNu64 "%" SCNu64, &n, &count) != 2 ||
        n > 1000000 || count == 0 || count > n + 1) return 1;
    uint64_t *starts = calloc((size_t) count, sizeof *starts);
    if (!starts) return 1;
    for (uint64_t i = 0; i < count; ++i) {
        if (scanf("%" SCNu64, &starts[i]) != 1) {
            free(starts);
            return 1;
        }
    }
    const Bytes bytes = {n};
    const Lines lines = {count, starts};
    const Revision body = {&bytes, &lines};
    const Provider provider = {&body};
    for (uint64_t i = 0; i <= n; ++i) {
        Point start = {0}, finish = {0};
        lookup(&provider, i, i == n ? n : i + 1, &start, &finish);
        printf("%" PRIu64 " %" PRIu64 " %" PRIu64 " %" PRIu64 "\n",
               start.line, start.byte_column, finish.line, finish.byte_column);
    }
    free(starts);
    return fflush(stdout) || ferror(stdout);
}
