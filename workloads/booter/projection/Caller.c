#include <assert.h>
#include <stdint.h>

extern uint64_t project(uint64_t first, uint64_t past);

int main(void) {
    assert(project(2, 13) == (PAST ? 13u : 2u));
    assert(project(2, 2) == 2);
    assert(project(37, UINT64_MAX) == (PAST ? UINT64_MAX : 37));
}
