import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxima_pagina/models/bookshelf_entry.dart';
import 'package:proxima_pagina/services/bookshelf_service.dart';

class _InMemoryBookshelfStore implements BookshelfStore {
  final Map<String, StreamController<List<BookshelfEntry>>> _controllers = {};
  final List<({String userId, Map<String, Object?> data})> created = [];
  final List<({String userId, String entryId, Map<String, Object?> data})>
  updated = [];
  final List<({String userId, String entryId})> deleted = [];

  FirebaseException? nextException;
  String nextGeneratedId = 'entry-1';

  StreamController<List<BookshelfEntry>> _controllerFor(String userId) {
    return _controllers.putIfAbsent(
      userId,
      () => StreamController<List<BookshelfEntry>>.broadcast(),
    );
  }

  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) {
    return _controllerFor(userId).stream;
  }

  void emitEntries(String userId, List<BookshelfEntry> entries) {
    _controllerFor(userId).add(entries);
  }

  void emitError(String userId, Object error) {
    _controllerFor(userId).addError(error);
  }

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async {
    final exception = nextException;
    if (exception != null) {
      throw exception;
    }
    created.add((userId: userId, data: data));
    return nextGeneratedId;
  }

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {
    final exception = nextException;
    if (exception != null) {
      throw exception;
    }
    updated.add((userId: userId, entryId: entryId, data: data));
  }

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {
    final exception = nextException;
    if (exception != null) {
      throw exception;
    }
    deleted.add((userId: userId, entryId: entryId));
  }

  Future<void> dispose() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }
}

void main() {
  group('BookshelfService', () {
    late _InMemoryBookshelfStore store;
    late BookshelfService service;

    setUp(() {
      store = _InMemoryBookshelfStore();
      service = BookshelfService.withStore(store);
    });

    tearDown(() async {
      await store.dispose();
    });

    test('createEntry salva entrada vinculada ao UID e retorna ID', () async {
      const entry = BookshelfEntry(
        id: '',
        workKey: '/works/OL1003040W',
        title: 'Dom Casmurro',
        authors: ['Machado de Assis'],
        note: 'Ótimo debate sobre o narrador.',
        status: ReadingStatus.toRead,
      );

      final id = await service.createEntry(userId: 'uid-1', entry: entry);

      expect(id, 'entry-1');
      expect(store.created, hasLength(1));
      expect(store.created.first.userId, 'uid-1');
      expect(store.created.first.data['title'], 'Dom Casmurro');
      expect(store.created.first.data['status'], 'to_read');
    });

    test('createEntry valida UID e nota obrigatória', () async {
      const validEntry = BookshelfEntry(
        id: '',
        workKey: '/works/OL1W',
        title: 'Livro',
        authors: [],
        note: 'Justificativa válida',
        status: ReadingStatus.toRead,
      );

      await expectLater(
        () => service.createEntry(userId: '  ', entry: validEntry),
        throwsA(isA<BookshelfException>()),
      );

      const emptyNoteEntry = BookshelfEntry(
        id: '',
        workKey: '/works/OL1W',
        title: 'Livro',
        authors: [],
        note: '   ',
        status: ReadingStatus.toRead,
      );

      await expectLater(
        () => service.createEntry(userId: 'uid-1', entry: emptyNoteEntry),
        throwsA(isA<BookshelfException>()),
      );
    });

    test('watchEntries emite registros e traduz erros do Firestore', () async {
      final emitted = <List<BookshelfEntry>>[];
      final errors = <Object>[];

      final sub = service
          .watchEntries('uid-1')
          .listen(emitted.add, onError: errors.add);

      store.emitEntries('uid-1', [
        const BookshelfEntry(
          id: 'doc-1',
          workKey: '/works/OL1003040W',
          title: 'Dom Casmurro',
          authors: ['Machado de Assis'],
          note: 'Para ler em março',
          status: ReadingStatus.toRead,
        ),
      ]);

      store.emitError(
        'uid-1',
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );

      await pumpEventQueue();
      await sub.cancel();

      expect(emitted, hasLength(1));
      expect(emitted.first.first.id, 'doc-1');
      expect(emitted.first.first.title, 'Dom Casmurro');
      expect(errors, hasLength(1));
      expect(
        errors.first,
        isA<BookshelfException>().having(
          (e) => e.message,
          'message',
          'Sem permissão para acessar esta estante. Verifique sua conta.',
        ),
      );
    });

    test(
      'updateEntry envia nota, status e timestamp para o registro certo',
      () async {
        await service.updateEntry(
          userId: 'uid-1',
          entryId: 'doc-1',
          note: '  Leitura concluída! ',
          status: ReadingStatus.read,
        );

        expect(store.updated, hasLength(1));
        expect(store.updated.first.userId, 'uid-1');
        expect(store.updated.first.entryId, 'doc-1');
        expect(store.updated.first.data['note'], 'Leitura concluída!');
        expect(store.updated.first.data['status'], 'read');
        expect(store.updated.first.data['updatedAt'], isA<FieldValue>());
      },
    );

    test('deleteEntry exclui registro e mapeia erro de permissão', () async {
      await service.deleteEntry(userId: 'uid-1', entryId: 'doc-1');
      expect(store.deleted, [(userId: 'uid-1', entryId: 'doc-1')]);

      store.nextException = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      await expectLater(
        () => service.deleteEntry(userId: 'uid-1', entryId: 'doc-2'),
        throwsA(
          isA<BookshelfException>().having(
            (e) => e.message,
            'message',
            'Sem permissão para acessar esta estante. Verifique sua conta.',
          ),
        ),
      );
    });

    test('mapErrorCode traduz códigos principais para português', () {
      expect(
        BookshelfService.mapErrorCode('unauthenticated'),
        'Sua sessão expirou. Entre novamente para continuar.',
      );
      expect(
        BookshelfService.mapErrorCode('not-found'),
        'O livro selecionado não foi encontrado na estante.',
      );
      expect(
        BookshelfService.mapErrorCode('unavailable'),
        'Não foi possível conectar ao Cloud Firestore. Tente novamente.',
      );
      expect(
        BookshelfService.mapErrorCode('unknown'),
        'Não foi possível concluir a operação na estante. Tente novamente.',
      );
    });
  });
}
