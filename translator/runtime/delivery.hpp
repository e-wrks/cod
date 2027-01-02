#pragma once
#include "cod_native.h"
#include "region.hpp"
#include <memory>
#include <list>
#include <functional>
#include <variant>
#include <type_traits>
#include <initializer_list>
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

// One standard-layout object per defining symbol. The target ABI sets
// its alignment, tail padding and stride. Only this complete object
// (including presence) can be named as a copy range.
template<class T> struct Slot {
    T payload{};
    bool present{};
    T& read() {
        if (!present) throw BoundaryFailure{};
        return payload;
    }
};

// A transient projection into fixed storage. Only the inline bytes
// belong to TLS. The layout check excludes width-dependent offsets.
struct FieldsAt {
    std::byte *bytes;
    FieldsAt part(Measure at) const { return {bytes + at.narrow}; }
    template<class T> T get(Measure at) const {
        T value;
        std::memcpy(&value, bytes + at.narrow, sizeof value);
        return value;
    }
    template<class T> void put(Measure at, T value) const {
        std::memcpy(bytes + at.narrow, &value, sizeof value);
    }
};

template<std::size_t Size, std::size_t Alignment> struct alignas(Alignment) Bits {
    static_assert(Size % Alignment == 0);
    std::byte bytes[Size]{};
    FieldsAt fields() { return {bytes}; }
};

// Each range addresses fixed TLS in this thread. Pointers *in* a slot
// designate stable descriptors owned outside the saved bytes.
class Range {
    void *base;
    std::size_t size;
public:
    template<class T> Range(Slot<T>& slot) : base(&slot), size(sizeof slot) {
        static_assert(std::is_standard_layout_v<Slot<T>>);
        static_assert(std::is_trivially_copyable_v<Slot<T>>);
    }
    struct Saved {
        void *target;
        std::vector<std::byte> image;
        void restore() const noexcept { std::memcpy(target, image.data(), image.size()); }
    };
    Saved save() const {
        Saved result{base, std::vector<std::byte>(size)};
        std::memcpy(result.image.data(), base, size);
        return result;
    }
};

class Installation {
    Range::Saved previous;
public:
    template<class T> Installation(Slot<T>& slot, T value) : previous(Range(slot).save()) {
        slot = {value, true};
    }
    Installation(const Installation&) = delete;
    ~Installation() { previous.restore(); }
};

class Snapshot {
    std::vector<Range::Saved> saved;
public:
    explicit Snapshot(const std::vector<Range>& ranges) {
        for (const auto& range : ranges) saved.push_back(range.save());
    }
    void restore() const noexcept {
        for (const auto& slot : saved) slot.restore();
    }
};

template<class Function> struct Handler {
    Function method;
    std::vector<Range> ranges;
    Snapshot captured;
    Handler(Function method, std::initializer_list<Range> required)
        : method(method), ranges(required), captured(ranges) {}
};

// Prepare *all* backups before the first change. A failed allocation
// leaves the caller untouched. Nested calls save their own live image.
class Replay {
    Snapshot caller;
public:
    template<class Function> explicit Replay(const Handler<Function>& handler)
        : caller(handler.ranges) { handler.captured.restore(); }
    Replay(const Replay&) = delete;
    ~Replay() { caller.restore(); }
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

// A routine or double-brace callback with cleanup has its own activation
// on each invocation. Branches and supplied single-brace groups register
// in their enclosing full scope. A C++ block only limits the spelling
// of a local. Deferred writes use activation-owned slots for those locals.
class Activation {
    using Tree = std::unique_ptr<Region>;
    using Slots = std::vector<Location>;
    using Entry = std::variant<Installation, std::shared_ptr<const void>, Slots, Resource, Tree, std::uint64_t, bool, Location>;
    std::list<Entry> live;
    std::list<std::function<void()>> delayed;
public:
    Activation() = default;
    Activation(const Activation&) = delete;
    ~Activation() {
        // These cleanups have no escaping CoD departure. Run them
        // even during transfer, with bindings and lexical slots live.
        for (const auto& action : delayed) action();
        delayed.clear();
        while (!live.empty()) live.pop_back();
    }
    void defer(std::function<void()> action) {
        delayed.push_front(std::move(action));
    }
    template<class T> void bind(Slot<T>& slot, T value) {
        live.emplace_back(std::in_place_type<Installation>, slot, value);
    }
    void install(Slot<void *>& slot, Resource value) {
        bind(slot, keep(std::move(value)).get());
    }
    template<class Function> void install(Slot<const Handler<Function> *>& slot,
                                           Function method, std::initializer_list<Range> required) {
        auto ready = std::make_shared<const Handler<Function>>(method, required);
        live.emplace_back(std::in_place_type<std::shared_ptr<const void>>, ready);
        bind(slot, ready.get());
    }
    template<class Fields> const Location *hold(const Fields& fields) {
        return std::get<Slots>(live.emplace_back(std::in_place_type<Slots>,
                                                fields.begin(), fields.end())).data();
    }
    void supply(Slot<BoolReturn>& slot, bool answer) {
        bind(slot, BoolReturn{this, answer});
    }
    void borrow(Slot<const Location *>& slot, const Location *source) {
        bind(slot, source);
    }
    template<std::size_t N, std::size_t A>
    void publish(Slot<Bits<N,A>>& slot, Location source) {
        Bits<N,A> ready;
        std::memcpy(ready.bytes, source.owner.range(source.offset, N), N);
        bind(slot, ready);
    }
    template<class T> T& keep(T value) {
        return std::get<T>(live.emplace_back(std::in_place_type<T>, std::move(value)));
    }
};

// A synchronous supplier remains on the stack through nested calls.
struct VoidReturn { const Activation *target; };
