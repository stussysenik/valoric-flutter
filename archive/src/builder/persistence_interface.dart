// Persistence interface for project storage.
//
// The persistence layer works with raw JSON strings — it knows nothing about
// the Project model. ProjectStore owns serialization. This avoids a circular
// dependency and keeps the seam isolated.

/// Abstract persistence interface for project storage.
abstract class Persistence {
  /// Loads the raw JSON string, or null if none saved.
  String? loadProjects();

  /// Saves the raw JSON string.
  void saveProjects(String json);

  /// Clears all saved projects.
  void clear();
}
