#pragma once
#include "cod_native.h"
#include <memory>
#include <vector>

using Bytes = std::vector<uint8_t>;

inline NativeInput borrow(const Bytes& bytes) {
    return {&bytes, 0, bytes.size()};
}

extern "C" const unsigned char *input_bytes(NativeInput input) {
    const auto *bytes = static_cast<const Bytes *>(input.owner);
    if (!bytes || input.offset > bytes->size() ||
        input.size > bytes->size() - input.offset) abort();
    static const unsigned char empty = 0;
    return input.size ? bytes->data() + input.offset : &empty;
}

extern "C" unsigned char *output_bytes(NativeOutput output) {
    auto *bytes = static_cast<Bytes *>(output.owner);
    if (!bytes || output.offset > bytes->size() ||
        output.size > bytes->size() - output.offset) abort();
    static unsigned char empty;
    return output.size ? bytes->data() + output.offset : &empty;
}

struct IOException { int error; };
struct NativeFailure {};
struct BoundaryFailure {};

inline void check_status(NativeStatus status, bool checked = true) {
    if (status.code == COD_NATIVE_OK && !status.os_error) return;
    if (checked && status.code == COD_NATIVE_IO && status.os_error > 0)
        throw IOException{status.os_error};
    if (status.code == COD_NATIVE_FAILED && !status.os_error)
        throw NativeFailure{};
    throw BoundaryFailure{};
}

using Resource = std::unique_ptr<void, void (*)(void *)>;

inline Resource acquire(NativeStatus (*open)(void **), void (*dispose)(void *), bool checked) {
    void *payload = nullptr;
    check_status(open(&payload), checked);
    if (!payload) throw BoundaryFailure{};
    return Resource(payload, dispose);
}

// The active slot belongs to this program. Nested installations restore
// their predecessor before the resource member releases the borrow.
class Installation {
    Resource resource;
    void *&slot;
    void *previous;
public:
    Installation(void *&target, Resource acquired)
        : resource(std::move(acquired)), slot(target), previous(target) {
        slot = resource.get();
    }
    ~Installation() { slot = previous; }
};

inline void *current(void *slot) {
    if (!slot) throw BoundaryFailure{};
    return slot;
}
