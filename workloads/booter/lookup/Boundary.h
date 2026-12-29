/* Private projection of the fields used by this closed set of bodies.
   Inputs are immutable and already acquired. No allocations during lookup. */
#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { uint64_t size; } Bytes;
typedef struct { uint64_t size; const uint64_t *starts; } Lines;
typedef struct { const Bytes *source; const Lines *lines; } Revision;
typedef struct { const Revision *revision; } Provider;
typedef struct { uint64_t line, byte_column; } Point;
typedef struct { uint64_t line, byte_column; } Coordinates;
void lookup(const Provider *, uint64_t, uint64_t, Point *, Point *);
