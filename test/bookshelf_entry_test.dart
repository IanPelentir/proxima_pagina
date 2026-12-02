import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/models/book.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';

void main() {
  group('ReadingStatus', () {
    test('converte valores salvos para o enum correspondente', () {
      expect(ReadingStatus.fromValue('to_read'), ReadingStatus.toRead);
      expect(ReadingStatus.fromValue('read'), ReadingStatus.read);
      expect(ReadingStatus.fromValue(null), ReadingStatus.toRead);
      expect(ReadingStatus.fromValue('outro'), ReadingStatus.toRead);
    });
  });

  group('BookshelfEntry', () {
    test('cria registro a partir de um Book da Open Library', () {
      const book = Book(
        workKey: '/works/OL1003040W',
        title: 'Dom Casmurro',
        authorNames: ['Machado de Assis'],
        firstPublishYear: 1899,
        coverId: 647501,
      );

      final entry = BookshelfEntry.fromBook(
        book: book,
        note: '  Clássico para debater narrador não confiável.  ',
      );

      expect(entry.workKey, '/works/OL1003040W');
      expect(entry.title, 'Dom Casmurro');
      expect(entry.authors, ['Machado de Assis']);
      expect(entry.authorsLabel, 'Machado de Assis');
      expect(entry.note, 'Clássico para debater narrador não confiável.');
      expect(entry.status, ReadingStatus.toRead);
      expect(entry.firstPublishYear, 1899);
      expect(
        entry.mediumCoverUrl,
        'https://covers.openlibrary.org/b/id/647501-M.jpg',
      );
    });

    test('converte documento do Firestore tratando campos opcionais', () {
      final createdAt = DateTime(2026, 12, 1, 20, 30);
      final updatedAt = DateTime(2026, 12, 1, 21, 0);

      final complete = BookshelfEntry.fromFirestore('doc-1', {
        'workKey': '/works/OL1W',
        'title': 'Memórias Póstumas de Brás Cubas',
        'authors': ['Machado de Assis'],
        'note': 'Leitura de janeiro',
        'status': 'read',
        'firstPublishYear': 1881,
        'coverId': 123152,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      });

      expect(complete.id, 'doc-1');
      expect(complete.status, ReadingStatus.read);
      expect(complete.createdAt, createdAt);
      expect(complete.updatedAt, updatedAt);

      final minimal = BookshelfEntry.fromFirestore('doc-2', {});
      expect(minimal.id, 'doc-2');
      expect(minimal.title, 'Título não informado');
      expect(minimal.authorsLabel, 'Autor não informado');
      expect(minimal.status, ReadingStatus.toRead);
      expect(minimal.mediumCoverUrl, isNull);
    });

    test('gera mapas corretos para criação e atualização no Firestore', () {
      const entry = BookshelfEntry(
        id: 'doc-1',
        workKey: '/works/OL1W',
        title: 'Dom Casmurro',
        authors: ['Machado de Assis'],
        note: '  Ótima discussão para o clube. ',
        status: ReadingStatus.toRead,
        firstPublishYear: 1899,
        coverId: 647501,
      );

      final createMap = entry.toCreateMap();
      expect(createMap['workKey'], '/works/OL1W');
      expect(createMap['title'], 'Dom Casmurro');
      expect(createMap['authors'], ['Machado de Assis']);
      expect(createMap['note'], 'Ótima discussão para o clube.');
      expect(createMap['status'], 'to_read');
      expect(createMap['createdAt'], isA<FieldValue>());
      expect(createMap['updatedAt'], isA<FieldValue>());

      final updated = entry.copyWith(
        note: 'Concluído no encontro de março.',
        status: ReadingStatus.read,
      );
      final updateMap = updated.toUpdateMap();
      expect(updateMap.keys, {'note', 'status', 'updatedAt'});
      expect(updateMap['note'], 'Concluído no encontro de março.');
      expect(updateMap['status'], 'read');
      expect(updateMap['updatedAt'], isA<FieldValue>());
    });
  });
}
