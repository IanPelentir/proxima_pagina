import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bookshelf_entry.dart';

/// Exceção com mensagem amigável para falhas de leitura ou gravação na estante.
class BookshelfException implements Exception {
  const BookshelfException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstração mínima de persistência da estante para permitir testes isolados.
abstract interface class BookshelfStore {
  Stream<List<BookshelfEntry>> watchEntries(String userId);

  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  });

  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  });

  Future<void> deleteEntry({required String userId, required String entryId});
}

class _FirestoreBookshelfStore implements BookshelfStore {
  const _FirestoreBookshelfStore([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return _db.collection('users').doc(userId).collection('bookshelf');
  }

  @override
  Stream<List<BookshelfEntry>> watchEntries(String userId) {
    return _collection(
      userId,
    ).orderBy('updatedAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map(
            (doc) => BookshelfEntry.fromFirestore(
              doc.id,
              Map<String, Object?>.from(doc.data()),
            ),
          )
          .toList();
    });
  }

  @override
  Future<String> createEntry({
    required String userId,
    required Map<String, Object?> data,
  }) async {
    final docRef = await _collection(userId).add(data);
    return docRef.id;
  }

  @override
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required Map<String, Object?> data,
  }) async {
    await _collection(userId).doc(entryId).update(data);
  }

  @override
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {
    await _collection(userId).doc(entryId).delete();
  }
}

/// Serviço responsável pelas operações CRUD da estante pessoal no Cloud Firestore.
class BookshelfService {
  const BookshelfService([FirebaseFirestore? firestore])
    : _store = const _FirestoreBookshelfStore(),
      _firestore = firestore;

  const BookshelfService.withStore(BookshelfStore store)
    : _store = store,
      _firestore = null;

  final BookshelfStore _store;
  final FirebaseFirestore? _firestore;

  BookshelfStore get _effectiveStore {
    final firestore = _firestore;
    if (firestore != null) {
      return _FirestoreBookshelfStore(firestore);
    }
    return _store;
  }

  String _requireUserId(String userId) {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) {
      throw const BookshelfException('Usuário não autenticado.');
    }
    return trimmed;
  }

  /// Observa em tempo real os livros salvos na estante do usuário autenticado.
  Stream<List<BookshelfEntry>> watchEntries(String userId) {
    final uid = _requireUserId(userId);
    final rawStream = _effectiveStore.watchEntries(uid);

    return rawStream.transform(
      StreamTransformer<
        List<BookshelfEntry>,
        List<BookshelfEntry>
      >.fromHandlers(
        handleError: (error, stackTrace, sink) {
          if (error is BookshelfException) {
            sink.addError(error, stackTrace);
            return;
          }
          if (error is FirebaseException) {
            sink.addError(
              BookshelfException(mapErrorCode(error.code)),
              stackTrace,
            );
            return;
          }
          sink.addError(
            const BookshelfException(
              'Não foi possível carregar os livros da sua estante.',
            ),
            stackTrace,
          );
        },
      ),
    );
  }

  /// Salva um novo livro na subcoleção `users/{uid}/bookshelf` e retorna o ID gerado.
  Future<String> createEntry({
    required String userId,
    required BookshelfEntry entry,
  }) async {
    final uid = _requireUserId(userId);
    if (entry.title.trim().isEmpty) {
      throw const BookshelfException('O título do livro é obrigatório.');
    }
    if (entry.note.trim().isEmpty) {
      throw const BookshelfException(
        'Informe por que este livro merece entrar na roda de leitura.',
      );
    }

    try {
      return await _effectiveStore.createEntry(
        userId: uid,
        data: entry.toCreateMap(),
      );
    } on BookshelfException {
      rethrow;
    } on FirebaseException catch (error) {
      throw BookshelfException(mapErrorCode(error.code));
    } catch (_) {
      throw const BookshelfException(
        'Não foi possível salvar o livro na estante. Tente novamente.',
      );
    }
  }

  /// Atualiza a justificativa e o status de leitura de um registro salvo.
  Future<void> updateEntry({
    required String userId,
    required String entryId,
    required String note,
    required ReadingStatus status,
  }) async {
    final uid = _requireUserId(userId);
    final trimmedEntryId = entryId.trim();
    if (trimmedEntryId.isEmpty) {
      throw const BookshelfException('Registro inválido para edição.');
    }
    if (note.trim().isEmpty) {
      throw const BookshelfException(
        'Informe por que este livro merece entrar na roda de leitura.',
      );
    }

    try {
      await _effectiveStore.updateEntry(
        userId: uid,
        entryId: trimmedEntryId,
        data: BookshelfEntry.buildUpdateMap(note: note, status: status),
      );
    } on BookshelfException {
      rethrow;
    } on FirebaseException catch (error) {
      throw BookshelfException(mapErrorCode(error.code));
    } catch (_) {
      throw const BookshelfException(
        'Não foi possível atualizar o livro na estante. Tente novamente.',
      );
    }
  }

  /// Exclui um registro da estante do usuário no Firestore.
  Future<void> deleteEntry({
    required String userId,
    required String entryId,
  }) async {
    final uid = _requireUserId(userId);
    final trimmedEntryId = entryId.trim();
    if (trimmedEntryId.isEmpty) {
      throw const BookshelfException('Registro inválido para exclusão.');
    }

    try {
      await _effectiveStore.deleteEntry(userId: uid, entryId: trimmedEntryId);
    } on BookshelfException {
      rethrow;
    } on FirebaseException catch (error) {
      throw BookshelfException(mapErrorCode(error.code));
    } catch (_) {
      throw const BookshelfException(
        'Não foi possível excluir o livro da estante. Tente novamente.',
      );
    }
  }

  /// Converte códigos de erro do Cloud Firestore em mensagens compreensíveis.
  static String mapErrorCode(String code) {
    switch (code) {
      case 'permission-denied':
        return 'Sem permissão para acessar esta estante. Verifique sua conta.';
      case 'unauthenticated':
        return 'Sua sessão expirou. Entre novamente para continuar.';
      case 'not-found':
        return 'O livro selecionado não foi encontrado na estante.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Não foi possível conectar ao Cloud Firestore. Tente novamente.';
      default:
        return 'Não foi possível concluir a operação na estante. Tente novamente.';
    }
  }
}
