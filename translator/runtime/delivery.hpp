#pragma once
#include "cod_native.h"
#include "region.hpp"
#include <memory>
#include <list>
#include <variant>
#include <vector>

inline NativeInput borrow(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size};
}

inline NativeOutput writable(RegionalBytes bytes) {
    const auto size = bytes.size();
    return {&bytes.owner, bytes.offset + sizeof(std::uint64_t), size};
}

struct IOException { int error; };
// One live destination per originating call. A forwarded group keeps
// that destination. Only its own supplier can resume normal IO handling.
struct GroupCall {};
struct EscapedIO { const GroupCall *target; IOException failure; };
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

// Each list node keeps a stable descriptor. Its payload can move.
class BitsInstallation {
    Location value;
    Location *&slot;
    Location *previous;
public:
    BitsInstallation(Location *&target, Location ready)
        : value(ready), slot(target), previous(target) { slot = &value; }
    BitsInstallation(const BitsInstallation&) = delete;
    ~BitsInstallation() { slot = previous; }
};

// A bottom-returning here body with a constant Boolean return only
// needs its live supplier and its checked operand. Invocation transfers
// to that activation, even through other instances of the same routine.
class Activation;
struct BoolReturn { const Activation *target; bool answer; };
[[noreturn]] inline void behave(BoolReturn current) {
    if (!current.target) throw BoundaryFailure{};
    throw current;
}

template<class T> class ScopedSupply {
    T& slot;
    T previous;
public:
    ScopedSupply(T& target, T source)
        : slot(target), previous(target) { slot = source; }
    ScopedSupply(const ScopedSupply&) = delete;
    ~ScopedSupply() { slot = previous; }
};

// These pointers designate fixed lexical slots, never region payloads.
using ViewInstallation = ScopedSupply<const Location *>;
using ExitInstallation = ScopedSupply<BoolReturn>;

inline const Location *active_view(const Location *slot) {
    if (!slot) throw BoundaryFailure{};
    return slot;
}

// A routine or double-brace callback with cleanup has its own activation
// on each invocation. Branches and supplied single-brace groups register
// in their enclosing full scope. A C++ block only limits the spelling
// of a local. Deferred writes use activation-owned slots for those locals.
class Activation {
    using Tree = std::unique_ptr<Region>;
    using Slots = std::vector<Location>;
    using Entry = std::variant<Installation, BitsInstallation, ViewInstallation, ExitInstallation, Slots, Resource, Tree, std::uint64_t>;
    std::list<Entry> live;
    struct DeferredWord {
        Location target;
        Measure position;
        const std::uint64_t& source;
    };
    std::list<DeferredWord> delayed;
public:
    Activation() = default;
    Activation(const Activation&) = delete;
    ~Activation() {
        // Select the field and read the slot during cleanup, before
        // restoring earlier installations or releasing any resources.
        for (const auto& write : delayed)
            write.target.put(write.position, write.source);
        delayed.clear();
        while (!live.empty()) live.pop_back();
    }
    void defer_word(Location target, Measure position, const std::uint64_t& source) {
        delayed.push_front({target, position, source});
    }
    void install(void *&slot, Resource value) {
        live.emplace_back(std::in_place_type<Installation>, slot, std::move(value));
    }
    template<class Fields> const Location *hold(const Fields& fields) {
        return std::get<Slots>(live.emplace_back(std::in_place_type<Slots>,
                                                fields.begin(), fields.end())).data();
    }
    void supply(BoolReturn& slot, bool answer) {
        live.emplace_back(std::in_place_type<ExitInstallation>, slot, BoolReturn{this, answer});
    }
    void borrow(const Location *&slot, const Location *source) {
        live.emplace_back(std::in_place_type<ViewInstallation>, slot, source);
    }
    void publish(Location *&slot, Location ready) {
        live.emplace_back(std::in_place_type<BitsInstallation>, slot, ready);
    }
    template<class T> T& keep(T value) {
        return std::get<T>(live.emplace_back(std::in_place_type<T>, std::move(value)));
    }
};

// A synchronous supplier remains on the stack through nested calls.
struct VoidReturn { const Activation *target; };

inline Location installed(const Location *slot) {
    if (!slot) throw BoundaryFailure{};
    return *slot;
}

inline void *current(void *slot) {
    if (!slot) throw BoundaryFailure{};
    return slot;
}
