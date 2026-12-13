import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key});

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  final moods = [
    'Happy',
    'Calm',
    'Okay',
    'Sad',
    'Stressed',
  ];

  final textController = TextEditingController();

  String prompt = 'How are you feeling today?';
  String? selectedMood;
  String? errorMessage;

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    if (Firebase.apps.isNotEmpty) {
      loadPrompt();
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
      debugPrint('Using saved journal prompt.');
    }

    if (!mounted) return;

    final newPrompt = config.getString('journal_prompt');

    if (newPrompt.trim().isNotEmpty) {
      setState(() {
        prompt = newPrompt;
      });
    }
  }

  Future<void> logJournalSave() async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: 'journal_entry_saved',
      );
    } catch (_) {
      debugPrint('Could not record analytics event.');
    }
  }

  Future<void> saveEntry() async {
    if (isSaving) return;

    final text = textController.text.trim();

    if (selectedMood == null || text.isEmpty) {
      setState(() {
        errorMessage = 'Pick a mood and write a journal entry.';
      });

      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() {
        errorMessage = 'Please sign in again.';
      });

      return;
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('entries')
          .add({
            'text': text,
            'mood': selectedMood,
            'createdAt': FieldValue.serverTimestamp(),
          });

      unawaited(logJournalSave());

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException {
      if (!mounted) return;

      setState(() {
        isSaving = false;
        errorMessage = 'Could not save entry. Try again.';
      });
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Entry'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            prompt,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Pick a mood',
            style: TextStyle(fontSize: 18),
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            children: [
              for (final mood in moods)
                ChoiceChip(
                  label: Text(mood),
                  selected: selectedMood == mood,
                  onSelected: isSaving
                      ? null
                      : (selected) {
                          setState(() {
                            selectedMood = selected ? mood : null;
                          });
                        },
                ),
            ],
          ),

          const SizedBox(height: 20),

          TextField(
            controller: textController,
            enabled: !isSaving,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'What’s on your mind?',
              border: OutlineInputBorder(),
            ),
          ),

          if (errorMessage != null)
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),

          if (isSaving)
            const Text('Waiting for Firestore to confirm the save…'),

          const SizedBox(height: 15),

          FilledButton(
            onPressed: isSaving ? null : saveEntry,
            child: Text(
              isSaving ? 'Saving...' : 'Save Entry',
            ),
          ),
        ],
      ),
    );
  }
}