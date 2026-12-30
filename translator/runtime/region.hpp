#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <initializer_list>
#include <memory>

// Private, mutable graph with one root and homogeneous offset fields.
// All current payloads align like the selected unsigned offset type.
struct RegionFailure {};
enum class Edges { Narrow, Wide };

class Backing {
    std::unique_ptr<std::byte[]> base;
    std::uint64_t used = 0;
    const std::uint64_t limit;
    const std::uint64_t stride;

public:
    explicit Backing(Edges edges)
        : limit(edges == Edges::Narrow ? (1ULL << 32) : UINT64_MAX),
          stride(edges == Edges::Narrow ? 4 : 8) {
        const unsigned char header[8] = {'C','o','D',1,
            static_cast<unsigned char>(stride * 8),
            static_cast<unsigned char>(stride),0,0};
        grow(sizeof header);
        std::memcpy(base.get(), header, sizeof header);
    }

    Backing(const Backing&) = delete;
    Backing& operator=(const Backing&) = delete;

    // Count and exclusive end stay wide even at the last 32-bit slot.
    std::uint64_t allocate_edges(std::uint64_t count) {
        if (!count || count > (limit - used) / stride) throw RegionFailure{};
        auto first = used;
        grow(first + count * stride);
        return first;
    }

    std::uint64_t read(std::uint64_t offset) const {
        return stride == 4 ? load<std::uint32_t>(offset) : load<std::uint64_t>(offset);
    }

    std::uint64_t width() const { return stride; }

private:
    friend class Region;
    void write(std::uint64_t offset, std::uint64_t target) {
        if (target) check(target);
        if (stride == 4) store<std::uint32_t>(offset, target);
        else store<std::uint64_t>(offset, target);
    }

    void grow(std::uint64_t end) {
        auto next = std::make_unique_for_overwrite<std::byte[]>(end);
        if (used) std::memcpy(next.get(), base.get(), used);
        base = std::move(next);
        used = end;
    }
    void check(std::uint64_t offset) const {
        if (offset < 8 || offset % stride || offset > used || stride > used - offset)
            throw RegionFailure{};
    }
    template<class Edge> Edge load(std::uint64_t offset) const {
        check(offset);
        Edge edge;
        std::memcpy(&edge, base.get() + offset, sizeof edge);
        return edge;
    }
    template<class Edge> void store(std::uint64_t offset, std::uint64_t value) {
        check(offset);
        const auto edge = static_cast<Edge>(value);
        std::memcpy(base.get() + offset, &edge, sizeof edge);
    }
};

struct Location {
    Backing& owner;
    std::uint64_t offset;
};

class Region {
    Backing storage;
    const std::uint64_t root_slot;

public:
    Region(Edges edges, std::initializer_list<std::size_t> writes)
        : storage(edges), root_slot(storage.allocate_edges(1)) {
        const auto record = storage.allocate_edges(writes.size());
        for (auto index : writes) {
            if (index >= writes.size()) throw RegionFailure{};
            storage.write(record + index * storage.width(), 0);
        }
        storage.write(root_slot, record);
    }

    Location root() {
        auto target = storage.read(root_slot);
        if (!target) throw RegionFailure{};
        return {storage, target};
    }
};

inline std::unique_ptr<Region> make_region(std::uint64_t bits, std::initializer_list<std::size_t> writes) {
    switch (bits) {
        case 32: return std::make_unique<Region>(Edges::Narrow, writes);
        case 64: return std::make_unique<Region>(Edges::Wide, writes);
        default: throw RegionFailure{};
    }
}
