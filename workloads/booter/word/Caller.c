/* All backing is stable for the duration of the synchronous call. */
#include <stdint.h>
#include <stdio.h>

typedef struct { const unsigned char *p; uint64_t count; } View;
typedef struct { uint64_t first, past; } Span;
extern _Bool word(View text, Span site, View name);

int main(void) {
    View source = {(const unsigned char *)"x SourceLines", 13};
    Span full = {2, 13}, empty = {2, 2}, eof = {13, 13};
    View name = {(const unsigned char *)"SourceLines", 11};
    View blank = {(const unsigned char *)"", 0};
    printf("%d\n", word(source, full, name));
    printf("%d\n", word(source, full, (View){(const unsigned char *)"SourceLine", 10}));
    printf("%d\n", word(source, full, (View){(const unsigned char *)"SourceLineX", 11}));
    printf("%d\n", word(source, full, (View){(const unsigned char *)"XourceLines", 11}));
    printf("%d\n", word(source, full, (View){(const unsigned char *)"SouXceLines", 11}));
    printf("%d\n", word(source, empty, blank));
    printf("%d\n", word(source, empty, name));
    printf("%d\n", word(source, eof, blank));
    printf("%d\n", word(source, eof, name));

    View multibyte = {(const unsigned char *)"a界", 4};
    Span ideograph = {1, 4};
    printf("%d\n", word(multibyte, ideograph, (View){(const unsigned char *)"界", 3}));
    printf("%d\n", word(multibyte, ideograph, (View){(const unsigned char *)"畍", 3}));
}
