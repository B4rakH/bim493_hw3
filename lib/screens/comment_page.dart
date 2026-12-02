import 'package:flutter/material.dart';

import '../data/message_repository.dart';
import '../models/message.dart';
import 'nickname_page.dart';

/// Same limit as the Firestore security rules enforce on `text`.
const maxMessageLength = 500;

/// Week08 "Comment List" screen, made real-time: messages come from a live
/// Firestore stream instead of a local list, so every device sees them.
class CommentPage extends StatefulWidget {
  const CommentPage({
    super.key,
    required this.repository,
    required this.nickname,
    required this.tag,
    required this.onNicknameChanged,
  });

  final MessageRepository repository;
  final String nickname;
  final String tag;

  /// Saves a new nickname; called from the edit-nickname screen.
  final Future<void> Function(String nickname) onNicknameChanged;

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final TextEditingController _controller = TextEditingController();

  // Created once so rebuilds do not re-subscribe to Firestore;
  // replaced only by [_retryLoading] after a stream error.
  late Stream<List<Message>> _messages = widget.repository.watchMessages();

  void _retryLoading() {
    setState(() => _messages = widget.repository.watchMessages());
  }

  void _showSnackBar(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _addComment() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (text.length > maxMessageLength) {
      _showSnackBar('Message is too long (max $maxMessageLength characters)');
      return;
    }
    _controller.clear();
    // Not awaited: the message appears at once (as "sending…") and the
    // future only completes when the server confirms the write.
    widget.repository
        .send(text: text, sender: widget.nickname, tag: widget.tag)
        .catchError((Object _) {
          if (!mounted) return;
          // Give the text back so the user does not have to retype it,
          // unless they already started typing something new.
          if (_controller.text.isEmpty) _controller.text = text;
          _showSnackBar('Message could not be sent');
        });
  }

  void _editNickname() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => NicknamePage(
          tag: widget.tag,
          initialNickname: widget.nickname,
          onSubmitted: (nickname) async {
            await widget.onNicknameChanged(nickname);
            if (routeContext.mounted) Navigator.of(routeContext).pop();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comment List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Change nickname',
            onPressed: _editNickname,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'Enter a comment',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _addComment(),
                    // Keep the keyboard open after Enter so the next
                    // message can be typed right away (default unfocuses).
                    onEditingComplete: () {},
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addComment,
                  child: const Text('Send'),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Could not load messages'),
                        TextButton(
                          onPressed: _retryLoading,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                return ListView.builder(
                  itemCount: messages.length,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return ListTile(
                      leading: const Icon(Icons.comment),
                      title: Text(message.text),
                      subtitle: Text(subtitleFor(message)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// "Burak #3f2a · 14:05", or "… · sending…" until the server confirms it.
String subtitleFor(Message message) {
  final time = message.createdAt?.toLocal();
  final when = time == null
      ? 'sending…'
      : '${time.hour.toString().padLeft(2, '0')}:'
            '${time.minute.toString().padLeft(2, '0')}';
  return '${message.sender} #${message.tag} · $when';
}
