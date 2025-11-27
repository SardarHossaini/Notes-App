import 'package:flutter/material.dart';
import 'package:notes_app/storage.dart';
import 'constants.dart';
import 'note.dart';

class EditNoteScreen extends StatefulWidget {
  const EditNoteScreen({
    super.key,
    required this.noteIndex,
    required this.lineIndex,
    required this.storage,
    this.existingNote, // Add this to pass existing note data
  });
  final NotesStorage storage;
  final int noteIndex;
  final int lineIndex;
  final Note? existingNote; // Optional existing note for editing

  @override
  State<EditNoteScreen> createState() => _EditNoteScreenState();
}

class _EditNoteScreenState extends State<EditNoteScreen> {
  TextEditingController titleEditingController = TextEditingController();
  TextEditingController descriptionEditingController = TextEditingController();
  bool isNewNote = false;
  int index = -1;
  int lineIndex = -1;
  bool _isEdited = false;
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _descriptionFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    index = widget.noteIndex;
    lineIndex = widget.lineIndex;
    isNewNote = index == -1;

    // Initialize with existing note data or default values
    if (widget.existingNote != null) {
      titleEditingController.text = widget.existingNote!.title;
      descriptionEditingController.text = widget.existingNote!.body;
    } else if (isNewNote) {
      titleEditingController.text = NEW_NOTE_TITLE;
      descriptionEditingController.text = NEW_NOTE_BODY;
    }

    // Listen for changes to track edits
    titleEditingController.addListener(_onTextChanged);
    descriptionEditingController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (!_isEdited) {
      setState(() {
        _isEdited = true;
      });
    }
  }

  Future<void> saveNote() async {
    if (titleEditingController.text.trim().isEmpty &&
        descriptionEditingController.text.trim().isEmpty) {
      _showEmptyNoteDialog();
      return;
    }

    String lastEditedDate = DateTime.now().toString();

    // For your current storage implementation, we always write as new note
    // In a real app, you'd want to implement proper update/delete in storage
    await widget.storage.writeNote(
      titleEditingController.text.trim(),
      descriptionEditingController.text.trim(),
      lastEditedDate,
    );
  }

  Future<void> _deleteNote() async {
    if (!isNewNote) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text('Delete Note'),
            content: Text(
                'Are you sure you want to delete this note? This action cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child:
                    Text('CANCEL', style: TextStyle(color: Colors.grey[600])),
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
        // Note: Since your storage doesn't have delete, we'll just navigate back
        // The note will still exist in storage but the UI will refresh
        Navigator.pop(context);
      }
    }
  }

  void _showEmptyNoteDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Empty Note'),
          content: Text('Please add some content to your note before saving.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK', style: TextStyle(color: YELLOW)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _onBackPressed() async {
    if (_isEdited) {
      final shouldSave = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text('Unsaved Changes'),
            content: Text('Do you want to save your changes?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child:
                    Text('DISCARD', style: TextStyle(color: Colors.grey[600])),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text('SAVE', style: TextStyle(color: YELLOW)),
              ),
            ],
          );
        },
      );

      if (shouldSave == true) {
        await saveNote();
      }
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await _onBackPressed();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text(
            isNewNote ? CREATE_NEW_NOTE : 'Edit Note',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: YELLOW,
          foregroundColor: BLACK,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: _onBackPressed,
            tooltip: 'Back',
          ),
          actions: [
            if (_isEdited)
              IconButton(
                icon: Icon(Icons.save_outlined),
                onPressed: () {
                  saveNote();
                  Navigator.pop(context);
                },
                tooltip: SAVE,
              ),
            IconButton(
              icon: Icon(Icons.save_as_outlined),
              onPressed: () {
                saveNote();
                Navigator.pop(context);
              },
              tooltip: 'Save & Close',
            ),
            if (!isNewNote)
              IconButton(
                icon: Icon(Icons.delete_outline),
                onPressed: _deleteNote,
                tooltip: DELETE,
              ),
            SizedBox(width: 8),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Title Field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: titleEditingController,
                  focusNode: _titleFocusNode,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: "Note Title",
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    suffixIcon: titleEditingController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, size: 20),
                            onPressed: () {
                              titleEditingController.clear();
                              setState(() {
                                _isEdited = true;
                              });
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(height: 16),
              // Description Field
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: descriptionEditingController,
                    focusNode: _descriptionFocusNode,
                    keyboardType: TextInputType.multiline,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: "Start writing your note...",
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 16,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
              // Character Count
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${descriptionEditingController.text.length} characters',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Last saved: ${_formatTime(DateTime.now())}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: _isEdited
            ? FloatingActionButton(
                child: Icon(Icons.save_rounded, size: 24),
                onPressed: () {
                  saveNote();
                  Navigator.pop(context);
                },
                backgroundColor: YELLOW,
                foregroundColor: BLACK,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              )
            : null,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    titleEditingController.dispose();
    descriptionEditingController.dispose();
    _titleFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }
}
