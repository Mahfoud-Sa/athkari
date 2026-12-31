import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';

/// Repository contract for fetching and caching HadeethEnc data.
abstract class HadeethEncRepository {
  Future<List<HadeethLanguageEntity>> getLanguages({
    bool forceRefresh = false,
  });

  Future<List<HadeethCategoryEntity>> getRootCategories({
    required String language,
    bool forceRefresh = false,
  });

  Future<List<HadeethCategoryEntity>> getAllCategories({
    required String language,
    bool forceRefresh = false,
  });

  Future<HadeethListResult> getHadeethsByCategory({
    required String categoryId,
    required String language,
    int page = 1,
    int perPage = 20,
    bool forceRefresh = false,
  });

  Future<HadeethEntity> getHadeethDetail({
    required String id,
    required String language,
    bool forceRefresh = false,
  });
}
