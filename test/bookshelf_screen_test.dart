import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/screens/bookshelf/bookshelf_screen.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';

class _InteractiveBookshelfStore implements BookshelfStore {
  final _controller = StreamController<List<BookshelfEntry>>.broadcast();
  final List<BookshelfEntry> _entries = [];

  String? lastWatchedUserId;

  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) async* {
    lastWatchedUserId = userId;
    yield List.unmodifiable(_entries);
    yield* _controller.stream;
  }

  void setEntries(List<BookshelfEntry> items) {
    _entries
      ..clear()
      ..addAll(items);
    _controller.add(List.unmodifiable(_entries));
  }

  void emitError(Object error) {
    _controller.addError(error);
  }

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async => 'created-id';

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {
    await Future<void>.delayed(Duration.zero);
    final index = _entries.indexWhere((e) => e.id == entryId);
    if (index == -1) {
      return;
    }
    _entries[index] = _entries[index].copyWith(
      note: data['note'] as String?,
      status: ReadingStatus.fromValue(data['status']),
    );
    _controller.add(List.unmodifiable(_entries));
  }

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {
    await Future<void>.delayed(Duration.zero);
    _entries.removeWhere((e) => e.id == entryId);
    _controller.add(List.unmodifiable(_entries));
  }

  Future<void> dispose() => _controller.close();
}

class _DelayedErrorBookshelfStore implements BookshelfStore {
  final _controller = StreamController<List<BookshelfEntry>>.broadcast();

  void emitError(Object error) => _controller.addError(error);

  void emitList(List<BookshelfEntry> entries) => _controller.add(entries);

  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) =>
      _controller.stream;

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async => '';

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {}

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {}

  Future<void> dispose() => _controller.close();
}

void main() {
  group('BookshelfScreen', () {
    testWidgets('exibe carregamento, erro com tentativa e estado vazio', (
      WidgetTester tester,
    ) async {
      final store = _DelayedErrorBookshelfStore();
      addTearDown(store.dispose);
      final service = BookshelfService.withStore(store);
      var wentToSearch = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookshelfScreen(
              userId: 'uid-1',
              bookshelfService: service,
              onGoToSearch: () => wentToSearch = true,
            ),
          ),
        ),
      );

      expect(find.text('Carregando sua estante...'), findsOneWidget);

      store.emitError(const BookshelfException('Falha de leitura simulada.'));
      await tester.pumpAndSettle();

      expect(find.text('Erro ao carregar estante'), findsOneWidget);
      expect(find.text('Falha de leitura simulada.'), findsOneWidget);

      await tester.tap(find.text('Tentar novamente'));
      store.emitList(const []);
      await tester.pumpAndSettle();

      expect(find.text('Sua estante está vazia'), findsOneWidget);
      await tester.tap(find.text('Ir para Pesquisa'));
      expect(wentToSearch, isTrue);
    });

    testWidgets(
      'lista livros, alterna status, edita nota e exclui com confirmação',
      (WidgetTester tester) async {
        final store = _InteractiveBookshelfStore()
          ..setEntries([
            const BookshelfEntry(
              id: 'entry-1',
              workKey: '/works/OL1003040W',
              title: 'Dom Casmurro',
              authors: ['Machado de Assis'],
              note: 'Debate sobre memória e ciúmes.',
              status: ReadingStatus.toRead,
            ),
          ]);
        addTearDown(store.dispose);
        final service = BookshelfService.withStore(store);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookshelfScreen(
                userId: 'uid-1',
                bookshelfService: service,
                onGoToSearch: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(store.lastWatchedUserId, 'uid-1');
        expect(find.text('Dom Casmurro'), findsOneWidget);
        expect(find.text('Machado de Assis'), findsOneWidget);
        expect(find.text('Debate sobre memória e ciúmes.'), findsOneWidget);
        expect(find.text('Para ler'), findsOneWidget);

        // Alternância rápida de status para Lido.
        await tester.tap(find.text('Marcar como Lido'));
        await tester.pumpAndSettle();
        expect(find.text('Status atualizado para Lido.'), findsOneWidget);
        expect(find.text('Lido'), findsOneWidget);
        expect(find.text('Marcar Para ler'), findsOneWidget);

        // Edição da justificativa.
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();
        expect(find.text('Editar registro'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField),
          'Excelente discussão realizada no encontro!',
        );
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        expect(find.text('Registro atualizado com sucesso!'), findsOneWidget);
        expect(
          find.text('Excelente discussão realizada no encontro!'),
          findsOneWidget,
        );

        // Cancelar exclusão mantém o livro na estante.
        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();
        expect(find.text('Excluir livro'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.text('Dom Casmurro'), findsOneWidget);

        // Confirmar exclusão remove o livro e mostra estado vazio.
        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
        await tester.pumpAndSettle();

        expect(find.text('Livro excluído da estante.'), findsOneWidget);
        expect(find.text('Sua estante está vazia'), findsOneWidget);
      },
    );
  });
}
