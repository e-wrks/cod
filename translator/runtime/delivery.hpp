#pragma once
#include "cod_native.h"
#include "region.hpp"
#include <memory>

inline NativeInput borrow(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size};
}

inline NativeOutput writable(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size};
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
