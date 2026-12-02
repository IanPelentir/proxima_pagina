import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../models/bookshelf_entry.dart';
import '../../services/bookshelf_service.dart';

/// Formulário para adicionar um livro à estante pessoal ou editar um registro salvo.
class BookshelfFormScreen extends StatefulWidget {
  const BookshelfFormScreen.create({
    super.key,
    required this.userId,
    required Book book,
    this.bookshelfService = const BookshelfService(),
  }) : selectedBook = book,
       existingEntry = null;

  const BookshelfFormScreen.edit({
    super.key,
    required this.userId,
    required BookshelfEntry entry,
    this.bookshelfService = const BookshelfService(),
  }) : selectedBook = null,
       existingEntry = entry;

  final String userId;
  final Book? selectedBook;
  final BookshelfEntry? existingEntry;
  final BookshelfService bookshelfService;

  bool get isEditing => existingEntry != null;

  @override
  State<BookshelfFormScreen> createState() => _BookshelfFormScreenState();
}

class _BookshelfFormScreenState extends State<BookshelfFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;

  late ReadingStatus _selectedStatus;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final entry = widget.existingEntry;
    _noteController = TextEditingController(text: entry?.note ?? '');
    _selectedStatus = entry?.status ?? ReadingStatus.toRead;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String get _bookTitle {
    final entry = widget.existingEntry;
    if (entry != null) {
      return entry.title;
    }
    return widget.selectedBook?.title ?? 'Título não informado';
  }

  String get _bookAuthorsLabel {
    final entry = widget.existingEntry;
    if (entry != null) {
      return entry.authorsLabel;
    }
    return widget.selectedBook?.authorsLabel ?? 'Autor não informado';
  }

  int? get _bookPublishYear {
    final entry = widget.existingEntry;
    if (entry != null) {
      return entry.firstPublishYear;
    }
    return widget.selectedBook?.firstPublishYear;
  }

  Future<void> _save() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final entry = widget.existingEntry;
      if (entry != null) {
        await widget.bookshelfService.updateEntry(
          userId: widget.userId,
          entryId: entry.id,
          note: _noteController.text,
          status: _selectedStatus,
        );
      } else {
        final book = widget.selectedBook;
        if (book == null) {
          throw const BookshelfException(
            'Dados do livro não encontrados para salvamento.',
          );
        }
        final newEntry = BookshelfEntry.fromBook(
          book: book,
          note: _noteController.text,
          status: _selectedStatus,
        );
        await widget.bookshelfService.createEntry(
          userId: widget.userId,
          entry: newEntry,
        );
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on BookshelfException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final publishYear = _bookPublishYear;
    final errorMessage = _errorMessage;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar registro' : 'Adicionar à estante',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _bookTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _bookAuthorsLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (publishYear != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Publicado em $publishYear',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Status de leitura',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<ReadingStatus>(
                          segments: const [
                            ButtonSegment<ReadingStatus>(
                              value: ReadingStatus.toRead,
                              icon: Icon(Icons.schedule),
                              label: Text('Para ler'),
                            ),
                            ButtonSegment<ReadingStatus>(
                              value: ReadingStatus.read,
                              icon: Icon(Icons.check_circle_outline),
                              label: Text('Lido'),
                            ),
                          ],
                          selected: {_selectedStatus},
                          onSelectionChanged: _isSaving
                              ? null
                              : (selection) {
                                  setState(() {
                                    _selectedStatus = selection.first;
                                  });
                                },
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _noteController,
                          enabled: !_isSaving,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText:
                                'Por que merece entrar na roda de leitura?',
                            hintText:
                                'Ex.: Aborda dilemas éticos ótimos para debater no próximo encontro.',
                            alignLabelWithHint: true,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Informe por que este livro merece entrar na roda de leitura.';
                            }
                            if (trimmed.length < 5) {
                              return 'Escreva uma justificativa com pelo menos 5 caracteres.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            errorMessage,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Salvando...' : 'Salvar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
