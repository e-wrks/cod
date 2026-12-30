#include <stdexcept>
#include <vector>

// The host receives a status and an output only on success.
extern "C" int select_value(unsigned index, int *result) noexcept {
    try {
        const std::vector<int> values{17, 42};
        *result = values.at(index);
        return 0;
    } catch (const std::out_of_range &) {
        return 19;
    } catch (...) {
        return 20;
    }
}
