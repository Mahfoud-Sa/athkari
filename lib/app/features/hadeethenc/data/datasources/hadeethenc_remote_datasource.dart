import 'dart:convert';
import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:http/http.dart' as http;

/// Remote data source for the public HadeethEnc v1 REST API.
class HadeethEncRemoteDataSource {
  static const String _baseUrl = 'https://hadeethenc.com/api/v1';
  final http.Client _client;

  HadeethEncRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  Future<List<HadeethLanguageEntity>> fetchLanguages() async {
    final data = await _getJson('$_baseUrl/languages') as List<dynamic>;
    return data
        .map((row) => HadeethLanguageEntity(
              code: row['code']?.toString() ?? '',
              nativeName: row['native']?.toString() ?? '',
            ))
        .where((lang) => lang.code.isNotEmpty)
        .toList();
  }

  Future<List<HadeethCategoryEntity>> fetchRootCategories(
    String language,
  ) async {
    final uri = Uri.parse('$_baseUrl/categories/roots/')
        .replace(queryParameters: {'language': language});
    final data = await _getJson(uri.toString()) as List<dynamic>;
    return data.map(_parseCategory).toList();
  }

  Future<List<HadeethCategoryEntity>> fetchAllCategories(
    String language,
  ) async {
    final uri = Uri.parse('$_baseUrl/categories/list/')
        .replace(queryParameters: {'language': language});
    final data = await _getJson(uri.toString()) as List<dynamic>;
    return data.map(_parseCategory).toList();
  }

  Future<HadeethListResult> fetchHadeethsByCategory({
    required String language,
    required String categoryId,
    int page = 1,
    int perPage = 20,
  }) async {
    final uri = Uri.parse('$_baseUrl/hadeeths/list/').replace(
      queryParameters: {
        'language': language,
        'category_id': categoryId,
        'page': page.toString(),
        'per_page': perPage.toString(),
      },
    );

    final jsonMap = await _getJson(uri.toString()) as Map<String, dynamic>;
    final rawItems = (jsonMap['data'] as List<dynamic>?) ?? const [];
    final meta = (jsonMap['meta'] as Map<String, dynamic>?) ?? const {};

    final items = rawItems.map((item) {
      final map = item as Map<String, dynamic>;
      return HadeethEntity(
        id: map['id']?.toString() ?? '',
        language: language,
        title: map['title']?.toString() ?? '',
        translations: _toStringList(map['translations']),
        isFull: false,
      );
    }).toList();

    return HadeethListResult(
      items: items,
      currentPage: _toInt(meta['current_page'], fallback: page),
      lastPage: _toInt(meta['last_page'], fallback: page),
      totalItems: _toInt(meta['total_items'], fallback: items.length),
      perPage: _toInt(meta['per_page'], fallback: perPage),
    );
  }

  Future<HadeethEntity> fetchHadeethDetail({
    required String language,
    required String id,
  }) async {
    final uri = Uri.parse('$_baseUrl/hadeeths/one/').replace(
      queryParameters: {
        'language': language,
        'id': id,
      },
    );

    final map = await _getJson(uri.toString()) as Map<String, dynamic>;
    final rawWords = (map['words_meanings'] as List<dynamic>?) ?? const [];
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
      id: map['id']?.toString() ?? id,
      language: language,
      title: map['title']?.toString() ?? '',
      hadeeth: map['hadeeth']?.toString(),
      hadeethAr: map['hadeeth_ar']?.toString(),
      attribution: map['attribution']?.toString(),
      grade: map['grade']?.toString(),
      explanation: map['explanation']?.toString(),
      hints: _toStringList(map['hints']),
      wordsMeanings: words,
      reference: map['reference']?.toString(),
      categories: _toStringList(map['categories']),
      translations: _toStringList(map['translations']),
      isFull: true,
    );
  }

  HadeethCategoryEntity _parseCategory(dynamic raw) {
    final map = raw as Map<String, dynamic>;
    final parentRaw = map['parent_id']?.toString();
    return HadeethCategoryEntity(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      hadeethsCount: _toInt(map['hadeeths_count']),
      parentId: (parentRaw == null || parentRaw.isEmpty) ? null : parentRaw,
    );
  }

  Future<dynamic> _getJson(String url) async {
    final response = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HadeethEnc HTTP ${response.statusCode} for $url');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  List<String> _toStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
  }

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
