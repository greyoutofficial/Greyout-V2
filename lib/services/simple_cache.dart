import 'dart:collection';

/// Bounded LRU cache with time-to-live (TTL) expiration.
class SimpleCache<T> {
  final Duration _ttl;
  final int _maxEntries;
  final LinkedHashMap<String, _CacheEntry<T>> _store = LinkedHashMap();

  SimpleCache({
    Duration ttl = const Duration(minutes: 5),
    int maxEntries = 200,
  })  : _ttl = ttl,
        _maxEntries = maxEntries;

  T? get(String key) {
    final entry = _store[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.time) > _ttl) {
      _store.remove(key);
      return null;
    }
    // Refresh access order (LRU)
    _store.remove(key);
    _store[key] = entry;
    return entry.value;
  }

  void set(String key, T value) {
    // If key already exists, remove first to refresh insertion order
    _store.remove(key);
    // Evict oldest entries if capacity is reached
    while (_store.length >= _maxEntries) {
      _store.remove(_store.keys.first);
    }
    _store[key] = _CacheEntry(value, DateTime.now());
  }

  void invalidate(String key) => _store.remove(key);

  void invalidateAll() => _store.clear();

  int get length => _store.length;

  bool containsValidKey(String key) => get(key) != null;
}

class _CacheEntry<T> {
  final T value;
  final DateTime time;
  _CacheEntry(this.value, this.time);
}
