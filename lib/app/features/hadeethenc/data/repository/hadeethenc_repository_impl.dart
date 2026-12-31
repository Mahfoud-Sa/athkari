import 'package:athkari/app/core/services/app_database_services.dart';
import 'package:athkari/app/features/hadeethenc/data/datasources/hadeethenc_remote_datasource.dart';
import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:athkari/app/features/hadeethenc/domain/repository/hadeethenc_repository.dart';

/// Cache-first + remote-sync repository for HadeethEnc.
class HadeethEncRepositoryImpl implements HadeethEncRepository {
  final HadeethEncRemoteDataSource _remoteDataSource;
  final AppDataBaseServices _databaseServices;

  HadeethEncRepositoryImpl(this._remoteDataSource, this._databaseServices);

  @override
  Future<List<HadeethLanguageEntity>> getLanguages({
    bool forceRefresh = false,
  }) async {
    await _databaseServices.db;
    final dao = _databaseServices.hadeethEncDao;

    if (!forceRefresh) {
      final cached = await dao.getLanguages();
      if (cached.isNotEmpty) return cached;
    }

    try {
      final remote = await _remoteDataSource.fetchLanguages();
      await dao.saveLanguages(remote);
      return remote;
    } catch (e) {
      final cached = await dao.getLanguages();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  @override
  Future<List<HadeethCategoryEntity>> getRootCategories({
    required String language,
    bool forceRefresh = false,
  }) async {
    await _databaseServices.db;
    final dao = _databaseServices.hadeethEncDao;

    if (!forceRefresh) {
      final cached = await dao.getCategories(language, rootsOnly: true);
      if (cached.isNotEmpty) return cached;
    }

    try {
      final remote = await _remoteDataSource.fetchRootCategories(language);
      await dao.saveCategories(language, remote);
      return remote;
    } catch (e) {
      final cached = await dao.getCategories(language, rootsOnly: true);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  @override
  Future<List<HadeethCategoryEntity>> getAllCategories({
    required String language,
    bool forceRefresh = false,
  }) async {
    await _databaseServices.db;
    final dao = _databaseServices.hadeethEncDao;

    if (!forceRefresh) {
      final cached = await dao.getCategories(language);
      // Root categories alone are 7; full tree has hundreds of entries.
      if (cached.length > 10) return cached;
    }

    try {
      final remote = await _remoteDataSource.fetchAllCategories(language);
      await dao.saveCategories(language, remote);
      return remote;
    } catch (e) {
      final cached = await dao.getCategories(language);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  @override
  Future<HadeethListResult> getHadeethsByCategory({
    required String categoryId,
    required String language,
    int page = 1,
    int perPage = 20,
    bool forceRefresh = false,
  }) async {
    await _databaseServices.db;
    final dao = _databaseServices.hadeethEncDao;

    if (!forceRefresh) {
      final cachedPage = await dao.getCachedCategoryHadeeths(
        categoryId: categoryId,
        language: language,
        page: page,
      );
      if (cachedPage.isNotEmpty) {
        return HadeethListResult(
          items: cachedPage,
          currentPage: page,
          lastPage: page + 1,
          totalItems: cachedPage.length,
          perPage: perPage,
        );
      }
    }

    try {
      final remote = await _remoteDataSource.fetchHadeethsByCategory(
        language: language,
        categoryId: categoryId,
        page: page,
        perPage: perPage,
      );
      await dao.saveCategoryHadeethPage(
        categoryId: categoryId,
        language: language,
        page: page,
        items: remote.items,
      );
      return remote;
    } catch (e) {
      final cached = await dao.getCachedCategoryHadeeths(
        categoryId: categoryId,
        language: language,
        page: page,
      );
      if (cached.isNotEmpty) {
        return HadeethListResult(
          items: cached,
          currentPage: page,
          lastPage: page,
          totalItems: cached.length,
          perPage: perPage,
        );
      }
      rethrow;
    }
  }

  @override
  Future<HadeethEntity> getHadeethDetail({
    required String id,
    required String language,
    bool forceRefresh = false,
  }) async {
    await _databaseServices.db;
    final dao = _databaseServices.hadeethEncDao;

    if (!forceRefresh) {
      final cached = await dao.getHadeethDetail(id: id, language: language);
      if (cached != null) return cached;
    }

    final remote = await _remoteDataSource.fetchHadeethDetail(
      language: language,
      id: id,
    );
    await dao.saveHadeethDetail(remote);
    return remote;
  }
}
