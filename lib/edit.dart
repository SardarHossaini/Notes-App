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
    this.existingNote,
  });
  final NotesStorage storage;
  final int noteIndex;
  final int lineIndex;
  final Note? existingNote;

  @override
  State<EditNoteScreen> createState() => _EditNoteScreenState();
}

class _EditNoteScreenState extends State<EditNoteScreen> {
  TextEditingController titleEditingController = TextEditingController();
  TextEditingController descriptionEditingController = TextEditingController();
  bool isNewNote = false;
  bool _isEdited = false;
  bool _isSaving = false;
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _descriptionFocusNode = FocusNode();

  // Temporary in-memory storage for testing
  static List<Map<String, String>> _temporaryNotes = [];

  @override
  void initState() {
    super.initState();
    isNewNote = widget.noteIndex == -1;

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

  // In your EditNoteScreen, update the saveNote method:

  Future<bool> saveNote() async {
    if (_isSaving) return false;

    if (titleEditingController.text.trim().isEmpty &&
        descriptionEditingController.text.trim().isEmpty) {
      _showEmptyNoteDialog();
      return false;
    }

    setState(() {
      _isSaving = true;
    });

    String lastEditedDate = DateTime.now().toIso8601String();

    try {
      if (isNewNote) {
        // Create new note - default to unpinned
        await widget.storage.writeNote(
          titleEditingController.text.trim(),
          descriptionEditingController.text.trim(),
          lastEditedDate,
          isPinned: false,
        );
      } else {
        // Update existing note - preserve pinned status
        bool currentPinnedStatus = widget.existingNote?.isPinned ?? false;
        await widget.storage.updateNote(
          widget.noteIndex,
          titleEditingController.text.trim(),
          descriptionEditingController.text.trim(),
          lastEditedDate,
          isPinned: currentPinnedStatus,
        );
      }

      _showSuccessMessage();
      return true;
    } catch (e) {
      print('Save error: $e');
      _showErrorDialog('Failed to save note: $e');
      return false;
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<bool> _saveToTemporaryStorage() async {
    try {
      String lastEditedDate = DateTime.now().toIso8601String();
      Map<String, String> newNote = {
        'title': titleEditingController.text.trim(),
        'body': descriptionEditingController.text.trim(),
        'lastEdited': lastEditedDate,
      };

      if (isNewNote) {
        _temporaryNotes.add(newNote);
      } else {
        if (widget.noteIndex < _temporaryNotes.length) {
          _temporaryNotes[widget.noteIndex] = newNote;
        } else {
          _temporaryNotes.add(newNote);
        }
      }

      _showSuccessMessage();
      return true;
    } catch (e) {
      _showErrorDialog('Failed to save note: $e');
      return false;
    }
  }

  void _showSuccessMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isNewNote
            ? 'Note created successfully!'
            : 'Note updated successfully!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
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
        try {
          setState(() {
            _isSaving = true;
          });

          // Try to delete from storage
          await widget.storage.deleteNote(widget.noteIndex);
          Navigator.pop(context, true);
        } catch (e) {
          // If storage fails, delete from temporary storage
          if (widget.noteIndex < _temporaryNotes.length) {
            _temporaryNotes.removeAt(widget.noteIndex);
          }
          Navigator.pop(context, true);
        } finally {
          setState(() {
            _isSaving = false;
          });
        }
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

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Error'),
          content: Text(message),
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
    if (_isEdited && !_isSaving) {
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
        final success = await saveNote();
        if (success) {
          Navigator.pop(context, true);
        }
      } else {
        Navigator.pop(context, false);
      }
    } else {
      Navigator.pop(context, _isEdited);
    }
  }

  Future<void> _saveAndExit() async {
    final success = await saveNote();
    if (success) {
      Navigator.pop(context, true);
    }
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
          title: _isSaving
              ? Row(
                  children: [
                    Text('Saving...'),
                    SizedBox(width: 8),
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(BLACK),
                      ),
                    ),
                  ],
                )
              : Text(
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
            onPressed: _isSaving ? null : _onBackPressed,
            tooltip: 'Back',
          ),
          actions: [
            if (_isEdited && !_isSaving)
              IconButton(
                icon: Icon(Icons.save_outlined),
                onPressed: _saveAndExit,
                tooltip: SAVE,
              ),
            IconButton(
              icon: Icon(Icons.save_as_outlined),
              onPressed: _isSaving ? null : _saveAndExit,
              tooltip: 'Save & Close',
            ),
            if (!isNewNote && !_isSaving)
              IconButton(
                icon: Icon(Icons.delete_outline),
                onPressed: _deleteNote,
                tooltip: DELETE,
              ),
            SizedBox(width: 8),
          ],
        ),
        body: _isSaving
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(YELLOW),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Saving your note...',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
            : Padding(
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
        floatingActionButton: _isEdited && !_isSaving
            ? FloatingActionButton(
                child: Icon(Icons.save_rounded, size: 24),
                onPressed: _saveAndExit,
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
