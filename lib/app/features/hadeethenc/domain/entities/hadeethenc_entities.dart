import 'package:equatable/equatable.dart';

/// Represents a supported language from HadeethEnc.
class HadeethLanguageEntity extends Equatable {
  final String code;
  final String nativeName;

  const HadeethLanguageEntity({
    required this.code,
    required this.nativeName,
  });

  @override
  List<Object?> get props => [code, nativeName];
}

/// Represents a category or subcategory in HadeethEnc.
class HadeethCategoryEntity extends Equatable {
  final String id;
  final String title;
  final int hadeethsCount;
  final String? parentId;

  const HadeethCategoryEntity({
    required this.id,
    required this.title,
    required this.hadeethsCount,
    this.parentId,
  });

  bool get isRoot => parentId == null || parentId!.isEmpty;

  @override
  List<Object?> get props => [id, title, hadeethsCount, parentId];
}

/// Represents a single word-meaning pair from HadeethEnc.
class WordMeaningEntity extends Equatable {
  final String word;
  final String meaning;

  const WordMeaningEntity({
    required this.word,
    required this.meaning,
  });

  @override
  List<Object?> get props => [word, meaning];
}

/// Represents a hadith item (summary or full detail) from HadeethEnc.
class HadeethEntity extends Equatable {
  final String id;
  final String language;
  final String title;
  final String? hadeeth;
  final String? hadeethAr;
  final String? attribution;
  final String? grade;
  final String? explanation;
  final List<String> hints;
  final List<WordMeaningEntity> wordsMeanings;
  final String? reference;
  final List<String> categories;
  final List<String> translations;
  final bool isFull;

  const HadeethEntity({
    required this.id,
    required this.language,
    required this.title,
    this.hadeeth,
    this.hadeethAr,
    this.attribution,
    this.grade,
    this.explanation,
    this.hints = const [],
    this.wordsMeanings = const [],
    this.reference,
    this.categories = const [],
    this.translations = const [],
    this.isFull = false,
  });

  @override
  List<Object?> get props => [
        id,
        language,
        title,
        hadeeth,
        hadeethAr,
        attribution,
        grade,
        explanation,
        hints,
        wordsMeanings,
        reference,
        categories,
        translations,
        isFull,
      ];
}

/// Paginated response wrapper for HadeethEnc category hadith lists.
class HadeethListResult extends Equatable {
  final List<HadeethEntity> items;
  final int currentPage;
  final int lastPage;
  final int totalItems;
  final int perPage;

  const HadeethListResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.totalItems,
    required this.perPage,
  });

  bool get hasMore => currentPage < lastPage;

  @override
  List<Object?> get props => [
        items,
        currentPage,
        lastPage,
        totalItems,
        perPage,
      ];
}
