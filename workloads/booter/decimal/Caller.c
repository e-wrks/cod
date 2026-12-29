#include "../Builder.h"

extern void render(Owner *, uint64_t, const Point *);

int main(void) {
    Point point;
    char prefix[257];
    if (scanf("%" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %256s",
              &point.line, &point.column, &caller.slot, &caller.ceiling, prefix) != 5 ||
        !caller.slot || caller.slot > 4096 || caller.ceiling > 4096 || caller.ceiling < strlen(prefix))
        return 2;
    Builder b = {strlen(prefix), strlen(prefix), caller.slot + sizeof b};
    caller.base = calloc(1, b.data + b.capacity);
    if (!caller.base) return 1;
    memcpy(caller.base + caller.slot, &b, sizeof b);
    memcpy(caller.base + b.data, prefix, b.size);
    render(&caller, caller.slot, &point);
    return finish(0);
}
