import 'package:cloud_firestore/cloud_firestore.dart';

import 'book.dart';

/// Status possíveis para um livro salvo na estante pessoal.
enum ReadingStatus {
  toRead(value: 'to_read', label: 'Para ler'),
  read(value: 'read', label: 'Lido');

  const ReadingStatus({required this.value, required this.label});

  final String value;
  final String label;

  /// Converte o texto salvo no Firestore para [ReadingStatus].
  static ReadingStatus fromValue(Object? rawValue) {
    if (rawValue == ReadingStatus.read.value) {
      return ReadingStatus.read;
    }
    return ReadingStatus.toRead;
  }
}

/// Representa um registro salvo na estante pessoal do usuário no Cloud Firestore.
class BookshelfEntry {
  const BookshelfEntry({
    required this.id,
    required this.workKey,
    required this.title,
    required this.authors,
    required this.note,
    required this.status,
    this.firstPublishYear,
    this.coverId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String workKey;
  final String title;
  final List<String> authors;
  final String note;
  final ReadingStatus status;
  final int? firstPublishYear;
  final int? coverId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Texto formatado com os autores ou indicação de ausência.
  String get authorsLabel {
    if (authors.isEmpty) {
      return 'Autor não informado';
    }
    return authors.join(', ');
  }

  /// URL da capa em tamanho médio, quando disponível.
  String? get mediumCoverUrl {
    final id = coverId;
    if (id == null || id <= 0) {
      return null;
    }
    return 'https://covers.openlibrary.org/b/id/$id-M.jpg';
  }

  /// Cria uma nova entrada da estante a partir de um [Book] da Open Library.
  factory BookshelfEntry.fromBook({
    required Book book,
    required String note,
    ReadingStatus status = ReadingStatus.toRead,
    String id = '',
  }) {
    return BookshelfEntry(
      id: id,
      workKey: book.workKey.trim(),
      title: book.title.trim(),
      authors: List.unmodifiable(book.authorNames),
      note: note.trim(),
      status: status,
      firstPublishYear: book.firstPublishYear,
      coverId: book.coverId,
    );
  }

  /// Constrói um [BookshelfEntry] a partir de um documento lido do Firestore.
  factory BookshelfEntry.fromFirestore(String id, Map<String, Object?> data) {
    final rawTitle = data['title'];
    final title = rawTitle is String && rawTitle.trim().isNotEmpty
        ? rawTitle.trim()
        : 'Título não informado';

    final rawWorkKey = data['workKey'];
    final workKey = rawWorkKey is String ? rawWorkKey.trim() : '';

    final rawNote = data['note'];
    final note = rawNote is String ? rawNote.trim() : '';

    return BookshelfEntry(
      id: id,
      workKey: workKey,
      title: title,
      authors: _parseStringList(data['authors']),
      note: note,
      status: ReadingStatus.fromValue(data['status']),
      firstPublishYear: _parseInt(data['firstPublishYear']),
      coverId: _parseInt(data['coverId']),
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  /// Converte a entrada para criação de documento no Firestore com timestamps do servidor.
  Map<String, Object?> toCreateMap() {
    return {
      'workKey': workKey,
      'title': title,
      'authors': authors,
      'note': note.trim(),
      'status': status.value,
      'firstPublishYear': firstPublishYear,
      'coverId': coverId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Converte os campos editáveis para atualização no Firestore.
  Map<String, Object?> toUpdateMap() {
    return buildUpdateMap(note: note, status: status);
  }

  /// Monta o mapa padrão de atualização de justificativa e status no Firestore.
  static Map<String, Object?> buildUpdateMap({
    required String note,
    required ReadingStatus status,
  }) {
    return {
      'note': note.trim(),
      'status': status.value,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Retorna uma cópia do registro alterando apenas os campos informados.
  BookshelfEntry copyWith({
    String? id,
    String? workKey,
    String? title,
    List<String>? authors,
    String? note,
    ReadingStatus? status,
    int? firstPublishYear,
    int? coverId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BookshelfEntry(
      id: id ?? this.id,
      workKey: workKey ?? this.workKey,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      note: note ?? this.note,
      status: status ?? this.status,
      firstPublishYear: firstPublishYear ?? this.firstPublishYear,
      coverId: coverId ?? this.coverId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static List<String> _parseStringList(Object? value) {
    if (value is! List<Object?>) {
      return const [];
    }

    final items = <String>[];
    for (final item in value) {
      if (item is String && item.trim().isNotEmpty) {
        items.add(item.trim());
      }
    }
    return List.unmodifiable(items);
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

  static DateTime? _parseDateTime(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }
}
