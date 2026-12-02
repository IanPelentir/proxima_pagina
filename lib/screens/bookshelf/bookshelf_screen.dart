import 'package:flutter/material.dart';

import '../../models/bookshelf_entry.dart';
import '../../services/bookshelf_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';
import 'bookshelf_form_screen.dart';

/// Tela Minha estante conectada em tempo real ao Cloud Firestore.
class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({
    super.key,
    required this.userId,
    required this.onGoToSearch,
    this.bookshelfService = const BookshelfService(),
  });

  final String userId;
  final VoidCallback onGoToSearch;
  final BookshelfService bookshelfService;

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  late Stream<List<BookshelfEntry>> _entriesStream;
  final Set<String> _busyEntryIds = <String>{};

  @override
  void initState() {
    super.initState();
    _entriesStream = widget.bookshelfService.watchEntries(widget.userId);
  }

  @override
  void didUpdateWidget(covariant BookshelfScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.bookshelfService != widget.bookshelfService) {
      _entriesStream = widget.bookshelfService.watchEntries(widget.userId);
    }
  }

  void _retryStream() {
    setState(() {
      _entriesStream = widget.bookshelfService.watchEntries(widget.userId);
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleStatus(BookshelfEntry entry) async {
    if (_busyEntryIds.contains(entry.id)) {
      return;
    }

    final nextStatus = entry.status == ReadingStatus.toRead
        ? ReadingStatus.read
        : ReadingStatus.toRead;

    setState(() {
      _busyEntryIds.add(entry.id);
    });

    try {
      await widget.bookshelfService.updateEntry(
        userId: widget.userId,
        entryId: entry.id,
        note: entry.note,
        status: nextStatus,
      );
      if (!mounted) {
        return;
      }
      _showSnackBar('Status atualizado para ${nextStatus.label}.');
    } on BookshelfException catch (error) {
      if (!mounted) {
        return;
      }
      _showSnackBar(error.message);
    } finally {
      if (mounted) {
        setState(() {
          _busyEntryIds.remove(entry.id);
        });
      }
    }
  }

  Future<void> _openEdit(BookshelfEntry entry) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => BookshelfFormScreen.edit(
          userId: widget.userId,
          entry: entry,
          bookshelfService: widget.bookshelfService,
        ),
      ),
    );

    if (!mounted || saved != true) {
      return;
    }
    _showSnackBar('Registro atualizado com sucesso!');
  }

  Future<void> _confirmAndDelete(BookshelfEntry entry) async {
    if (_busyEntryIds.contains(entry.id)) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir livro'),
          content: Text(
            'Deseja remover "${entry.title}" da sua estante pessoal?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _busyEntryIds.add(entry.id);
    });

    try {
      await widget.bookshelfService.deleteEntry(
        userId: widget.userId,
        entryId: entry.id,
      );
      if (!mounted) {
        return;
      }
      _showSnackBar('Livro excluído da estante.');
    } on BookshelfException catch (error) {
      if (!mounted) {
        return;
      }
      _showSnackBar(error.message);
    } finally {
      if (mounted) {
        setState(() {
          _busyEntryIds.remove(entry.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return StreamBuilder<List<BookshelfEntry>>(
      stream: _entriesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Carregando sua estante...'),
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is BookshelfException
              ? error.message
              : 'Não foi possível carregar os livros da sua estante.';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ErrorView(
              title: 'Erro ao carregar estante',
              message: message,
              onRetry: _retryStream,
            ),
          );
        }

        final entries = snapshot.data ?? const <BookshelfEntry>[];
        if (entries.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildLegendCard(theme, colorScheme),
                const SizedBox(height: 16),
                EmptyStateView(
                  icon: Icons.bookmarks_outlined,
                  title: 'Sua estante está vazia',
                  description:
                      'Pesquise livros na Open Library, escolha seus favoritos e registre por que merecem entrar na roda de leitura.',
                  actionLabel: 'Ir para Pesquisa',
                  onAction: widget.onGoToSearch,
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                '${entries.length} livro(s) salvos na sua estante',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isBusy = _busyEntryIds.contains(entry.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BookshelfEntryCard(
                      entry: entry,
                      isBusy: isBusy,
                      onToggleStatus: () => _toggleStatus(entry),
                      onEdit: () => _openEdit(entry),
                      onDelete: () => _confirmAndDelete(entry),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLegendCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Curadoria do clube de leitura',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Salve os livros escolhidos com sua justificativa e acompanhe a leitura pelo status.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [StatusBadge.toRead(), StatusBadge.read()],
            ),
          ],
        ),
      ),
    );
  }
}

class _BookshelfEntryCard extends StatelessWidget {
  const _BookshelfEntryCard({
    required this.entry,
    required this.isBusy,
    required this.onToggleStatus,
    required this.onEdit,
    required this.onDelete,
  });

  final BookshelfEntry entry;
  final bool isBusy;
  final VoidCallback onToggleStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isRead = entry.status == ReadingStatus.read;
    final coverUrl = entry.mediumCoverUrl;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _EntryCover(coverUrl: coverUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.authorsLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      isRead
                          ? const StatusBadge.read()
                          : const StatusBadge.toRead(),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Por que entra na roda de leitura',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(entry.note, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onToggleStatus,
                  icon: Icon(
                    isRead ? Icons.schedule : Icons.check_circle_outline,
                  ),
                  label: Text(isRead ? 'Marcar Para ler' : 'Marcar como Lido'),
                ),
                TextButton.icon(
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: isBusy ? null : onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Excluir'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCover extends StatelessWidget {
  const _EntryCover({required this.coverUrl});

  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final url = coverUrl;

    return Container(
      width: 52,
      height: 76,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? Icon(Icons.menu_book_outlined, color: colorScheme.onSurfaceVariant)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.menu_book_outlined,
                  color: colorScheme.onSurfaceVariant,
                );
              },
            ),
    );
  }
}
