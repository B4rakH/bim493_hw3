import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CommentApp());
}

class CommentApp extends StatelessWidget {
  const CommentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Comment List',
      debugShowCheckedModeBanner: false,
      // Temporary placeholder; replaced by the nickname and chat screens later.
      home: Scaffold(
        appBar: AppBar(title: const Text('Comment List')),
        body: const Center(child: Text('Firebase initialized')),
      ),
    );
  }
}
