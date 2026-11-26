import 'package:flutter/foundation.dart';

class Note {
  Note({
    required this.id,
    required this.text,
    this.isImportant = false,
  });

  final int id;
  String text;
  bool isImportant;
}

class NotesStore extends ChangeNotifier {
  final List<Note> _notes = [];

  int _nextId = 0;

  List<Note> get notes => List.unmodifiable(_notes);

  void add(String text) {
    _notes.add(
      Note(
        id: _nextId++,
        text: text,
      ),
    );

    notifyListeners();
  }

  void update(int id, String text) {
    final index = _notes.indexWhere((note) => note.id == id);

    if (index == -1) return;

    _notes[index].text = text;
    notifyListeners();
  }

  void toggleImportant(int id) {
    final index = _notes.indexWhere((note) => note.id == id);

    if (index == -1) return;

    _notes[index].isImportant =
        !_notes[index].isImportant;

    notifyListeners();
  }

  void restore(int id) {
    final index = _notes.indexWhere((note) => note.id == id);

    if (index == -1) return;

    _notes[index].isImportant = false;

    notifyListeners();
  }

  void remove(int id) {
    _notes.removeWhere((note) => note.id == id);

    notifyListeners();
  }
}
