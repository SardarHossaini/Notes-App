import 'package:flutter/material.dart';
import 'package:notes_app/edit.dart';
import 'package:notes_app/note.dart';
import 'constants.dart';
import 'storage.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title, required this.storage});
  final String title;
  final NotesStorage storage;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Note> notes = [];
  List<Note> filteredNotes = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    initializeNotesList();
  }

  void rebuild() {
    setState(() {
      initializeNotesList();
    });
  }

  Future<void> initializeNotesList() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Note> notesFromFile = await widget.storage.readNotes();
      print('Loaded ${notesFromFile.length} notes from storage'); // Debug print

      // Sort notes: pinned first, then by last edited date
      notesFromFile.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return b.lastEdited.compareTo(a.lastEdited);
      });

      setState(() {
        notes = notesFromFile;
        filteredNotes = notesFromFile;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading notes: $e');
      setState(() {
        notes = [];
        filteredNotes = [];
        _isLoading = false;
      });
    }
  }

  void _filterNotes(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredNotes = notes;
        _isSearching = false;
      } else {
        filteredNotes = notes.where((note) {
          return note.title.toLowerCase().contains(query.toLowerCase()) ||
              note.body.toLowerCase().contains(query.toLowerCase());
        }).toList();
        _isSearching = true;
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _filterNotes('');
  }

  void _handleNoteAction(Note note, NoteOption action) async {
    final index = notes.indexOf(note);

    switch (action) {
      case NoteOption.edit:
        _openNote(note, index);
        break;
      case NoteOption.delete:
        _deleteNote(note, index);
        break;
      case NoteOption.save:
        // Not used in this context
        break;
    }
  }

  Future<void> _togglePin(Note note, int index) async {
    try {
      // Create updated note with toggled pin status
      Note updatedNote = Note(
        note.title,
        note.body,
        note.lastEdited,
        note.lineIndex,
        note.index,
        isPinned: !note.isPinned,
      );

      // Update in storage
      await widget.storage.updateNote(
        index,
        updatedNote.title,
        updatedNote.body,
        updatedNote.lastEdited.toIso8601String(),
        isPinned: updatedNote.isPinned,
      );

      // Reload the list to get the updated sorted order
      await initializeNotesList();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(updatedNote.isPinned ? 'Note pinned' : 'Note unpinned'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error pinning note: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pin note'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteNote(Note note, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Note'),
          content: Text(
              'Are you sure you want to delete "${note.title}"? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('CANCEL', style: TextStyle(color: Colors.grey[600])),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('DELETE', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await widget.storage.deleteNote(index);
        rebuild();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Note deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        print('Error deleting note: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete note'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Separate pinned and unpinned notes
    final pinnedNotes = filteredNotes.where((note) => note.isPinned).toList();
    final unpinnedNotes =
        filteredNotes.where((note) => !note.isPinned).toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: _isSearching
            ? Text('${filteredNotes.length} notes found')
            : Text(widget.title),
        backgroundColor: YELLOW,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_outlined),
            onPressed: () {
              // Handle notifications
            },
            tooltip: REMINDER,
          ),
          PopupMenuButton(
            icon: Icon(Icons.more_vert),
            tooltip: MORE,
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: SETTINGS,
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20),
                    SizedBox(width: 8),
                    Text(SETTINGS),
                  ],
                ),
              ),
            ],
            onSelected: (String item) {
              // open settings screen
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(YELLOW),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading your notes...',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: <Widget>[
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: SearchBar(
                      controller: _searchController,
                      hintText: "Search your notes...",
                      onChanged: _filterNotes,
                      leading: Icon(Icons.search, color: Colors.grey[600]),
                      trailing: _searchController.text.isNotEmpty
                          ? [
                              IconButton(
                                icon: Icon(Icons.clear, size: 20),
                                onPressed: _clearSearch,
                              )
                            ]
                          : null,
                      elevation: MaterialStateProperty.all(0),
                      backgroundColor:
                          MaterialStateProperty.all(Colors.transparent),
                      shape: MaterialStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                ),

                // Notes Count
                if (!_isSearching)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${notes.length} ${notes.length == 1 ? 'note' : 'notes'} • ${pinnedNotes.length} pinned',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),

                // Notes List
                Expanded(
                  child: filteredNotes.isEmpty
                      ? _buildEmptyState()
                      : ListView(
                          physics: BouncingScrollPhysics(),
                          children: [
                            // Pinned Notes Section
                            if (pinnedNotes.isNotEmpty) ...[
                              Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 8),
                                child: Text(
                                  'PINNED',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[500],
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              ...pinnedNotes
                                  .map((note) => _buildNoteCard(note)),
                              Divider(height: 20),
                            ],

                            // Other Notes Section
                            if (unpinnedNotes.isNotEmpty) ...[
                              if (pinnedNotes.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 8),
                                  child: Text(
                                    'OTHERS',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[500],
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ...unpinnedNotes
                                  .map((note) => _buildNoteCard(note)),
                            ],
                          ],
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add, size: 28),
        tooltip: CREATE_NEW_NOTE,
        onPressed: createNewNote,
        backgroundColor: YELLOW,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 4,
      ),
    );
  }

  Widget _buildNoteCard(Note note) {
    final index = notes.indexOf(note);

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: note.isPinned ? Border.all(color: YELLOW, width: 2) : null,
        ),
        child: ListTile(
          contentPadding: EdgeInsets.all(16),
          leading: note.isPinned
              ? Icon(Icons.push_pin, color: YELLOW, size: 20)
              : null,
          title: note.buildTitle(context),
          subtitle: note.buildSubtitle(context),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pin Button
              IconButton(
                icon: Icon(
                  note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: note.isPinned ? YELLOW : Colors.grey[400],
                  size: 20,
                ),
                onPressed: () => _togglePin(note, index),
                tooltip: note.isPinned ? 'Unpin' : 'Pin',
              ),
              // More Options Menu
              PopupMenuButton<NoteOption>(
                icon: Icon(Icons.more_vert, size: 20, color: Colors.grey[600]),
                onSelected: (NoteOption item) => _handleNoteAction(note, item),
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<NoteOption>>[
                  PopupMenuItem<NoteOption>(
                    value: NoteOption.edit,
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20, color: Colors.grey[600]),
                        SizedBox(width: 8),
                        Text(EDIT),
                      ],
                    ),
                  ),
                  PopupMenuItem<NoteOption>(
                    value: NoteOption.delete,
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 20, color: Colors.red),
                        SizedBox(width: 8),
                        Text(DELETE, style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          onTap: () => _openNote(note, index),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.note_add_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16),
          Text(
            _isSearching ? 'No notes found' : 'No notes yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
          ),
          SizedBox(height: 8),
          Text(
            _isSearching
                ? 'Try different keywords'
                : 'Tap the + button to create your first note',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[400],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _openNote(Note note, int index) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditNoteScreen(
          noteIndex: index,
          lineIndex: 0,
          storage: widget.storage,
          existingNote: note,
        ),
      ),
    );

    if (result == true) {
      rebuild();
    }
  }

  Future<void> createNewNote() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditNoteScreen(
          noteIndex: -1,
          lineIndex: 0,
          storage: widget.storage,
        ),
      ),
    );

    if (result == true) {
      rebuild();
    }
  }
}
