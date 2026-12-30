#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <string_view>
#include <algorithm>

// Private graphs retain offsets through reserve. Only immediate accesses
// and the bounded native call resolve the current backing base.
struct RegionFailure {};
enum class Edges { Narrow, Wide };

struct Measure {
    std::uint64_t narrow, wide;
};

class Backing {
    std::unique_ptr<std::byte[]> base;
    std::uint64_t used = 0, capacity = 0;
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
        return reserve(count * stride, stride);
    }

    // The stored size counts elements. Bounds on the byte extent
    // precede multiplication, including for a narrow graph.
    std::uint64_t allocate_array(std::uint64_t count, std::uint64_t width) {
        if (!width || count > (limit - sizeof count) / width) throw RegionFailure{};
        const auto start = reserve(sizeof count + count * width, alignof(std::uint64_t));
        std::memcpy(base.get() + start, &count, sizeof count);
        return start;
    }

    template<class Element>
    std::uint64_t allocate(std::uint64_t count, Element fill) {
        const auto start = allocate_array(count, sizeof(Element));
        if constexpr (sizeof(Element) == 1) {
            std::memset(base.get() + start + sizeof count, fill, count);
        } else {
            for (std::uint64_t i = 0; i < count; ++i)
                std::memcpy(base.get() + start + sizeof count + i * sizeof(Element), &fill, sizeof fill);
        }
        return start;
    }

    std::uint64_t length(std::uint64_t start, std::uint64_t width) const {
        std::uint64_t count;
        if (!start || start % alignof(std::uint64_t)) throw RegionFailure{};
        std::memcpy(&count, range(start, sizeof count), sizeof count);
        if (!width || count > (used - start - sizeof count) / width) throw RegionFailure{};
        return count;
    }

    const unsigned char *range(std::uint64_t start, std::uint64_t size) const {
        check_range(start, size);
        return reinterpret_cast<const unsigned char *>(base.get() + start);
    }

    unsigned char *writable(std::uint64_t start, std::uint64_t size) {
        check_range(start, size);
        return reinterpret_cast<unsigned char *>(base.get() + start);
    }

    std::uint64_t read(std::uint64_t offset) const {
        return stride == 4 ? load<std::uint32_t>(offset) : load<std::uint64_t>(offset);
    }

    std::uint64_t width() const { return stride; }

    std::uint64_t select(Measure m) const { return stride == 4 ? m.narrow : m.wide; }
    std::uint64_t product(Measure size, Measure alignment) {
        return reserve(select(size), select(alignment));
    }

private:
    friend class Region;
    friend struct Location;
    void write(std::uint64_t offset, std::uint64_t target) {
        // The alignment and width of the stored offset apply to its slot.
        // A non-null target starts at a positive, representable allocation
        // offset. Its own layout was checked when reserving that object.
        if (target) check_range(target, 1);
        if (stride == 4) store<std::uint32_t>(offset, target);
        else store<std::uint64_t>(offset, target);
    }

    void check_range(std::uint64_t start, std::uint64_t size) const {
        if (start < 8 || start > used || size > used - start) throw RegionFailure{};
    }
    std::uint64_t reserve(std::uint64_t bytes, std::uint64_t alignment) {
        const auto padding = (alignment - used % alignment) % alignment;
        if (padding > limit - used) throw RegionFailure{};
        const auto start = used + padding;
        if (!bytes || bytes > limit - start) throw RegionFailure{};
        grow(start + bytes);
        // The byte-array allocation already supports these fundamental
        // alignments. Record the strongest requirement actually placed.
        base[5] = std::max(base[5], static_cast<std::byte>(alignment));
        return start;
    }
    void grow(std::uint64_t end) {
        if (end > capacity) {
            const auto room = capacity > limit / 2 ? limit : 2 * capacity;
            const auto extent = std::max(room, end);
            auto next = std::make_unique_for_overwrite<std::byte[]>(extent);
            if (used) std::memcpy(next.get(), base.get(), used);
            base = std::move(next);
            capacity = extent;
        }
        used = end;
    }
    void check_slot(std::uint64_t offset) const {
        if (offset < 8 || offset % stride || offset > used || stride > used - offset)
            throw RegionFailure{};
    }
    template<class Edge> Edge load(std::uint64_t offset) const {
        check_slot(offset);
        Edge edge;
        std::memcpy(&edge, base.get() + offset, sizeof edge);
        return edge;
    }
    template<class Edge> void store(std::uint64_t offset, std::uint64_t value) {
        check_slot(offset);
        const auto edge = static_cast<Edge>(value);
        std::memcpy(base.get() + offset, &edge, sizeof edge);
    }
};

// Only offsets survive a call. Slot offsets are chosen using this
// backing's link format even for scalar members of mixed records.
struct Location {
    Backing& owner;
    std::uint64_t offset;

    std::uint64_t slot(Measure position) const {
        auto delta = owner.select(position);
        if (!offset || delta > UINT64_MAX - offset) throw RegionFailure{};
        return offset + delta;
    }
    Location part(Measure position) const {
        return {owner, slot(position)};
    }
    Location link(Measure position) const {
        return {owner, owner.read(slot(position))};
    }
    template<class Target> void set_link(Measure position, Target target) const {
        if (&owner != &target.owner) throw RegionFailure{};
        owner.write(slot(position), target.offset);
    }
    template<class Target> void rebind(Target target) {
        if (&owner != &target.owner) throw RegionFailure{};
        offset = target.offset;
    }
    template<class T> T get(Measure position) const {
        T value;
        std::memcpy(&value, owner.range(slot(position), sizeof value), sizeof value);
        return value;
    }
    template<class T> void put(Measure position, T value) const {
        std::memcpy(owner.writable(slot(position), sizeof value), &value, sizeof value);
    }
};

