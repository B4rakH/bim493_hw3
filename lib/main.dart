import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'data/message_repository.dart';
import 'data/profile_store.dart';
import 'firebase_options.dart';
import 'screens/comment_page.dart';
import 'screens/nickname_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    final profileStore = SharedPrefsProfileStore();
    final nickname = await profileStore.getNickname();
    final tag = await profileStore.getTag();

    runApp(
      CommentApp(
        profileStore: profileStore,
        messageRepository: FirestoreMessageRepository(),
        initialNickname: nickname,
        tag: tag,
      ),
    );
  } catch (error) {
    runApp(StartupErrorApp(error: error));
  }
}

/// Shown instead of a frozen splash screen if initialization fails.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Comment List',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('Comment List')),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Text('Could not start the app.\n\n$error'),
        ),
      ),
    );
  }
}

class CommentApp extends StatefulWidget {
  const CommentApp({
    super.key,
    required this.profileStore,
    required this.messageRepository,
    required this.tag,
    this.initialNickname,
  });

  final ProfileStore profileStore;
  final MessageRepository messageRepository;
  final String tag;
  final String? initialNickname;

  @override
  State<CommentApp> createState() => _CommentAppState();
}

class _CommentAppState extends State<CommentApp> {
  late String? _nickname = widget.initialNickname;

  Future<void> _saveNickname(String nickname) async {
    await widget.profileStore.setNickname(nickname);
    if (!mounted) return;
    setState(() => _nickname = nickname);
  }

  @override
  Widget build(BuildContext context) {
    final nickname = _nickname;
    return MaterialApp(
      title: 'Comment List',
      debugShowCheckedModeBanner: false,
      home: nickname == null
          ? NicknamePage(tag: widget.tag, onSubmitted: _saveNickname)
          : CommentPage(
              repository: widget.messageRepository,
              nickname: nickname,
              tag: widget.tag,
              onNicknameChanged: _saveNickname,
            ),
    );
  }
}
