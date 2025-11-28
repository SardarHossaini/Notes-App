import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'main.dart';
import 'constants.dart';

enum NoteOption { delete, save, edit }

class Note {
  final String title;
  final String body;
  final DateTime lastEdited;
  int lineIndex;
  int index;
  bool isPinned;
  late PopupMenuButton button;
  NoteOption? selectedNoteOption;

  Note(this.title, this.body, this.lastEdited, this.lineIndex, this.index,
      {this.isPinned = false});

  Widget buildTitle(BuildContext context) => Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );

  Widget buildSubtitle(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(
          text: body,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
        TextSpan(
          style: TextStyle(
            fontStyle: FontStyle.italic,
            fontSize: 12,
            color: Colors.grey[500],
          ),
          text: "\n" +
              "Last Edit: " +
              DateFormat('yyyy-MM-dd | hh:mm a').format(lastEdited),
        )
      ]));

  Widget buildButton(BuildContext context, Function(NoteOption) onSelected) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pin Icon Button
          IconButton(
            icon: Icon(
              isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              color: isPinned ? YELLOW : Colors.grey[400],
              size: 20,
            ),
            onPressed: () {
              onSelected(NoteOption.edit); // We'll handle pin separately
            },
            tooltip: isPinned ? 'Unpin' : 'Pin',
          ),
          // More options menu
          PopupMenuButton<NoteOption>(
            icon: Icon(Icons.more_vert, size: 20, color: Colors.grey[600]),
            onSelected: (NoteOption item) {
              onSelected(item);
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<NoteOption>>[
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
      );
}
