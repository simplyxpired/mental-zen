import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EditEntryScreen extends StatefulWidget {
  final String userId;
  final String entryId;
  final String text;
  final String mood;
  final Timestamp version;

  const EditEntryScreen({
    super.key,
    required this.userId,
    required this.entryId,
    required this.text,
    required this.mood,
    required this.version,
  });

  @override
  State<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends State<EditEntryScreen> {
  final storage = const FlutterSecureStorage();

  final moods = ['Happy', 'Calm', 'Okay', 'Sad', 'Stressed'];

  late TextEditingController textController;
  late String selectedMood;

  bool saving = false;
  bool loading = true;
  String message = '';

  Future<void> draftQueue = Future.value();

  String get draftKey => 'draft_${widget.userId}_${widget.entryId}';

  String get version =>
      '${widget.version.seconds}_${widget.version.nanoseconds}';

  @override
  void initState() {
    super.initState();

    textController = TextEditingController(text: widget.text);
    selectedMood = widget.mood;

    loadDraft();
  }

  Future<void> loadDraft() async {
    try {
      final savedDraft = await storage.read(key: draftKey);

      if (!mounted || savedDraft == null) return;

      final draft = jsonDecode(savedDraft) as Map<String, dynamic>;

      if (draft['version'] != version) {
        final restore = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) {
            return AlertDialog(
              title: const Text('Entry changed'),
              content: SingleChildScrollView(
                child: Text(
                  'The saved entry has changed.\n\n'
                  'Current entry:\n${widget.text}\n\n'
                  'Your draft:\n${draft['text']}',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Discard Draft'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Restore Draft'),
                ),
              ],
            );
          },
        );

        if (!mounted) return;

        if (restore == null) {
          Navigator.pop(context);
          return;
        }

        if (!restore) {
          await storage.delete(key: draftKey);
          return;
        }
      }

      textController.text = draft['text'] as String;
      selectedMood = draft['mood'] as String;
      message = 'Your unfinished draft was restored.';
    } catch (_) {
      message = 'Could not restore your draft.';
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void saveDraft() {
    final draft = jsonEncode({
      'text': textController.text,
      'mood': selectedMood,
      'version': version,
    });

    draftQueue = draftQueue.then((_) async {
      try {
        await storage.write(key: draftKey, value: draft);

        if (mounted && !saving) {
          setState(() => message = 'Draft saved on this device.');
        }
      } catch (_) {
        if (mounted) {
          setState(() => message = 'Could not save draft.');
        }
      }
    });
  }

  Future<void> updateEntry() async {
    if (saving) return;

    final text = textController.text.trim();

    if (text.isEmpty) {
      setState(() => message = 'Your entry cannot be empty.');
      return;
    }

    if (FirebaseAuth.instance.currentUser?.uid != widget.userId) {
      setState(() => message = 'Please sign in again.');
      return;
    }

    setState(() {
      saving = true;
      message = '';
    });

    final database = FirebaseFirestore.instance;

    final entry = database
        .collection('users')
        .doc(widget.userId)
        .collection('entries')
        .doc(widget.entryId);

    try {
      await database.runTransaction((transaction) async {
        final document = await transaction.get(entry);

        if (!document.exists) {
          throw StateError('This entry was already deleted.');
        }

        final data = document.data()!;
        final currentVersion = data['updatedAt'] ?? data['createdAt'];

        if (currentVersion != widget.version) {
          throw StateError(
            'This entry changed somewhere else. '
            'Reopen it to review your draft.',
          );
        }

        transaction.update(entry, {
          'text': text,
          'mood': selectedMood,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      await draftQueue;

      try {
        await storage.delete(key: draftKey);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Entry updated. Local draft cleanup failed.'),
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() => message = error.message);
      }
    } on FirebaseException {
      if (mounted) {
        setState(() {
          message = 'Update failed. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit Entry')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'How were you feeling?',
                    style: TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 8,
                    children: [
                      for (final mood in moods)
                        ChoiceChip(
                          label: Text(mood),
                          selected: selectedMood == mood,
                          onSelected: saving
                              ? null
                              : (selected) {
                                  setState(() {
                                    selectedMood = mood;
                                  });

                                  saveDraft();
                                },
                        ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  TextField(
                    controller: textController,
                    enabled: !saving,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 2000,
                    onChanged: (value) => saveDraft(),
                    decoration: const InputDecoration(
                      labelText: 'Journal Entry',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(message),

                  const SizedBox(height: 15),

                  FilledButton(
                    onPressed: saving ? null : updateEntry,
                    child: Text(saving ? 'Saving...' : 'Save Changes'),
                  ),
                ],
              ),
      ),
    );
  }
}
