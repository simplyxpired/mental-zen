import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'notification_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final auth = FirebaseAuth.instance;
  final database = FirebaseFirestore.instance;
  final storage = const FlutterSecureStorage();

  final passwordController = TextEditingController();

  bool deleting = false;
  String message = '';

  Future<void> confirmDelete() async {
    if (deleting) return;

    if (passwordController.text.isEmpty) {
      setState(() {
        message = 'Enter your password first.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Account'),
          content: const Text(
            'This will permanently delete your account, '
            'journal entries and saved preferences on this device. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Delete Account',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await deleteAccount();
    }
  }

  Future<void> deleteAccount() async {
    final user = auth.currentUser;

    if (user == null || user.email == null) {
      setState(() {
        message = 'Please sign in again.';
      });
      return;
    }

    setState(() {
      deleting = true;
      message = 'Checking your password...';
    });

    bool deletionStarted = false;

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: passwordController.text,
      );

      await user.reauthenticateWithCredential(credential);

      if (auth.currentUser?.uid != user.uid) {
        throw StateError('Account changed.');
      }

      if (mounted) {
        setState(() {
          message = 'Deleting your saved data...';
        });
      }

      final entries = database
          .collection('users')
          .doc(user.uid)
          .collection('entries');

      await NotificationService().cancelReminder();

      deletionStarted = true;

      // Delete entries in small groups.
      while (true) {
        final documents = await entries
            .limit(100)
            .get(const GetOptions(source: Source.server));

        if (documents.docs.isEmpty) {
          break;
        }

        final batch = database.batch();

        for (final document in documents.docs) {
          batch.delete(document.reference);
        }

        await batch.commit();
      }

      await storage.delete(key: 'favorites_${user.uid}');

      await storage.delete(key: 'reminders_${user.uid}');

      final savedData = await storage.readAll();

      for (final key in savedData.keys) {
        if (key.startsWith('draft_${user.uid}_')) {
          await storage.delete(key: key);
        }
      }

      await user.delete();

      if (!mounted) return;

      Navigator.of(context).popUntil((route) => route.isFirst);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted successfully.')),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      setState(() {
        switch (error.code) {
          case 'wrong-password':
          case 'invalid-credential':
            message = 'Incorrect password.';
            break;

          case 'network-request-failed':
            message = 'Check your internet connection.';
            break;

          case 'requires-recent-login':
            message = 'Please sign in again.';
            break;

          default:
            message = 'Could not delete your account.';
        }

        if (deletionStarted) {
          message += ' Some data may already be deleted. Retry to finish.';
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        if (deletionStarted) {
          message =
              'Deletion was interrupted. Some data may '
              'already be deleted. Retry to finish.';
        } else {
          message = 'Could not start deletion. Please try again.';
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          deleting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;

    return PopScope(
      canPop: !deleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Account Settings')),

        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.account_circle, size: 85, color: Colors.teal),

            const SizedBox(height: 15),

            const Text(
              'My Account',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            Card(
              child: ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text(user?.email ?? 'Unavailable'),
              ),
            ),

            const SizedBox(height: 25),

            const Divider(),

            const SizedBox(height: 15),

            const Text(
              'Delete Account',
              style: TextStyle(
                color: Colors.red,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Deleting your account removes your journal '
              'entries and saved settings on this device.',
            ),

            const SizedBox(height: 20),

            TextField(
              controller: passwordController,
              obscureText: true,
              enabled: !deleting,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),

            const SizedBox(height: 15),

            if (message.isNotEmpty)
              Text(
                message,
                style: TextStyle(color: deleting ? Colors.teal : Colors.red),
              ),

            const SizedBox(height: 15),

            if (deleting) const Center(child: CircularProgressIndicator()),

            const SizedBox(height: 15),

            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: deleting ? null : confirmDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete Account'),
            ),
          ],
        ),
      ),
    );
  }
}
