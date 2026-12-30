// Definitions for the single launch translation unit.
extern "C" const unsigned char *input_bytes(NativeInput input) {
    const auto *owner = static_cast<const Backing *>(input.owner);
    if (!owner) abort();
    try { return owner->range(input.offset, input.size); }
    catch (const RegionFailure&) { abort(); }
}

extern "C" unsigned char *output_bytes(NativeOutput output) {
    auto *owner = static_cast<Backing *>(output.owner);
    if (!owner) abort();
    try { return owner->writable(output.offset, output.size); }
    catch (const RegionFailure&) { abort(); }
}
