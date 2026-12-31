import 'dart:convert';
import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Local SQLite cache DAO for HadeethEnc languages, categories, and hadiths.
class HadeethEncDao {
  final Database database;

  HadeethEncDao(this.database);

  Future<List<HadeethLanguageEntity>> getLanguages() async {
    final rows = await database.query('HadeethLanguages');
    return rows
        .map((row) => HadeethLanguageEntity(
              code: row['code']?.toString() ?? '',
              nativeName: row['native']?.toString() ?? '',
            ))
        .toList();
  }

  Future<void> saveLanguages(List<HadeethLanguageEntity> languages) async {
    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final lang in languages) {
        batch.insert(
          'HadeethLanguages',
          {'code': lang.code, 'native': lang.nativeName},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<HadeethCategoryEntity>> getCategories(
    String language, {
    bool rootsOnly = false,
  }) async {
    final rows = await database.query(
      'HadeethCategories',
      where: rootsOnly
          ? 'language = ? AND (parent_id IS NULL OR parent_id = "")'
          : 'language = ?',
      whereArgs: [language],
    );
    return rows
        .map((row) => HadeethCategoryEntity(
              id: row['id']?.toString() ?? '',
              title: row['title']?.toString() ?? '',
              hadeethsCount: (row['hadeeths_count'] as int?) ?? 0,
              parentId: row['parent_id']?.toString(),
            ))
        .toList();
  }

  Future<void> saveCategories(
    String language,
    List<HadeethCategoryEntity> categories,
  ) async {
    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final cat in categories) {
        batch.insert(
          'HadeethCategories',
          {
            'id': cat.id,
            'language': language,
            'title': cat.title,
            'hadeeths_count': cat.hadeethsCount,
            'parent_id': cat.parentId,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveCategoryHadeethPage({
    required String categoryId,
    required String language,
    required int page,
    required List<HadeethEntity> items,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((txn) async {
      for (final item in items) {
        await txn.insert(
          'HadeethCategoryItems',
          {
            'category_id': categoryId,
            'language': language,
            'hadeeth_id': item.id,
            'page': page,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        // Preserve already-cached full details when updating summary entries.
        final existing = await txn.query(
          'HadeethItems',
          columns: ['is_full'],
          where: 'id = ? AND language = ?',
          whereArgs: [item.id, language],
          limit: 1,
        );
        final alreadyFull =
            existing.isNotEmpty && ((existing.first['is_full'] as int?) == 1);
        if (!alreadyFull) {
          await txn.insert(
            'HadeethItems',
            {
              'id': item.id,
              'language': language,
              'title': item.title,
              'translations_json': jsonEncode(item.translations),
              'is_full': 0,
              'updated_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<List<HadeethEntity>> getCachedCategoryHadeeths({
    required String categoryId,
    required String language,
    int? page,
  }) async {
    final whereClause = page != null
        ? 'ci.category_id = ? AND ci.language = ? AND ci.page = ?'
        : 'ci.category_id = ? AND ci.language = ?';
    final args = page != null
        ? [categoryId, language, page]
        : [categoryId, language];

    final rows = await database.rawQuery('''
      SELECT hi.*
      FROM HadeethCategoryItems ci
      INNER JOIN HadeethItems hi
        ON ci.hadeeth_id = hi.id AND ci.language = hi.language
      WHERE $whereClause
    ''', args);

    return rows.map(_mapRowToEntity).toList();
  }

  Future<HadeethEntity?> getHadeethDetail({
    required String id,
    required String language,
  }) async {
    final rows = await database.query(
      'HadeethItems',
      where: 'id = ? AND language = ? AND is_full = 1',
      whereArgs: [id, language],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapRowToEntity(rows.first);
  }

  Future<void> saveHadeethDetail(HadeethEntity entity) async {
    await database.insert(
      'HadeethItems',
      {
        'id': entity.id,
        'language': entity.language,
        'title': entity.title,
        'hadeeth': entity.hadeeth,
        'hadeeth_ar': entity.hadeethAr,
        'attribution': entity.attribution,
        'grade': entity.grade,
        'explanation': entity.explanation,
        'hints_json': jsonEncode(entity.hints),
        'words_meanings_json': jsonEncode(
          entity.wordsMeanings
              .map((w) => {'word': w.word, 'meaning': w.meaning})
              .toList(),
        ),
        'reference': entity.reference,
        'categories_json': jsonEncode(entity.categories),
        'translations_json': jsonEncode(entity.translations),
        'is_full': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  HadeethEntity _mapRowToEntity(Map<String, dynamic> row) {
    final rawWords = _decodeList(row['words_meanings_json']?.toString());
    final words = rawWords.map((entry) {
      if (entry is Map<String, dynamic>) {
        return WordMeaningEntity(
          word: entry['word']?.toString() ?? '',
          meaning: entry['meaning']?.toString() ?? '',
        );
      }
      return WordMeaningEntity(word: entry.toString(), meaning: '');
    }).toList();

    return HadeethEntity(
      id: row['id']?.toString() ?? '',
      language: row['language']?.toString() ?? 'ar',
      title: row['title']?.toString() ?? '',
      hadeeth: row['hadeeth']?.toString(),
      hadeethAr: row['hadeeth_ar']?.toString(),
      attribution: row['attribution']?.toString(),
      grade: row['grade']?.toString(),
      explanation: row['explanation']?.toString(),
      hints: _decodeStringList(row['hints_json']?.toString()),
      wordsMeanings: words,
      reference: row['reference']?.toString(),
      categories: _decodeStringList(row['categories_json']?.toString()),
      translations: _decodeStringList(row['translations_json']?.toString()),
      isFull: (row['is_full'] as int?) == 1,
    );
  }

  List<dynamic> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded : const [];
    } catch (_) {
      return const [];
    }
  }

  List<String> _decodeStringList(String? raw) {
    return _decodeList(raw).map((e) => e.toString()).toList();
  }
}
