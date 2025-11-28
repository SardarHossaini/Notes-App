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

  // Add this to your HomePage
  List<Note> _temporaryNotes = [];

  Future<void> initializeNotesList() async {
    try {
      List<Note> notesFromFile = await widget.storage.readNotes();
      setState(() {
        notes = notesFromFile;
        filteredNotes = notesFromFile;
      });
    } catch (e) {
      print('Failed to load from storage: $e');
      // Use empty list if storage fails
      setState(() {
        notes = _temporaryNotes;
        filteredNotes = _temporaryNotes;
      });
    }
  }

  void _filterNotes(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredNotes = notes;
        _isSearching = false;
      } else {
        // Use the buildTitle and buildSubtitle methods to search in note content
        filteredNotes = notes.where((note) {
          final title = _getNoteTitle(note);
          final subtitle = _getNoteSubtitle(note);
          return title.toLowerCase().contains(query.toLowerCase()) ||
              subtitle.toLowerCase().contains(query.toLowerCase());
        }).toList();
        _isSearching = true;
      }
    });
  }

  String _getNoteTitle(Note note) {
    // Extract title from the note's buildTitle method
    final titleWidget = note.buildTitle(context);
    if (titleWidget is Text) {
      return titleWidget.data ?? '';
    }
    return '';
  }

  String _getNoteSubtitle(Note note) {
    // Extract subtitle from the note's buildSubtitle method
    final subtitleWidget = note.buildSubtitle(context);
    if (subtitleWidget is Text) {
      return subtitleWidget.data ?? '';
    }
    return '';
  }

  void _clearSearch() {
    _searchController.clear();
    _filterNotes('');
  }

  @override
  Widget build(BuildContext context) {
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
      body: Column(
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
                backgroundColor: MaterialStateProperty.all(Colors.transparent),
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${notes.length} ${notes.length == 1 ? 'note' : 'notes'}',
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
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ListView.separated(
                      itemCount: filteredNotes.length,
                      physics: BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        final item = filteredNotes[index];
                        return _buildNoteCard(item, index);
                      },
                      separatorBuilder: (BuildContext context, int index) {
                        return SizedBox(height: 8);
                      },
                    ),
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

  Widget _buildNoteCard(Note note, int index) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          contentPadding: EdgeInsets.all(16),
          title: note.buildTitle(context),
          subtitle: note.buildSubtitle(context),
          trailing: IconButton(
            icon: Icon(Icons.chevron_right, color: Colors.grey[400]),
            onPressed: () => _openNote(note, index),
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

  // In your HomePage, update the methods:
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

    // Only rebuild if changes were made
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

    // Only rebuild if a note was actually created
    if (result == true) {
      rebuild();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
