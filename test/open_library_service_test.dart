import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxima_pagina/models/book.dart';
import 'package:proxima_pagina/services/open_library_service.dart';

void main() {
  group('Book', () {
    test('trata campos ausentes com valores seguros', () {
      final book = Book.fromSearchJson({
        'key': '/works/OL1W',
        'title': 'Obra sem autor',
      });

      expect(book.workKey, '/works/OL1W');
      expect(book.title, 'Obra sem autor');
      expect(book.authorsLabel, 'Autor não informado');
      expect(book.firstPublishYear, isNull);
      expect(book.mediumCoverUrl, isNull);
    });

    test('converte BookDetails com descrição em String ou Map', () {
      final fromString = BookDetails.fromWorkJson({
        'description': 'Sinopse simples',
        'subjects': ['Ficção', 'Ficção', 'Romance'],
      });
      expect(fromString.description, 'Sinopse simples');
      expect(fromString.subjects, ['Ficção', 'Romance']);

      final fromMap = BookDetails.fromWorkJson({
        'description': {'type': '/type/text', 'value': 'Sinopse estruturada'},
      });
      expect(fromMap.description, 'Sinopse estruturada');
    });
  });

  group('OpenLibraryService', () {
    test('monta requisição por título com parâmetros codificados', () async {
      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'docs': [
              {
                'key': '/works/OL1003040W',
                'title': 'Dom Casmurro',
                'author_name': ['Machado de Assis'],
                'first_publish_year': 1899,
                'cover_i': 647501,
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryService(client: client);
      final books = await service.searchBooks(
        query: 'Dom Casmurro',
        filter: SearchFilter.title,
      );

      expect(capturedUri.host, 'openlibrary.org');
      expect(capturedUri.path, '/search.json');
      expect(capturedUri.queryParameters['title'], 'Dom Casmurro');
      expect(books, hasLength(1));
      expect(books.first.title, 'Dom Casmurro');
      expect(books.first.authorsLabel, 'Machado de Assis');
      expect(books.first.firstPublishYear, 1899);
    });

    test('monta requisição por autor corretamente', () async {
      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(jsonEncode({'docs': []}), 200);
      });

      final service = OpenLibraryService(client: client);
      final books = await service.searchBooks(
        query: 'Machado de Assis',
        filter: SearchFilter.author,
      );

      expect(capturedUri.queryParameters['author'], 'Machado de Assis');
      expect(books, isEmpty);
    });

    test(
      'lança OpenLibraryException quando servidor retorna erro HTTP',
      () async {
        final client = MockClient((request) async {
          return http.Response('Internal Server Error', 500);
        });

        final service = OpenLibraryService(client: client);
        await expectLater(
          () => service.searchBooks(query: 'Dom Casmurro'),
          throwsA(isA<OpenLibraryException>()),
        );
      },
    );

    test('lança OpenLibraryException quando JSON é inválido', () async {
      final client = MockClient((request) async {
        return http.Response('não é json', 200);
      });

      final service = OpenLibraryService(client: client);
      await expectLater(
        () => service.searchBooks(query: 'Dom Casmurro'),
        throwsA(isA<OpenLibraryException>()),
      );
    });

    test('lança OpenLibraryException quando ocorre falha de conexão', () async {
      final client = MockClient((request) async {
        throw const SocketException('Sem rede');
      });

      final service = OpenLibraryService(client: client);
      await expectLater(
        () => service.searchBooks(query: 'Dom Casmurro'),
        throwsA(isA<OpenLibraryException>()),
      );
    });
  });
}
