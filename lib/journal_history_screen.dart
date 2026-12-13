import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'edit_entry_screen.dart';

class JournalHistoryScreen extends StatefulWidget {
  final String? userId;

  const JournalHistoryScreen({super.key, required this.userId});

  @override
  State<JournalHistoryScreen> createState() => _JournalHistoryScreenState();
}

class _JournalHistoryScreenState extends State<JournalHistoryScreen> {
  final storage = const FlutterSecureStorage();

  late final Stream<QuerySnapshot<Map<String, dynamic>>>? entries;

  @override
  void initState() {
    super.initState();

    final userId = widget.userId;

    if (userId == null) {
      entries = null;
      return;
    }

    entries = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('entries')
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true);
  }

  Future<void> deleteEntry(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Entry'),
          content: const Text(
            'Are you sure you want to delete this journal entry?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final oldData = document.data();
      final oldVersion = oldData['updatedAt'] ?? oldData['createdAt'];

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final current = await transaction.get(document.reference);

        if (!current.exists) return;

        final data = current.data()!;
        final version = data['updatedAt'] ?? data['createdAt'];

        if (version != oldVersion) {
          throw StateError('Entry changed. Review it before deleting.');
        }

        transaction.delete(document.reference);
      });

      try {
        await storage.delete(key: 'draft_${widget.userId}_${document.id}');
      } catch (_) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Entry deleted. Local draft cleanup failed.'),
          ),
        );
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Entry deleted.')));
    } on StateError catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } on FirebaseException {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not delete entry.')));
    }
  }

  Future<void> editEntry(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditEntryScreen(
          userId: widget.userId!,
          entryId: document.id,
          text: data['text'],
          mood: data['mood'],
          version: data['updatedAt'] ?? data['createdAt'],
        ),
      ),
    );

    if (!mounted || updated != true) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Entry updated.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Journal History')),
      body: buildHistory(),
    );
  }

  Widget buildHistory() {
    if (entries == null) {
      return const Center(child: Text('Sign in to view your journal.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: entries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load journal entries.'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data!.docs;

        if (documents.isEmpty) {
          return const Center(child: Text('No journal entries yet.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: documents.length,
          itemBuilder: (context, index) {
            final document = documents[index];
            final data = document.data();

            final time = data['createdAt'] as Timestamp?;
            final pending = document.metadata.hasPendingWrites;

            String date = 'Waiting to sync';

            if (time != null) {
              final localDate = time.toDate().toLocal();

              date = MaterialLocalizations.of(context)
                  .formatMediumDate(localDate);
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 15),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['mood'],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(date),

                    const SizedBox(height: 12),

                    Text(data['text'], style: const TextStyle(fontSize: 16)),

                    if (data['updatedAt'] != null)
                      const Text(
                        'Edited',
                        style: TextStyle(color: Colors.grey),
                      ),

                    if (pending) const Text('Waiting to sync'),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'Edit entry',
                          icon: const Icon(Icons.edit, color: Colors.teal),
                          onPressed: pending || time == null
                              ? null
                              : () => editEntry(document),
                        ),

                        IconButton(
                          tooltip: 'Delete entry',
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: pending || time == null
                              ? null
                              : () => deleteEntry(document),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
