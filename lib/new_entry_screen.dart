import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class JournalTheme {
  const JournalTheme(this.name, this.matchedWords);

  final String name;
  final List<String> matchedWords;
}

JournalTheme? suggestJournalTheme(String text) {
  const themeWords = {
    'School': ['class', 'exam', 'homework', 'study'],
    'Sleep': ['sleep', 'tired', 'bed', 'rest'],
    'Social': ['friend', 'friends', 'family', 'party'],
  };

  final words = RegExp(r'[a-z]+')
      .allMatches(text.toLowerCase())
      .map((match) => match.group(0)!)
      .toSet();

  JournalTheme? bestTheme;
  var bestScore = 0;
  var hasTie = false;

  for (final theme in themeWords.entries) {
    final matches = theme.value.where(words.contains).toList();

    if (matches.length > bestScore) {
      bestScore = matches.length;
      bestTheme = JournalTheme(theme.key, matches);
      hasTie = false;
    } else if (matches.isNotEmpty && matches.length == bestScore) {
      hasTie = true;
    }
  }

  if (hasTie) return null;
  return bestTheme;
}

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key});

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  static const moods = ['Happy', 'Calm', 'Okay', 'Sad', 'Stressed'];
  static const defaultPrompt = 'How are you feeling today?';

  final textController = TextEditingController();
  String prompt = defaultPrompt;
  String? selectedMood;
  String? errorMessage;
  String? themeMessage;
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
      // The last activated prompt is still available if the fetch fails.
    }

    if (!mounted) return;

    final newPrompt = config.getString('journal_prompt').trim();
    if (newPrompt.isNotEmpty) {
      setState(() => prompt = newPrompt);
    }
  }

  void checkTheme() {
    final theme = suggestJournalTheme(textController.text);

    setState(() {
      if (theme == null) {
        themeMessage = 'No clear theme yet.';
      } else {
        final words = theme.matchedWords.join(', ');
        themeMessage = 'Suggested theme: ${theme.name} (matched: $words)';
      }
    });
  }

  Future<void> saveEntry() async {
    if (isSaving) return;

    final text = textController.text.trim();
    final mood = selectedMood;

    if (mood == null || text.isEmpty) {
      setState(() => errorMessage = 'Pick a mood and write a journal entry.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => errorMessage = 'Sign in again to save your entry.');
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
            'mood': mood,
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseException {
      if (!mounted) return;

      setState(() {
        isSaving = false;
        errorMessage = 'Could not save your entry. Try again.';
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
      appBar: AppBar(title: const Text('New Entry')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          Text('Pick a mood', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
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
                          setState(() => selectedMood = selected ? mood : null);
                        },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: textController,
            enabled: !isSaving,
            minLines: 4,
            maxLines: 8,
            maxLength: 2000,
            onChanged: (_) {
              if (themeMessage != null) {
                setState(() => themeMessage = null);
              }
            },
            decoration: const InputDecoration(
              labelText: 'What’s on your mind?',
              border: OutlineInputBorder(),
            ),
          ),
          OutlinedButton(
            onPressed: isSaving ? null : checkTheme,
            child: const Text('Check Theme'),
          ),
          if (themeMessage != null) Text(themeMessage!),
          if (errorMessage != null)
            Text(
              errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (isSaving)
            const Text('Waiting for Firestore to confirm the save…'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: isSaving ? null : saveEntry,
            child: Text(isSaving ? 'Saving…' : 'Save Entry'),
          ),
        ],
      ),
    );
  }
}
