import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../services/bookshelf_service.dart';
import '../../services/open_library_service.dart';
import '../../widgets/book_list_item.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/error_view.dart';
import 'book_details_screen.dart';

enum _SearchStatus { initial, loading, success, empty, error }

/// Tela de pesquisa real de livros por título ou autor na Open Library.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.openLibraryService,
    this.userId = '',
    this.bookshelfService = const BookshelfService(),
  });

  final OpenLibraryService? openLibraryService;
  final String userId;
  final BookshelfService bookshelfService;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();

  late final OpenLibraryService _service;
  late final bool _ownsService;

  SearchFilter _selectedFilter = SearchFilter.all;
  _SearchStatus _status = _SearchStatus.initial;
  List<Book> _results = const [];
  String? _errorMessage;
  String? _lastQuery;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.openLibraryService == null;
    _service = widget.openLibraryService ?? OpenLibraryService();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSearch() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    final query = _searchController.text.trim();
    await _runSearch(query);
  }

  Future<void> _runSearch(String query) async {
    final currentRequest = ++_requestId;

    setState(() {
      _status = _SearchStatus.loading;
      _errorMessage = null;
      _lastQuery = query;
    });

    try {
      final books = await _service.searchBooks(
        query: query,
        filter: _selectedFilter,
      );

      if (!mounted || currentRequest != _requestId) {
        return;
      }

      setState(() {
        _results = books;
        _status = books.isEmpty ? _SearchStatus.empty : _SearchStatus.success;
      });
    } on OpenLibraryException catch (error) {
      if (!mounted || currentRequest != _requestId) {
        return;
      }

      setState(() {
        _results = const [];
        _errorMessage = error.message;
        _status = _SearchStatus.error;
      });
    }
  }

  void _clearSearch() {
    _requestId++;
    _searchController.clear();
    setState(() {
      _status = _SearchStatus.initial;
      _results = const [];
      _errorMessage = null;
      _lastQuery = null;
    });
  }

  void _openDetails(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BookDetailsScreen(
          book: book,
          openLibraryService: _service,
          userId: widget.userId,
          bookshelfService: widget.bookshelfService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Encontre a próxima leitura do clube',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pesquise obras na Open Library por título ou autor para consultar detalhes.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, child) {
                    return TextFormField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onFieldSubmitted: (_) => _handleSearch(),
                      decoration: InputDecoration(
                        labelText: _selectedFilter == SearchFilter.author
                            ? 'Nome do autor'
                            : _selectedFilter == SearchFilter.title
                            ? 'Título do livro'
                            : 'Título ou autor',
                        hintText: _selectedFilter == SearchFilter.author
                            ? 'Ex.: Machado de Assis'
                            : 'Ex.: Dom Casmurro',
                        prefixIcon: const Icon(Icons.menu_book_outlined),
                        suffixIcon: value.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Limpar busca',
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.close),
                              )
                            : null,
                      ),
                      validator: (text) {
                        if (text == null || text.trim().isEmpty) {
                          return 'Informe um título ou autor para pesquisar.';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 10),
                SegmentedButton<SearchFilter>(
                  segments: SearchFilter.values
                      .map(
                        (filter) => ButtonSegment<SearchFilter>(
                          value: filter,
                          label: Text(filter.label),
                        ),
                      )
                      .toList(),
                  selected: {_selectedFilter},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _selectedFilter = selection.first;
                    });
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _status == _SearchStatus.loading
                      ? null
                      : _handleSearch,
                  icon: const Icon(Icons.search),
                  label: const Text('Pesquisar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildResultsArea(theme, colorScheme)),
        ],
      ),
    );
  }

  Widget _buildResultsArea(ThemeData theme, ColorScheme colorScheme) {
    switch (_status) {
      case _SearchStatus.initial:
        return const SingleChildScrollView(
          padding: EdgeInsets.only(bottom: 16),
          child: EmptyStateView(
            icon: Icons.auto_stories_outlined,
            title: 'Pronto para pesquisar',
            description:
                'Escolha se deseja buscar por título, autor ou ambos e toque em Pesquisar.',
          ),
        );

      case _SearchStatus.loading:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Buscando livros na Open Library...'),
              ],
            ),
          ),
        );

      case _SearchStatus.empty:
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: EmptyStateView(
            icon: Icons.search_off_rounded,
            title: 'Nenhum livro encontrado',
            description:
                'Não encontramos obras para "${_lastQuery ?? ''}". Tente outro termo ou altere o filtro acima.',
            actionLabel: 'Limpar pesquisa',
            onAction: _clearSearch,
          ),
        );

      case _SearchStatus.error:
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: ErrorView(
            message:
                _errorMessage ??
                'Ocorreu uma falha ao consultar a Open Library.',
            onRetry: _lastQuery == null
                ? null
                : () => _runSearch(_lastQuery ?? ''),
          ),
        );

      case _SearchStatus.success:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_results.length} resultado(s) para "${_lastQuery ?? ''}"',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final book = _results[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: BookListItem(
                      book: book,
                      onTap: () => _openDetails(book),
                    ),
                  );
                },
              ),
            ),
          ],
        );
    }
  }
}
