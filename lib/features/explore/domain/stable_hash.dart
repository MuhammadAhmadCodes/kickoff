/// 32-bit FNV-1a hash. Unlike `String.hashCode` it is guaranteed to give the
/// same number on every run and every platform, so seeded demo data (squads,
/// standings) never changes between launches.
int stableHash(String text) {
  var h = 0x811C9DC5;
  for (final unit in text.codeUnits) {
    h ^= unit;
    // h * 0x01000193 written so no intermediate exceeds 2^53 (safe on web too).
    h = (((h & 0xFF) * 0x1000000) + h * 0x193) & 0xFFFFFFFF;
  }
  return h;
}

/// Small deterministic random generator (xorshift32) seeded from text.
class SeededRandom {
  SeededRandom(String seed) : _state = _nonZero(stableHash(seed));

  int _state;

  static int _nonZero(int v) => v == 0 ? 0x9E3779B9 : v;

  int _next() {
    var x = _state;
    x ^= (x & 0x7FFFF) * 0x2000; // x << 13, kept to 32 bits
    x ^= x >> 17;
    x ^= (x & 0x7FFFFFF) * 0x20; // x << 5, kept to 32 bits
    _state = x & 0xFFFFFFFF;
    return _state;
  }

  /// Integer in `[0, max)`.
  int nextInt(int max) => _next() % max;

  /// Double in `[0, 1)`.
  double nextDouble() => _next() / 4294967296.0;

  /// Double in `[min, max)`.
  double range(double min, double max) => min + (max - min) * nextDouble();
}
