import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxima_pagina/models/book.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/screens/bookshelf/bookshelf_form_screen.dart';
import 'package:proxima_pagina/screens/home/book_details_screen.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';
import 'package:proxima_pagina/services/open_library_service.dart';

class _RecordingBookshelfStore implements BookshelfStore {
  BookshelfException? nextError;
  Completer<String>? pendingCreate;
  String? lastCreatedUserId;
  Map<String, Object?>? lastCreatedData;
  String? lastUpdatedEntryId;
  Map<String, Object?>? lastUpdatedData;

  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) {
    return const Stream.empty();
  }

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    lastCreatedUserId = userId;
    lastCreatedData = data;
    final completer = pendingCreate;
    if (completer != null) {
      return completer.future;
    }
    return 'new-entry-id';
  }

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {
    final error = nextError;
    if (error != null) {
      throw error;
    }
    lastUpdatedEntryId = entryId;
    lastUpdatedData = data;
  }

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {}
}

void main() {
  const sampleBook = Book(
    workKey: '/works/OL1003040W',
    title: 'Dom Casmurro',
    authorNames: ['Machado de Assis'],
    firstPublishYear: 1899,
  );

  group('BookshelfFormScreen', () {
    testWidgets('valida justificativa e aguarda confirmação antes de fechar', (
      WidgetTester tester,
    ) async {
      final store = _RecordingBookshelfStore()
        ..pendingCreate = Completer<String>();
      final service = BookshelfService.withStore(store);

      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      result = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => BookshelfFormScreen.create(
                            userId: 'uid-1',
                            book: sampleBook,
                            bookshelfService: service,
                          ),
                        ),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Tenta salvar sem justificativa.
      await tester.tap(find.text('Salvar'));
      await tester.pump();
      expect(
        find.text(
          'Informe por que este livro merece entrar na roda de leitura.',
        ),
        findsOneWidget,
      );

      // Seleciona status Lido e preenche justificativa válida.
      await tester.tap(find.text('Lido'));
      await tester.enterText(
        find.byType(TextFormField),
        'Ótimo clássico para discutir no clube.',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      // Enquanto aguarda confirmação do Firestore, mantém a tela aberta.
      expect(find.text('Salvando...'), findsOneWidget);
      expect(result, isNull);

      store.pendingCreate?.complete('doc-123');
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(store.lastCreatedUserId, 'uid-1');
      expect(store.lastCreatedData?['status'], 'read');
      expect(
        store.lastCreatedData?['note'],
        'Ótimo clássico para discutir no clube.',
      );
    });

    testWidgets('exibe erro quando gravação falha e permite editar registro', (
      WidgetTester tester,
    ) async {
      final store = _RecordingBookshelfStore()
        ..nextError = const BookshelfException('Sem permissão na estante.');
      final service = BookshelfService.withStore(store);

      const entry = BookshelfEntry(
        id: 'doc-9',
        workKey: '/works/OL1003040W',
        title: 'Dom Casmurro',
        authors: ['Machado de Assis'],
        note: 'Nota inicial do clube',
        status: ReadingStatus.toRead,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BookshelfFormScreen.edit(
            userId: 'uid-1',
            entry: entry,
            bookshelfService: service,
          ),
        ),
      );

      expect(find.text('Editar registro'), findsOneWidget);
      expect(find.text('Nota inicial do clube'), findsOneWidget);

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Sem permissão na estante.'), findsOneWidget);

      store.nextError = null;
      await tester.enterText(
        find.byType(TextFormField),
        'Justificativa atualizada para o encontro.',
      );
      await tester.tap(find.text('Lido'));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(store.lastUpdatedEntryId, 'doc-9');
      expect(
        store.lastUpdatedData?['note'],
        'Justificativa atualizada para o encontro.',
      );
      expect(store.lastUpdatedData?['status'], 'read');
    });

    testWidgets(
      'BookDetailsScreen abre formulário e exibe confirmação ao salvar',
      (WidgetTester tester) async {
        final store = _RecordingBookshelfStore();
        final bookshelfService = BookshelfService.withStore(store);
        final openLibraryService = OpenLibraryService(
          client: MockClient((request) async => http.Response('{}', 200)),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: BookDetailsScreen(
              book: sampleBook,
              openLibraryService: openLibraryService,
              userId: 'uid-1',
              bookshelfService: bookshelfService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final addButton = find.text('Adicionar à minha estante');
        await tester.ensureVisible(addButton);
        await tester.tap(addButton);
        await tester.pumpAndSettle();

        expect(find.text('Adicionar à estante'), findsOneWidget);
        await tester.enterText(
          find.byType(TextFormField),
          'Excelente indicação para a próxima roda.',
        );
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        expect(find.text('Detalhes'), findsOneWidget);
        expect(find.text('Livro salvo na sua estante!'), findsOneWidget);
      },
    );
  });
}