// This descriptor lives outside the payload. Null has offset zero.
// Even an empty present array has its own aligned UInt64 length.
template<class Element>
struct RegionalArray {
    Backing& owner;
    std::uint64_t offset;

    std::uint64_t size() const { return owner.length(offset, sizeof(Element)); }
    std::uint64_t slot(std::uint64_t i) const {
        if (i >= size()) throw RegionFailure{};
        return offset + sizeof(std::uint64_t) + i * sizeof(Element);
    }
    void store(std::uint64_t i, Element value) {
        std::memcpy(owner.writable(slot(i), sizeof value), &value, sizeof value);
    }
    Element at(std::uint64_t i) const {
        Element value;
        std::memcpy(&value, owner.range(slot(i), sizeof value), sizeof value);
        return value;
    }
};

// The layout is resolved in the consuming world. A row remains a
// location, including while an assignment evaluates its right operand.
struct RegionalRecords {
    Backing& owner;
    std::uint64_t offset;

    std::uint64_t size() const { return owner.length(offset, 1); }
    Location at(std::uint64_t i, Measure extent) const {
        const auto width = owner.select(extent);
        if (i >= owner.length(offset, width)) throw RegionFailure{};
        return {owner, offset + sizeof(std::uint64_t) + i * width};
    }
};

using RegionalBytes = RegionalArray<std::uint8_t>;
using RegionalWords = RegionalArray<std::uint64_t>;

// Inspect one scalar in [first, limit). The destination is a lexical
// Rune slot. Publish it only after checking the entire byte sequence.
inline std::uint64_t try_decode(std::uint32_t& dest, std::uint64_t first,
                                std::uint64_t limit, RegionalBytes source) {
    if (first > limit || limit > source.size()) throw RegionFailure{};
    if (first == limit) return 0;
    const auto lead = source.at(first);
    std::uint32_t point, width;
    if (lead < 0x80) { width = 1; point = lead; }
    else if (lead >= 0xc2 && lead <= 0xdf) { width = 2; point = lead & 31; }
    else if (lead >= 0xe0 && lead <= 0xef) { width = 3; point = lead & 15; }
    else if (lead >= 0xf0 && lead <= 0xf4) { width = 4; point = lead & 7; }
    else return 0;
    if (width > limit - first) return 0;
    for (std::uint32_t i = 1; i < width; ++i) {
        const auto next = source.at(first + i);
        if ((next & 0xc0) != 0x80) return 0;
        point = (point << 6) | (next & 63);
    }
    if ((width == 3 && point < 0x800) || (width == 4 && point < 0x10000) ||
        (point >= 0xd800 && point <= 0xdfff) || point > 0x10ffff) return 0;
    dest = point;
    return width;
}

// Input text is immutable and valid UTF-8. An empty slice still needs
// a scalar boundary. The input outlives the immediate text consumer.
inline std::string_view text_slice(std::string_view text, std::uint64_t first, std::uint64_t past) {
    auto boundary = [&](std::uint64_t pos) {
        return pos == text.size() || (static_cast<unsigned char>(text[pos]) & 0xc0) != 0x80;
    };
    if (first > past || past > text.size() || !boundary(first) || !boundary(past)) throw RegionFailure{};
    return text.substr(first, past - first);
}

// Validate the whole span before appending so a malformed suffix leaves
// the builder unchanged.
inline bool append_bytes(std::string& out, RegionalBytes source,
                         std::uint64_t first, std::uint64_t past) {
    if (first > past || past > source.size()) return false;
    if (first == past) return true;
    for (auto pos = first; pos < past;) {
        std::uint32_t point;
        const auto width = try_decode(point, pos, past, source);
        if (!width) return false;
        pos += width;
    }
    const auto count = past - first;
    out.append(reinterpret_cast<const char*>(source.owner.range(source.slot(first), count)), count);
    return true;
}

template<class Array>
inline Array array_target(Location target) {
    if (!target.offset) throw RegionFailure{};
    return {target.owner, target.offset};
}

class Region {
    Backing storage;
    const std::uint64_t roots;
    const std::uint64_t count;

    std::uint64_t slot(std::uint64_t i) const {
        if (i >= count) throw RegionFailure{};
        return roots + i * storage.width();
    }

public:
    Region(Edges edges, std::uint64_t n)
        : storage(edges), roots(storage.allocate_edges(n)), count(n) {
        for (std::uint64_t i = 0; i < n; ++i) storage.write(slot(i), 0);
    }

    Backing& backing() { return storage; }

    void install(std::uint64_t i, Location target) {
        if (&target.owner != &storage || !target.offset || storage.read(slot(i)))
            throw RegionFailure{};
        storage.write(slot(i), target.offset);
    }

    Location root(std::uint64_t i) {
        auto target = storage.read(slot(i));
        if (!target) throw RegionFailure{};
        return {storage, target};
    }
};

inline std::unique_ptr<Region> make_region(std::uint64_t bits, std::uint64_t count) {
    switch (bits) {
        case 32: return std::make_unique<Region>(Edges::Narrow, count);
        case 64: return std::make_unique<Region>(Edges::Wide, count);
        default: throw RegionFailure{};
    }
}
