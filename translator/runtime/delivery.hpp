#pragma once
#include "cod_native.h"
#include "region.hpp"
#include <memory>
#include <vector>

using Bytes = std::vector<uint8_t>;

inline NativeInput borrow(const Bytes& bytes) {
    return {&bytes, 0, bytes.size(), 0};
}

inline NativeInput borrow(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size, 1};
}

inline NativeOutput writable(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size};
}

extern "C" const unsigned char *input_bytes(NativeInput input) {
    if (input.regional) {
        auto *owner = static_cast<const Backing *>(input.owner);
        if (!owner) abort();
        try { return owner->range(input.offset, input.size); }
        catch (const RegionFailure&) { abort(); }
    }
    const auto *bytes = static_cast<const Bytes *>(input.owner);
    if (!bytes || input.offset > bytes->size() ||
        input.size > bytes->size() - input.offset) abort();
    static const unsigned char empty = 0;
    return input.size ? bytes->data() + input.offset : &empty;
}

extern "C" unsigned char *output_bytes(NativeOutput output) {
    auto *owner = static_cast<Backing *>(output.owner);
    if (!owner) abort();
    try { return owner->writable(output.offset, output.size); }
    catch (const RegionFailure&) { abort(); }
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
