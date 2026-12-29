/* Privileged storage validates the whole span. It never chooses which
   widths to try, what to escape or where to resume a traversal. */
static bool valid_encoding(const unsigned char *s, uint64_t i, uint64_t past) {
    while (i < past) {
        unsigned head = s[i++];
        if (head <= 0x7f) continue;
        if (head < 0xc2 || head > 0xf4) return false;
        unsigned extra = head < 0xe0 ? 1 : head < 0xf0 ? 2 : 3;
        if (extra > past - i) return false;
        /* Exclude overlong, surrogate and out-of-range encodings. */
        if ((head == 0xe0 && s[i] < 0xa0) || (head == 0xed && s[i] > 0x9f) ||
            (head == 0xf0 && s[i] < 0x90) || (head == 0xf4 && s[i] > 0x8f)) return false;
        for (unsigned j = 0; j < extra; ++j)
            if ((s[i++] & 0xc0) != 0x80) return false;
    }
    return true;
}

uint64_t valid_span(const unsigned char *text, uint64_t count, uint64_t first, uint64_t past) {
    if (text != source || count != size) abort();
    bool valid = first <= past && past <= count && valid_encoding(text, first, past);
    fprintf(stderr, "span %" PRIu64 " %" PRIu64 " %u\n", first, past, (unsigned)valid);
    return valid;
}

uint64_t append_span(Owner *owner, uint64_t slot, const unsigned char *text, uint64_t count,
                     uint64_t first, uint64_t past) {
    if (text != source || count != size || first > past || past > count) abort();
    return append_bytes(owner, slot, text + first, past - first);
}
