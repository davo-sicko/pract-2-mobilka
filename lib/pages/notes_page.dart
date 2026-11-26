
import 'package:flutter/material.dart';

import '../core/locator.dart';
import '../services/notes_store.dart';
import '../services/text_service.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final TextEditingController _controller =
      TextEditingController();

  final NotesStore _store = getIt<NotesStore>();

  final TextService _textService = getIt<TextService>();

  int? _editingId;
  bool _loading = false;

  void _saveNote() {
    final text = _controller.text.trim();

    if (text.isEmpty) return;

    if (_editingId == null) {
      _store.add(text);
    } else {
      _store.update(_editingId!, text);
    }

    setState(() {
      _editingId = null;
      _controller.clear();
    });
  }

  Future<void> _showNote(Note note) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Expanded(
                child: Text('Просмотр заметки'),
              ),
              if (note.isImportant)
                const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),
            ],
          ),
          content: SingleChildScrollView(
            child: SelectableText(note.text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Закрыть'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editNote(Note note) async {
    final editController =
        TextEditingController(text: note.text);

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Редактирование заметки'),
          content: TextField(
            controller: editController,
            autofocus: true,
            maxLines: 5,
            minLines: 1,
            decoration: const InputDecoration(
              hintText: 'Введите новый текст',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  editController.text.trim(),
                );
              },
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    editController.dispose();

    if (result != null && result.isNotEmpty && mounted) {
      _store.update(note.id, result);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Заметка обновлена'),
        ),
      );
    }
  }
  void _deleteNote(int id) {
    _store.remove(id);

    if (_editingId == id) {
      setState(() {
        _editingId = null;
        _controller.clear();
      });
    }
  }


  void _cancelEdit() {
    setState(() {
      _editingId = null;
      _controller.clear();
    });
  }


  Future<bool> _confirmSwipe(
    Note note,
    DismissDirection direction,
  ) async {

    if (direction == DismissDirection.startToEnd) {
      if (note.isImportant) {
        _store.restore(note.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Статус заметки восстановлен',
            ),
          ),
        );
      }


      return false;
    }


    return direction == DismissDirection.endToStart;
  }


  Future<void> _appendFromNetwork(
    Future<String> Function() loader,
  ) async {
    setState(() {
      _loading = true;
    });

    try {
      final text = await loader();

      if (!mounted) return;

      setState(() {
        final current = _controller.text.trim();

        _controller.text = current.isEmpty
            ? text
            : '$current\n$text';
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Заметки'),
        centerTitle: true,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: _controller,
              maxLines: null,
              decoration: const InputDecoration(
                hintText: 'Введите текст заметки',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _saveNote,
                  child: Text(
                    _editingId == null
                        ? 'Сохранить'
                        : 'Изменить',
                  ),
                ),

                if (_editingId != null)
                  OutlinedButton(
                    onPressed: _cancelEdit,
                    child: const Text('Отмена'),
                  ),

                OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _appendFromNetwork(
                            _textService.randomFact,
                          ),
                  icon: const Icon(
                    Icons.lightbulb_outline,
                  ),
                  label: const Text('Добавить факт'),
                ),

                OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _appendFromNetwork(
                            _textService.randomJoke,
                          ),
                  icon: const Icon(
                    Icons.emoji_emotions_outlined,
                  ),
                  label: const Text('Добавить шутку'),
                ),
              ],
            ),

            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(),
              ),

            const SizedBox(height: 10),

            Expanded(
              child: ListenableBuilder(
                listenable: _store,

                builder: (context, child) {
                  final notes = _store.notes;

                  if (notes.isEmpty) {
                    return const Center(
                      child: Text('Заметок пока нет'),
                    );
                  }

                  return ListView.builder(
                    itemCount: notes.length,

                    itemBuilder: (context, index) {
                      final note = notes[index];

                      return Dismissible(
                        key: ValueKey(note.id),

                        direction: DismissDirection.horizontal,

                        confirmDismiss: (direction) =>
                            _confirmSwipe(note, direction),

                        onDismissed: (direction) {
                          if (direction ==
                              DismissDirection.endToStart) {
                            _deleteNote(note.id);

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Заметка удалена',
                                ),
                              ),
                            );
                          }
                        },

                        background: Container(
                          margin: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.undo,
                                color: Colors.white,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Обычная',
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),

                        secondaryBackground: Container(
                          margin: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisAlignment:
                                MainAxisAlignment.end,
                            children: [
                              Text(
                                'Удалить',
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),

                        child: GestureDetector(
                          onDoubleTap: () {
                            _store.toggleImportant(note.id);
                          },

                          onLongPress: () {
                            _editNote(note);
                          },

                          child: Card(
                            color: note.isImportant
                                ? Colors.amber.shade100
                                : null,

                            child: ListTile(
                              onTap: () {
                                _showNote(note);
                              },

                              leading: note.isImportant
                                  ? const Icon(
                                      Icons.star,
                                      color: Colors.amber,
                                    )
                                  : const Icon(
                                      Icons.note_outlined,
                                    ),

                              title: Text(
                                note.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),

                              subtitle: Text(
                                note.isImportant
                                    ? 'Важная заметка'
                                    : 'Нажмите для просмотра',
                              ),

                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _editNote(note);
                                  }

                                  if (value == 'delete') {
                                    _deleteNote(note.id);
                                  }

                                  if (value == 'important') {
                                    _store.toggleImportant(
                                      note.id,
                                    );
                                  }
                                },

                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Редактировать'),
                                  ),

                                  PopupMenuItem(
                                    value: 'important',
                                    child: Text(
                                      note.isImportant
                                          ? 'Снять важность'
                                          : 'Отметить важной',
                                    ),
                                  ),

                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Удалить'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
