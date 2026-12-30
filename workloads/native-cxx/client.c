#include <stdio.h>

extern int select_value(unsigned index, int *result);

int main(void) {
    int result = -1;
    if (select_value(1, &result) != 0 || result != 42) return 1;
    if (select_value(2, &result) != 19 || result != 42) return 2;
    printf("%d\n", result);
    return 0;
}
