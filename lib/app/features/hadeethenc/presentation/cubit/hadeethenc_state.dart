import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:equatable/equatable.dart';

class HadeethEncState extends Equatable {
  final String selectedLanguage;
  final List<HadeethLanguageEntity> languages;
  final List<HadeethCategoryEntity> allCategories;
  final String? selectedCategoryId;
  final List<HadeethEntity> hadeeths;
  final int currentPage;
  final int lastPage;
  final int totalItems;
  final HadeethEntity? selectedHadeeth;
  final bool isLoadingCategories;
  final bool isLoadingHadeeths;
  final bool isLoadingDetail;
  final String? errorMessage;

  const HadeethEncState({
    this.selectedLanguage = 'ar',
    this.languages = const [],
    this.allCategories = const [],
    this.selectedCategoryId,
    this.hadeeths = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.totalItems = 0,
    this.selectedHadeeth,
    this.isLoadingCategories = false,
    this.isLoadingHadeeths = false,
    this.isLoadingDetail = false,
    this.errorMessage,
  });

  List<HadeethCategoryEntity> get rootCategories =>
      allCategories.where((c) => c.isRoot).toList();

  List<HadeethCategoryEntity> subcategoriesOf(String parentId) =>
      allCategories.where((c) => c.parentId == parentId).toList();

  bool get hasMoreHadeeths => currentPage < lastPage;

  HadeethEncState copyWith({
    String? selectedLanguage,
    List<HadeethLanguageEntity>? languages,
    List<HadeethCategoryEntity>? allCategories,
    String? selectedCategoryId,
    List<HadeethEntity>? hadeeths,
    int? currentPage,
    int? lastPage,
    int? totalItems,
    HadeethEntity? selectedHadeeth,
    bool? isLoadingCategories,
    bool? isLoadingHadeeths,
    bool? isLoadingDetail,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HadeethEncState(
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      languages: languages ?? this.languages,
      allCategories: allCategories ?? this.allCategories,
      selectedCategoryId: selectedCategoryId ?? this.selectedCategoryId,
      hadeeths: hadeeths ?? this.hadeeths,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      totalItems: totalItems ?? this.totalItems,
      selectedHadeeth: selectedHadeeth ?? this.selectedHadeeth,
      isLoadingCategories: isLoadingCategories ?? this.isLoadingCategories,
      isLoadingHadeeths: isLoadingHadeeths ?? this.isLoadingHadeeths,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        selectedLanguage,
        languages,
        allCategories,
        selectedCategoryId,
        hadeeths,
        currentPage,
        lastPage,
        totalItems,
        selectedHadeeth,
        isLoadingCategories,
        isLoadingHadeeths,
        isLoadingDetail,
        errorMessage,
      ];
}
