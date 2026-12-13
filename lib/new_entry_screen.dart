import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key});

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  final storage = const FlutterSecureStorage();
  final textController = TextEditingController();

  final moods = ['Happy', 'Calm', 'Okay', 'Sad', 'Stressed'];

  String prompt = 'How are you feeling today?';

  String? selectedMood;
  String? errorMessage;
  String? userId;
  String? entryId;

  String draftMessage = '';

  bool isSaving = false;
  bool loadingDraft = false;
  bool draftReadFailed = false;

  Future<void> draftQueue = Future.value();

  String get draftKey => 'draft_${userId}_new';

  @override
  void initState() {
    super.initState();

    if (Firebase.apps.isNotEmpty) {
      userId = FirebaseAuth.instance.currentUser?.uid;

      loadPrompt();

      if (userId != null) {
        loadingDraft = true;
        loadDraft();
      }
    }
  }

  Future<void> loadPrompt() async {
    final config = FirebaseRemoteConfig.instance;

    try {
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );

      await config.fetchAndActivate();
    } on FirebaseException {
      debugPrint('Using saved prompt.');
    }

    if (!mounted) return;

    final savedPrompt = config.getString('journal_prompt');

    if (savedPrompt.trim().isNotEmpty) {
      setState(() {
        prompt = savedPrompt;
      });
    }
  }

  Future<void> loadDraft() async {
    try {
      final saved = await storage.read(key: draftKey);

      if (!mounted || saved == null) return;

      final draft = jsonDecode(saved) as Map<String, dynamic>;

      textController.text = draft['text'] as String;

      if (moods.contains(draft['mood'])) {
        selectedMood = draft['mood'] as String;
      }

      entryId = draft['entryId'] as String?;

      draftMessage = 'Your previous draft was restored.';
    } catch (_) {
      draftReadFailed = true;
      errorMessage = 'Could not restore your draft. Try reopening this page.';
    } finally {
      if (mounted) {
        setState(() {
          loadingDraft = false;
        });
      }
    }
  }

  void saveDraft() {
    if (userId == null || loadingDraft || draftReadFailed) {
      return;
    }

    final text = textController.text;

    final draft = jsonEncode({
      'text': text,
      'mood': selectedMood,
      'entryId': entryId,
    });

    final empty = text.isEmpty && selectedMood == null;

    draftQueue = draftQueue.then((_) async {
      try {
        if (empty) {
          await storage.delete(key: draftKey);
        } else {
          await storage.write(key: draftKey, value: draft);
        }

        if (!mounted || isSaving) return;

        setState(() {
          draftMessage = empty ? '' : 'Draft saved on this device.';
        });
      } catch (_) {
        if (!mounted) return;

        setState(() {
          draftMessage = 'Could not save draft.';
        });
      }
    });
  }

  Future<void> logJournalSave() async {
    try {
      await FirebaseAnalytics.instance.logEvent(name: 'journal_entry_saved');
    } catch (_) {
      debugPrint('Could not record Analytics event.');
    }
  }

  Future<void> saveEntry() async {
    if (isSaving || loadingDraft || draftReadFailed) return;

    final text = textController.text.trim();
    final mood = selectedMood;

    if (mood == null || text.isEmpty) {
      setState(() {
        errorMessage = 'Pick a mood and write a journal entry.';
      });

      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != userId) {
      setState(() {
        errorMessage = 'Please sign in again.';
      });

      return;
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    final database = FirebaseFirestore.instance;

    final entries = database
        .collection('users')
        .doc(user.uid)
        .collection('entries');

    entryId ??= entries.doc().id;

    final document = entries.doc(entryId);

    try {
      await draftQueue;

      await storage.write(
        key: draftKey,
        value: jsonEncode({'text': text, 'mood': mood, 'entryId': entryId}),
      );

      final created = await database.runTransaction<bool>((transaction) async {
        final existing = await transaction.get(document);

        if (existing.exists) {
          final data = existing.data()!;

          if (data['text'] == text && data['mood'] == mood) {
            return false;
          }

          throw StateError(
            'A different entry was already saved. '
            'Review your journal history before trying again.',
          );
        }

        transaction.set(document, {
          'text': text,
          'mood': mood,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return true;
      });

      if (created) {
        unawaited(logJournalSave());
      }

      try {
        await storage.delete(key: draftKey);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Entry saved, but draft cleanup failed.'),
            ),
          );
        }
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } on StateError catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.message;
      });
    } on FirebaseException {
      if (!mounted) return;

      setState(() {
        errorMessage =
            'Could not save to Firebase. '
            'Your draft is saved on this device. '
            'Check your connection and try again.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        errorMessage =
            'Could not save your entry. '
            'Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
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
    final disabled = isSaving || loadingDraft || draftReadFailed;

    return PopScope(
      canPop: !isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('New Entry')),

        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              prompt,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            const Text('Pick a mood', style: TextStyle(fontSize: 18)),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              children: [
                for (final mood in moods)
                  ChoiceChip(
                    label: Text(mood),
                    selected: selectedMood == mood,
                    onSelected: disabled
                        ? null
                        : (selected) {
                            setState(() {
                              selectedMood = selected ? mood : null;
                            });

                            saveDraft();
                          },
                  ),
              ],
            ),

            const SizedBox(height: 20),

            TextField(
              controller: textController,
              enabled: !disabled,
              minLines: 5,
              maxLines: 10,
              maxLength: 2000,
              onChanged: (value) {
                saveDraft();
              },
              decoration: const InputDecoration(
                labelText: 'What’s on your mind?',
                border: OutlineInputBorder(),
              ),
            ),

            if (loadingDraft) const LinearProgressIndicator(),

            if (draftMessage.isNotEmpty)
              Text(draftMessage, style: const TextStyle(color: Colors.teal)),

            const SizedBox(height: 10),

            if (errorMessage != null)
              Text(errorMessage!, style: const TextStyle(color: Colors.red)),

            if (isSaving) const Text('Saving your journal entry...'),

            const SizedBox(height: 15),

            FilledButton(
              onPressed: disabled ? null : saveEntry,
              child: Text(isSaving ? 'Saving...' : 'Save Entry'),
            ),
          ],
        ),
      ),
    );
  }
}
