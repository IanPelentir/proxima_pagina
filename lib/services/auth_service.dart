import 'package:firebase_auth/firebase_auth.dart';

/// Dados mínimos do usuário autenticado utilizados pelas telas do aplicativo.
class AuthUser {
  const AuthUser({required this.uid, this.email});

  final String uid;
  final String? email;

  factory AuthUser.fromFirebaseUser(User user) {
    return AuthUser(uid: user.uid, email: user.email);
  }
}

/// Exceção com mensagem amigável para falhas de autenticação.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Serviço responsável por centralizar a autenticação com o Firebase Auth.
class AuthService {
  const AuthService([this._firebaseAuth]);

  final FirebaseAuth? _firebaseAuth;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;

  /// Emite o usuário atual sempre que o estado de autenticação muda.
  Stream<AuthUser?> get authStateChanges {
    return _auth.authStateChanges().map(
      (user) => user == null ? null : AuthUser.fromFirebaseUser(user),
    );
  }

  /// Retorna o usuário autenticado no momento, ou `null` se estiver desconectado.
  AuthUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : AuthUser.fromFirebaseUser(user);
  }

  /// Realiza a entrada com e-mail e senha no Firebase Authentication.
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Não foi possível obter os dados da conta autenticada.',
        );
      }
      return AuthUser.fromFirebaseUser(user);
    } on FirebaseAuthException catch (error) {
      throw AuthException(mapErrorCode(error.code));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Não foi possível entrar na conta. Tente novamente.',
      );
    }
  }

  /// Cria uma nova conta com e-mail e senha no Firebase Authentication.
  Future<AuthUser> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Não foi possível concluir o cadastro da conta.',
        );
      }
      return AuthUser.fromFirebaseUser(user);
    } on FirebaseAuthException catch (error) {
      throw AuthException(mapErrorCode(error.code));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException(
        'Não foi possível criar a conta. Tente novamente.',
      );
    }
  }

  /// Encerra a sessão do usuário autenticado.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthException(mapErrorCode(error.code));
    } catch (_) {
      throw const AuthException(
        'Não foi possível sair da conta. Tente novamente.',
      );
    }
  }

  /// Converte códigos de erro do Firebase Auth em mensagens compreensíveis.
  static String mapErrorCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'O endereço de e-mail informado não é válido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Já existe uma conta cadastrada com este e-mail.';
      case 'weak-password':
        return 'A senha é muito fraca. Use pelo menos 6 caracteres.';
      case 'operation-not-allowed':
        return 'O login com e-mail e senha não está habilitado no Firebase.';
      case 'too-many-requests':
        return 'Muitas tentativas seguidas. Aguarde alguns instantes e tente novamente.';
      case 'network-request-failed':
        return 'Sem conexão com a internet. Verifique sua rede e tente novamente.';
      default:
        return 'Não foi possível concluir a autenticação. Tente novamente.';
    }
  }
}
