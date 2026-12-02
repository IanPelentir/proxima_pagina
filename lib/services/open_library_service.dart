import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/book.dart';

/// Filtros suportados na pesquisa da Open Library.
enum SearchFilter {
  all('Título ou autor'),
  title('Título'),
  author('Autor');

  const SearchFilter(this.label);

  final String label;
}

/// Exceção com mensagem amigável para falhas na consulta à Open Library.
class OpenLibraryException implements Exception {
  const OpenLibraryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Serviço responsável pelas requisições HTTP GET para a API Open Library.
class OpenLibraryService {
  OpenLibraryService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const _host = 'openlibrary.org';
  static const _searchFields =
      'key,title,author_name,first_publish_year,cover_i,edition_count,language';
  static const _headers = {
    'Accept': 'application/json',
    'User-Agent': 'ProximaPaginaIFRO/1.0 (atividade-academica)',
  };

  final http.Client _client;
  final bool _ownsClient;

  /// Pesquisa livros na Open Library pelo filtro informado.
  Future<List<Book>> searchBooks({
    required String query,
    SearchFilter filter = SearchFilter.all,
    int limit = 20,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      return const [];
    }

    final queryParameters = <String, String>{
      switch (filter) {
        SearchFilter.all => 'q',
        SearchFilter.title => 'title',
        SearchFilter.author => 'author',
      }: trimmedQuery,
      'fields': _searchFields,
      'limit': '$limit',
    };

    final uri = Uri.https(_host, '/search.json', queryParameters);
    final jsonMap = await _getJsonObject(uri);

    final rawDocs = jsonMap['docs'];
    if (rawDocs is! List<Object?>) {
      throw const OpenLibraryException(
        'A resposta da Open Library veio em um formato inesperado.',
      );
    }

    final books = <Book>[];
    for (final item in rawDocs) {
      if (item is Map<Object?, Object?>) {
        books.add(Book.fromSearchJson(Map<String, Object?>.from(item)));
      }
    }
    return books;
  }

  /// Consulta detalhes complementares (sinopse e assuntos) de uma obra.
  Future<BookDetails?> fetchBookDetails(String workKey) async {
    if (!workKey.startsWith('/works/')) {
      return null;
    }

    final uri = Uri.https(_host, '$workKey.json');
    final jsonMap = await _getJsonObject(uri);
    return BookDetails.fromWorkJson(jsonMap);
  }

  Future<Map<String, Object?>> _getJsonObject(Uri uri) async {
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const OpenLibraryException(
        'A Open Library demorou para responder. Tente novamente.',
      );
    } on SocketException {
      throw const OpenLibraryException(
        'Sem conexão com a internet. Verifique sua rede e tente novamente.',
      );
    } on http.ClientException {
      throw const OpenLibraryException(
        'Não foi possível conectar ao servidor da Open Library.',
      );
    }

    if (response.statusCode != 200) {
      throw OpenLibraryException(
        'Erro ao consultar a Open Library (código ${response.statusCode}).',
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<Object?, Object?>) {
        throw const OpenLibraryException(
          'A resposta da Open Library não pôde ser interpretada.',
        );
      }
      return Map<String, Object?>.from(decoded);
    } on FormatException {
      throw const OpenLibraryException(
        'A resposta recebida da Open Library não é um JSON válido.',
      );
    }
  }

  /// Libera o cliente HTTP criado internamente pelo serviço.
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
