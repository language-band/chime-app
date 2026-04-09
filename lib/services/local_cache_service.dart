/// Generic cache interface for local storage.
abstract class LocalCacheService<T> {
  /// Retrieves a cached value by key.
  Future<T?> get(String key);

  /// Stores a value in cache.
  Future<void> set(String key, T value);

  /// Removes a cached value by key.
  Future<void> delete(String key);

  /// Clears all cached values.
  Future<void> clear();
}
