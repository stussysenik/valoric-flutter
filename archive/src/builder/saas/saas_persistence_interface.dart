// Persistence interface for the B2B SaaS layer.
//
// Works with raw JSON strings — it knows nothing about the SaaS models.
// [SaasWorkspaceStore] owns serialization. This avoids a circular dependency and
// keeps the seam isolated (swap backends here without touching the store).

/// Abstract persistence interface for the SaaS layer.
abstract class SaasPersistence {
  /// Loads the raw JSON string, or null if none saved.
  String? load();

  /// Saves the raw JSON string.
  void save(String json);

  /// Clears all saved SaaS state.
  void clear();
}
