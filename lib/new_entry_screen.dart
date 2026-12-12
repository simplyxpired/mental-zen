import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key});

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  static const _moods = ['Happy', 'Calm', 'Okay', 'Sad', 'Stressed'];

  final _text = TextEditingController();
  String? _mood;
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;

    final text = _text.text.trim();
    final mood = _mood;
    final user = FirebaseAuth.instance.currentUser;

    if (mood == null || text.isEmpty) {
      setState(() => _error = 'Pick a mood and write a journal entry.');
      return;
    }
    if (user == null) {
      setState(() => _error = 'Sign in again to save your entry.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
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
        _saving = false;
        _error = 'Could not save your entry. Try again.';
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Entry')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Pick a mood', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final mood in _moods)
                ChoiceChip(
                  label: Text(mood),
                  selected: _mood == mood,
                  onSelected: _saving
                      ? null
                      : (selected) =>
                            setState(() => _mood = selected ? mood : null),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            enabled: !_saving,
            minLines: 4,
            maxLines: 8,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'What’s on your mind?',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_saving)
            const Text('Waiting for Firestore to confirm the save…'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save Entry'),
          ),
        ],
      ),
    );
  }
}