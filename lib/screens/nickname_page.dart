import 'package:flutter/material.dart';

import '../data/profile_store.dart';

/// Lets the user choose (or change) the nickname shown on their messages.
class NicknamePage extends StatefulWidget {
  const NicknamePage({
    super.key,
    required this.tag,
    required this.onSubmitted,
    this.initialNickname,
  });

  final String tag;
  final String? initialNickname;

  /// Called with the trimmed, valid nickname. The caller saves it.
  final Future<void> Function(String nickname) onSubmitted;

  @override
  State<NicknamePage> createState() => _NicknamePageState();
}

class _NicknamePageState extends State<NicknamePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialNickname,
  );
  bool _saving = false;

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmitted(_controller.text.trim());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save nickname')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a nickname')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _controller,
                autofocus: true,
                maxLength: maxNicknameLength,
                decoration: const InputDecoration(
                  labelText: 'Nickname',
                  border: OutlineInputBorder(),
                ),
                validator: validateNickname,
                onFieldSubmitted: (_) => _submit(),
              ),
              Text('Your device tag: #${widget.tag}'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
