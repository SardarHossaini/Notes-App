import 'dart:convert';
import 'note.dart';

class NotesStorage {
  // Temporary in-memory storage
  static List<Map<String, dynamic>> _temporaryNotes = [];
  static int _noteCounter = 0;

  Future<void> writeNote(String title, String description, String lastEdited,
      {bool isPinned = false}) async {
    // Add note to temporary storage
    _temporaryNotes.add({
      'id': _noteCounter++,
      'title': title,
      'body': description,
      'lastEdited': lastEdited,
      'isPinned': isPinned,
    });

    print(
        'Note saved to temporary storage. Total notes: ${_temporaryNotes.length}');
  }

  Future<List<Note>> readNotes() async {
    try {
      // If no notes exist, create some sample data
      if (_temporaryNotes.isEmpty) {
        _temporaryNotes.addAll([
          {
            'id': 0,
            'title': 'Welcome to Notes App!',
            'body':
                'This is your first note. Tap the + button to create more notes.',
            'lastEdited': DateTime.now().toIso8601String(),
            'isPinned': true,
          },
          {
            'id': 1,
            'title': 'Shopping List',
            'body': 'Milk, Eggs, Bread, Fruits',
            'lastEdited':
                DateTime.now().subtract(Duration(hours: 2)).toIso8601String(),
            'isPinned': false,
          },
        ]);
        _noteCounter = 2;
      }

      // Convert temporary storage to Note objects
      List<Note> notes = [];

      for (int i = 0; i < _temporaryNotes.length; i++) {
        var noteData = _temporaryNotes[i];
        notes.add(Note(
          noteData['title'] ?? '',
          noteData['body'] ?? '',
          DateTime.parse(noteData['lastEdited']),
          -1,
          i,
          isPinned: noteData['isPinned'] ?? false,
        ));
      }

      print('Loaded ${notes.length} notes from temporary storage');
      return notes;
    } catch (e) {
      print('Error reading from temporary storage: $e');
      return [];
    }
  }

  Future<void> updateNote(
      int index, String title, String body, String lastEdited,
      {bool isPinned = false}) async {
    if (index >= 0 && index < _temporaryNotes.length) {
      _temporaryNotes[index] = {
        'id': _temporaryNotes[index]['id'],
        'title': title,
        'body': body,
        'lastEdited': lastEdited,
        'isPinned': isPinned,
      };
      print('Note updated in temporary storage');
    }
  }

  Future<void> deleteNote(int index) async {
    if (index >= 0 && index < _temporaryNotes.length) {
      _temporaryNotes.removeAt(index);
      print(
          'Note deleted from temporary storage. Remaining: ${_temporaryNotes.length}');
    }
  }

  Future<void> rewriteAllNotes(List<Note> notes) async {
    // Clear existing notes
    _temporaryNotes.clear();

    // Add all notes back
    for (int i = 0; i < notes.length; i++) {
      _temporaryNotes.add({
        'id': i,
        'title': notes[i].title,
        'body': notes[i].body,
        'lastEdited': notes[i].lastEdited.toIso8601String(),
        'isPinned': notes[i].isPinned,
      });
    }

    print(
        'All notes rewritten in temporary storage. Total: ${_temporaryNotes.length}');
  }
}
