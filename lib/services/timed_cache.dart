class TimedCache<T> {
  final Duration lifetime;
  final Map<String, _TimedCacheEntry<T>> _entries = {};
  final Map<String, Future<T>> _pending = {};
  final Map<String, int> _generations = {};

  TimedCache(this.lifetime);

  Future<T> get(
    String key,
    Future<T> Function() load, {
    bool forceRefresh = false,
  }) {
    final now = DateTime.now();
    final cached = _entries[key];
    if (!forceRefresh && cached != null && cached.expiresAt.isAfter(now)) {
      return Future.value(cached.value);
    }

    if (!forceRefresh) {
      final pending = _pending[key];
      if (pending != null) return pending;
    }

    final generation = (_generations[key] ?? 0) + 1;
    _generations[key] = generation;
    final request = load().then((value) {
      if (_generations[key] == generation) {
        _entries[key] = _TimedCacheEntry(value, DateTime.now().add(lifetime));
      }
      return value;
    });
    _pending[key] = request;
    void removePending() {
      if (identical(_pending[key], request)) _pending.remove(key);
    }

    request.then<void>(
      (_) => removePending(),
      onError: (_, _) => removePending(),
    );
    return request;
  }

  void invalidateWhere(bool Function(String key) matches) {
    final keys = {..._entries.keys, ..._pending.keys}.where(matches).toList();
    for (final key in keys) {
      _generations[key] = (_generations[key] ?? 0) + 1;
      _entries.remove(key);
      _pending.remove(key);
    }
  }

  void clear() {
    for (final key in {..._entries.keys, ..._pending.keys}) {
      _generations[key] = (_generations[key] ?? 0) + 1;
    }
    _entries.clear();
    _pending.clear();
  }
}

class _TimedCacheEntry<T> {
  final T value;
  final DateTime expiresAt;

  const _TimedCacheEntry(this.value, this.expiresAt);
}
