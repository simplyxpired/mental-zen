import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

class ResourcesScreen extends StatefulWidget {
  final String userId;

  const ResourcesScreen({super.key, required this.userId});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  final storage = const FlutterSecureStorage();

  String selectedCategory = 'All';
  List<String> favorites = [];

  bool loading = true;
  bool saving = false;

  String get storageKey => 'favorites_${widget.userId}';

  final categories = [
    'All',
    'Stress',
    'Sleep',
    'Self Care',
    'Support',
    'Favorites',
  ];

  final resources = [
    {
      'title': 'Managing Stress',
      'category': 'Stress',
      'description': 'Learn about stress, anxiety and ways to manage them.',
      'source': 'National Institute of Mental Health',
      'url': 'https://www.nimh.nih.gov/health/publications/so-stressed-out-fact-sheet',
    },
    {
      'title': 'Better Sleep',
      'category': 'Sleep',
      'description': 'Learn about sleep habits and recommended sleep amounts.',
      'source': 'Centers for Disease Control and Prevention',
      'url': 'https://www.cdc.gov/sleep/about/index.html',
    },
    {
      'title': 'Taking Care of Yourself',
      'category': 'Self Care',
      'description':
          'Explore everyday activities that support mental wellness.',
      'source': 'National Institute of Mental Health',
      'url': 'https://www.nimh.nih.gov/health/topics/caring-for-your-mental-health',
    },
    {
      'title': 'Finding Professional Support',
      'category': 'Support',
      'description':
          'Find information about getting professional mental health support.',
      'source': 'National Institute of Mental Health',
      'url': 'https://www.nimh.nih.gov/health/find-help',
    },
  ];

  static FirebaseStorage? resourceStorage;

  Future<void> loadResourceDescriptions() async {
    if (!kDebugMode || Firebase.apps.isEmpty) return;

    try {
      if (resourceStorage == null) {
        final app = Firebase.app();

        final bucket =
            app.options.storageBucket ??
            '${app.options.projectId}.firebasestorage.app';

        final storage = FirebaseStorage.instanceFor(
          app: app,
          bucket: 'gs://$bucket',
        );

        await storage.useStorageEmulator('10.0.2.2', 9199);

        resourceStorage = storage;
      }

      final data = await resourceStorage!
          .ref('resources.json')
          .getData(100000)
          .timeout(const Duration(seconds: 8));

      if (data == null || !mounted) return;

      final descriptions =
          jsonDecode(utf8.decode(data)) as Map<String, dynamic>;

      setState(() {
        for (final resource in resources) {
          final category = resource['category'];
          final description = descriptions[category];

          if (description is String &&
              description.trim().isNotEmpty &&
              description.length <= 500) {
            resource['description'] = description;
          }
        }
      });

      debugPrint('Resources loaded from Firebase Storage.');
    } catch (_) {
      debugPrint('Using local resource descriptions.');
    }
  }

  @override
  void initState() {
    super.initState();
    loadFavorites();
    loadResourceDescriptions();
  }

  Future<void> loadFavorites() async {
    try {
      final saved = await storage.read(key: storageKey);

      if (saved != null) {
        favorites = List<String>.from(jsonDecode(saved));
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load favorites.')),
      );

      return;
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> changeFavorite(String title) async {
    if (saving || loading) return;

    setState(() {
      saving = true;
    });

    final updatedFavorites = List<String>.from(favorites);

    if (updatedFavorites.contains(title)) {
      updatedFavorites.remove(title);
    } else {
      updatedFavorites.add(title);
    }

    try {
      await storage.write(key: storageKey, value: jsonEncode(updatedFavorites));

      if (!mounted) return;

      setState(() {
        favorites = updatedFavorites;
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update favorites.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Future<void> openResource(String link) async {
    try {
      final website = Uri.parse(link);

      final opened = await launchUrl(
        website,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Could not open website');
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this resource.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredResources = resources.where((resource) {
      if (selectedCategory == 'All') {
        return true;
      }

      if (selectedCategory == 'Favorites') {
        return favorites.contains(resource['title']);
      }

      return resource['category'] == selectedCategory;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Wellness Resources')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Explore Resources',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          const Text('Choose a category or save a resource for later.'),

          const SizedBox(height: 15),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final category in categories)
                ChoiceChip(
                  label: Text(category),
                  selected: selectedCategory == category,
                  onSelected: (selected) {
                    setState(() {
                      selectedCategory = category;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 20),

          if (loading)
            TextButton(
              onPressed: loadFavorites,
              child: const Text('Retry loading favorites'),
            ),

          if (filteredResources.isEmpty && !loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No saved resources yet.')),
            ),

          const SizedBox(height: 15),

          for (final resource in filteredResources)
            Card(
              margin: const EdgeInsets.only(bottom: 15),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            resource['title']!,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        IconButton(
                          tooltip: favorites.contains(resource['title'])
                              ? 'Remove favorite'
                              : 'Save favorite',
                          icon: Icon(
                            favorites.contains(resource['title'])
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: Colors.red,
                          ),
                          onPressed: saving || loading
                              ? null
                              : () {
                                  changeFavorite(resource['title']!);
                                },
                        ),
                      ],
                    ),

                    Text(
                      resource['category']!,
                      style: const TextStyle(
                        color: Colors.teal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(resource['description']!),

                    const SizedBox(height: 10),

                    Text(
                      'Source: ${resource['source']}',
                      style: const TextStyle(fontSize: 13),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Read More'),
                      onPressed: () {
                        openResource(resource['url']!);
                      },
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 15),

          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Need immediate support?',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'If you are experiencing a mental health '
                    'crisis in the United States, call or text '
                    '988 for support. If you are in immediate '
                    'danger, call 911.',
                  ),

                  const SizedBox(height: 12),

                  OutlinedButton(
                    onPressed: () {
                      openResource('https://www.nimh.nih.gov/health/find-help');
                    },
                    child: const Text('Find Support'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          const Text(
            'Disclaimer',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text(
            'Mental Zen provides educational resources and '
            'personal journaling tools. It does not diagnose '
            'medical conditions or replace professional care.',
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }
}
