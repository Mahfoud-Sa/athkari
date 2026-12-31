import 'package:athkari/app/features/hadeethenc/domain/repository/hadeethenc_repository.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_state.dart';
import 'package:bloc/bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cubit managing HadeethEnc categories, paginated hadiths, details, and language.
class HadeethEncCubit extends Cubit<HadeethEncState> {
  static const String _languagePrefKey = 'hadeethenc_language';
  final HadeethEncRepository _repository;

  HadeethEncCubit(this._repository) : super(const HadeethEncState());

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_languagePrefKey) ?? 'ar';
    emit(state.copyWith(selectedLanguage: savedLang, clearError: true));
    await Future.wait([
      loadLanguages(),
      loadCategories(),
    ]);
  }

  Future<void> loadLanguages({bool forceRefresh = false}) async {
    try {
      final languages =
          await _repository.getLanguages(forceRefresh: forceRefresh);
      emit(state.copyWith(languages: languages, clearError: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> changeLanguage(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languagePrefKey, languageCode);
    emit(state.copyWith(
      selectedLanguage: languageCode,
      hadeeths: const [],
      currentPage: 1,
      lastPage: 1,
      totalItems: 0,
      clearError: true,
    ));
    await loadCategories(forceRefresh: true);
    if (state.selectedCategoryId != null) {
      await loadHadeethsByCategory(state.selectedCategoryId!, page: 1);
    }
  }

  Future<void> loadCategories({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoadingCategories: true, clearError: true));
    try {
      final categories = await _repository.getAllCategories(
        language: state.selectedLanguage,
        forceRefresh: forceRefresh,
      );
      emit(state.copyWith(
        allCategories: categories,
        isLoadingCategories: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingCategories: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> loadHadeethsByCategory(
    String categoryId, {
    int page = 1,
    int perPage = 20,
    bool forceRefresh = false,
  }) async {
    emit(state.copyWith(
      selectedCategoryId: categoryId,
      isLoadingHadeeths: true,
      clearError: true,
    ));
    try {
      final result = await _repository.getHadeethsByCategory(
        categoryId: categoryId,
        language: state.selectedLanguage,
        page: page,
        perPage: perPage,
        forceRefresh: forceRefresh,
      );
      final updatedList = page == 1
          ? result.items
          : [...state.hadeeths, ...result.items];

      emit(state.copyWith(
        hadeeths: updatedList,
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        totalItems: result.totalItems,
        isLoadingHadeeths: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingHadeeths: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> loadHadeethDetail(
    String id, {
    bool forceRefresh = false,
  }) async {
    emit(state.copyWith(isLoadingDetail: true, clearError: true));
    try {
      final detail = await _repository.getHadeethDetail(
        id: id,
        language: state.selectedLanguage,
        forceRefresh: forceRefresh,
      );
      emit(state.copyWith(
        selectedHadeeth: detail,
        isLoadingDetail: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingDetail: false,
        errorMessage: e.toString(),
      ));
    }
  }
}
