import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String baseUrl = 'https://jsonplaceholder.typicode.com/posts';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Remote Posts App',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const PostsPage(),
    );
  }
}

class PostsPage extends StatefulWidget {
  const PostsPage({super.key});

  @override
  State<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<PostsPage> {
  List<dynamic> posts = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchPosts();
  }

  // GET request: fetch posts from the remote server
  Future<void> fetchPosts() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await http.get(Uri.parse(baseUrl));
      if (res.statusCode == 200) {
        setState(() => posts = jsonDecode(res.body));
      } else {
        setState(() => error = 'Server error: ${res.statusCode}');
      }
    } catch (e) {
      setState(() => error = 'Could not connect. Check your internet.');
    } finally {
      setState(() => loading = false);
    }
  }

  // POST request: send a new post to the remote server
  Future<void> createPost(String title, String body) async {
    try {
      final res = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'title': title, 'body': body, 'userId': 1}),
      );
      if (res.statusCode == 201) {
        final created = jsonDecode(res.body);
        // JSONPlaceholder only pretends to save, so we add it to the list locally
        setState(() => posts.insert(0, created));
        _snack('Post created (id: ${created['id']})');
      } else {
        _snack('Failed: ${res.statusCode}');
      }
    } catch (e) {
      _snack('Could not connect.');
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New Post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: bodyCtrl,
              decoration: const InputDecoration(labelText: 'Body'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              createPost(titleCtrl.text, bodyCtrl.text);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (error != null) {
      content = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: fetchPosts, child: const Text('Retry')),
          ],
        ),
      );
    } else {
      content = RefreshIndicator(
        onRefresh: fetchPosts,
        child: ListView.builder(
          itemCount: posts.length,
          itemBuilder: (_, i) => ListTile(
            leading: CircleAvatar(child: Text('${posts[i]['id']}')),
            title: Text(posts[i]['title'] ?? ''),
            subtitle: Text(posts[i]['body'] ?? ''),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Remote Posts')),
      body: content,
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}