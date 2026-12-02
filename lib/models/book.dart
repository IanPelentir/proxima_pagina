/// Representa um livro retornado pela pesquisa da Open Library.
class Book {
  const Book({
    required this.workKey,
    required this.title,
    required this.authorNames,
    this.firstPublishYear,
    this.coverId,
    this.editionCount,
    this.languages = const [],
  });

  final String workKey;
  final String title;
  final List<String> authorNames;
  final int? firstPublishYear;
  final int? coverId;
  final int? editionCount;
  final List<String> languages;

  /// Texto formatado com os autores ou indicação de ausência.
  String get authorsLabel {
    if (authorNames.isEmpty) {
      return 'Autor não informado';
    }
    return authorNames.join(', ');
  }

  /// Indica se a chave da obra segue o formato esperado pela API.
  bool get hasValidWorkKey => workKey.startsWith('/works/');

  /// URL da capa em tamanho médio, quando disponível.
  String? get mediumCoverUrl {
    final id = coverId;
    if (id == null || id <= 0) {
      return null;
    }
    return 'https://covers.openlibrary.org/b/id/$id-M.jpg';
  }

  /// URL da capa em tamanho grande, quando disponível.
  String? get largeCoverUrl {
    final id = coverId;
    if (id == null || id <= 0) {
      return null;
    }
    return 'https://covers.openlibrary.org/b/id/$id-L.jpg';
  }

  /// Converte um item JSON do array `docs` da Open Library em [Book].
  factory Book.fromSearchJson(Map<String, Object?> json) {
    final rawKey = json['key'];
    final workKey = rawKey is String ? rawKey.trim() : '';

    final rawTitle = json['title'];
    final title = rawTitle is String && rawTitle.trim().isNotEmpty
        ? rawTitle.trim()
        : 'Título não informado';

    return Book(
      workKey: workKey,
      title: title,
      authorNames: _parseStringList(json['author_name']),
      firstPublishYear: _parseInt(json['first_publish_year']),
      coverId: _parseInt(json['cover_i']),
      editionCount: _parseInt(json['edition_count']),
      languages: _parseStringList(json['language']),
    );
  }

  static List<String> _parseStringList(Object? value) {
    if (value is! List<Object?>) {
      return const [];
    }

    final result = <String>[];
    for (final item in value) {
      if (item is String && item.trim().isNotEmpty) {
        result.add(item.trim());
      }
    }
    return List.unmodifiable(result);
  }

  static int? _parseInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return null;
  }
}

/// Dados complementares de uma obra obtidos no endpoint `/works/{id}.json`.
class BookDetails {
  const BookDetails({this.description, this.subjects = const []});

  final String? description;
  final List<String> subjects;

  /// Converte o JSON de detalhes da obra em [BookDetails].
  factory BookDetails.fromWorkJson(Map<String, Object?> json) {
    return BookDetails(
      description: _parseDescription(json['description']),
      subjects: _parseSubjects(json['subjects']),
    );
  }

  static String? _parseDescription(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is Map<Object?, Object?>) {
      final rawText = value['value'];
      if (rawText is String && rawText.trim().isNotEmpty) {
        return rawText.trim();
      }
    }
    return null;
  }

  static List<String> _parseSubjects(Object? value) {
    if (value is! List<Object?>) {
      return const [];
    }

    final subjects = <String>[];
    for (final item in value) {
      if (item is String && item.trim().isNotEmpty) {
        final normalized = item.trim();
        if (!subjects.contains(normalized)) {
          subjects.add(normalized);
        }
        if (subjects.length >= 8) {
          break;
        }
      }
    }
    return List.unmodifiable(subjects);
  }
}
