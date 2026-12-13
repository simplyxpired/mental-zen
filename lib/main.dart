import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'account_screen.dart';
import 'notification_setup.dart';
import 'notification_service.dart';
import 'reminder_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'new_entry_screen.dart';
import 'journal_history_screen.dart';
import 'mood_trends_screen.dart';
import 'resources_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);

    FirebaseCrashlytics.instance.recordFlutterFatalError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);

    return true;
  };

  runApp(const MentalZenApp(home: AuthGate()));
}

class MentalZenApp extends StatelessWidget {
  final Widget home;

  const MentalZenApp({super.key, this.home = const HomeScreen()});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mental Zen',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: home,
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final auth = FirebaseAuth.instance;

  late final Stream<User?> authChanges = auth.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Could not check sign-in status.')),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const AuthScreen();
        }

        return NotificationSetup(
          key: ValueKey(user.uid),
          userId: user.uid,
          child: HomeScreen(
            userId: user.uid,
            onSignOut: () async {
              try {
                await NotificationService().cancelReminder();
              } catch (_) {
                debugPrint('Could not cancel reminder.');
              }
              await auth.signOut();
            },
          ),
        );
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  String? errorMessage;

  Future<void> submit(bool createAccount) async {
    if (isLoading) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        errorMessage = 'Enter your email and password.';
      });

      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final auth = FirebaseAuth.instance;

      if (createAccount) {
        await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      setState(() {
        switch (error.code) {
          case 'invalid-email':
            errorMessage = 'Enter a valid email.';
            break;

          case 'weak-password':
            errorMessage = 'Choose a stronger password.';
            break;

          case 'email-already-in-use':
            errorMessage = 'This email is already registered.';
            break;

          case 'network-request-failed':
            errorMessage = 'Check your internet connection.';
            break;

          case 'invalid-credential':
          case 'user-not-found':
          case 'wrong-password':
            errorMessage = 'Check your email and password.';
            break;

          default:
            errorMessage = 'Something went wrong. Try again.';
        }
      });
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mental Zen')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 30),

          const Icon(Icons.spa, size: 80, color: Colors.teal),

          const SizedBox(height: 15),

          const Center(
            child: Text(
              'Mental Zen',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 25),

          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 15),

          TextField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 15),

          if (errorMessage != null)
            Text(errorMessage!, style: const TextStyle(color: Colors.red)),

          FilledButton(
            onPressed: isLoading ? null : () => submit(false),
            child: Text(isLoading ? 'Please wait...' : 'Sign In'),
          ),

          OutlinedButton(
            onPressed: isLoading ? null : () => submit(true),
            child: const Text('Create Account'),
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final String? userId;
  final Future<void> Function()? onSignOut;

  const HomeScreen({super.key, this.userId, this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final signOut = onSignOut;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mental Zen'),
        actions: [
          if (signOut != null)
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                try {
                  await signOut();
                } on FirebaseAuthException {
                  if (!context.mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not sign out.')),
                  );
                }
              },
            ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.spa, color: Colors.teal, size: 70),

          const SizedBox(height: 20),

          const Text(
            'How are you feeling today?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 30),

          FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('New Entry'),
            onPressed: () async {
              final saved = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (context) => const NewEntryScreen()),
              );

              if (!context.mounted || saved != true) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Journal entry saved.')),
              );
            },
          ),

          const SizedBox(height: 15),

          OutlinedButton.icon(
            icon: const Icon(Icons.history),
            label: const Text('Journal History'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => JournalHistoryScreen(userId: userId),
                ),
              );
            },
          ),

          const SizedBox(height: 15),

          OutlinedButton.icon(
            icon: const Icon(Icons.bar_chart),
            label: const Text('Mood Trends'),
            onPressed: userId == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MoodTrendsScreen(userId: userId!),
                      ),
                    );
                  },
          ),

          const SizedBox(height: 15),

          OutlinedButton.icon(
            icon: const Icon(Icons.notifications_outlined),
            label: const Text('Reminders'),
            onPressed: userId == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ReminderScreen(userId: userId!),
                      ),
                    );
                  },
          ),

          const SizedBox(height: 15),

          OutlinedButton.icon(
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Account Settings'),
            onPressed: userId == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AccountScreen(),
                      ),
                    );
                  },
          ),

          const SizedBox(height: 15),

          OutlinedButton.icon(
            icon: const Icon(Icons.menu_book),
            label: const Text('Wellness Resources'),
            onPressed: userId == null
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ResourcesScreen(userId: userId!),
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }
}
