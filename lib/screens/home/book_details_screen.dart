import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../services/bookshelf_service.dart';
import '../../services/open_library_service.dart';
import '../bookshelf/bookshelf_form_screen.dart';

/// Tela de detalhes da obra selecionada na pesquisa da Open Library.
class BookDetailsScreen extends StatefulWidget {
  const BookDetailsScreen({
    super.key,
    required this.book,
    this.openLibraryService,
    this.userId = '',
    this.bookshelfService = const BookshelfService(),
  });

  final Book book;
  final OpenLibraryService? openLibraryService;
  final String userId;
  final BookshelfService bookshelfService;

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  late final OpenLibraryService _service;
  late final bool _ownsService;

  BookDetails? _details;
  bool _isLoadingDetails = false;
  String? _detailsError;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.openLibraryService == null;
    _service = widget.openLibraryService ?? OpenLibraryService();
    _loadWorkDetails();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _loadWorkDetails() async {
    if (!widget.book.hasValidWorkKey) {
      return;
    }

    setState(() {
      _isLoadingDetails = true;
      _detailsError = null;
    });

    try {
      final details = await _service.fetchBookDetails(widget.book.workKey);
      if (!mounted) {
        return;
      }
      setState(() {
        _details = details;
        _isLoadingDetails = false;
      });
    } on OpenLibraryException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _detailsError = error.message;
        _isLoadingDetails = false;
      });
    }
  }

  Future<void> _handleAddToBookshelf() async {
    if (widget.userId.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Entre na sua conta para salvar livros na estante.'),
          ),
        );
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => BookshelfFormScreen.create(
          userId: widget.userId,
          book: widget.book,
          bookshelfService: widget.bookshelfService,
        ),
      ),
    );

    if (!mounted || saved != true) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Livro salvo na sua estante!')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final book = widget.book;
    final publishYear = book.firstPublishYear;
    final editionCount = book.editionCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BookCoverPreview(coverUrl: book.largeCoverUrl),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book.title,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              book.authorsLabel,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (publishYear != null)
                                  _InfoChip(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Publicado em $publishYear',
                                  ),
                                if (editionCount != null)
                                  _InfoChip(
                                    icon: Icons.library_books_outlined,
                                    label: '$editionCount edições',
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (book.languages.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Idiomas registrados',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          book.languages.take(6).join(', ').toUpperCase(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _buildExtraDetailsCard(theme, colorScheme),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _handleAddToBookshelf,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('Adicionar à minha estante'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExtraDetailsCard(ThemeData theme, ColorScheme colorScheme) {
    if (!widget.book.hasValidWorkKey) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Sinopse e assuntos adicionais não estão disponíveis para este registro.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    if (_isLoadingDetails) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text('Carregando detalhes da obra na Open Library...'),
              ),
            ],
          ),
        ),
      );
    }

    final errorMessage = _detailsError;
    if (errorMessage != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detalhes complementares indisponíveis',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                errorMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadWorkDetails,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final details = _details;
    final description = details?.description;
    final subjects = details?.subjects ?? const <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sobre a obra',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description ??
                  'Sinopse não informada pela Open Library para esta obra.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: description == null
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
            if (subjects.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Assuntos',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: subjects
                    .map((subject) => Chip(label: Text(subject)))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookCoverPreview extends StatelessWidget {
  const _BookCoverPreview({required this.coverUrl});

  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final url = coverUrl;

    return Container(
      width: 96,
      height: 140,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? Icon(
              Icons.menu_book_outlined,
              size: 36,
              color: colorScheme.onSurfaceVariant,
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.menu_book_outlined,
                  size: 36,
                  color: colorScheme.onSurfaceVariant,
                );
              },
            ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
