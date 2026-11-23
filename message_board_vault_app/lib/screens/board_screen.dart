import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/board_service.dart';
import '../services/error_messages.dart';
import '../widgets/message_dialog.dart';
import '../widgets/message_tile.dart';

class BoardScreen extends StatefulWidget {
  const BoardScreen({required this.profile, super.key});

  final AppUser profile;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final _boardService = BoardService();
  final _authService = AuthService();
  final _composer = TextEditingController();
  late final Stream<List<Message>> _messages = _boardService.messageBoard();
  bool _posting = false;
  bool _signingOut = false;
  String? _composerError;
  String? _actionError;
  String? _workingMessageId;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _postMessage() async {
    if (_posting) return;
    final text = _composer.text.trim();
    if (text.isEmpty) {
      setState(() => _composerError = 'Write a message before posting.');
      return;
    }
    setState(() {
      _posting = true;
      _composerError = null;
    });
    try {
      await _boardService.postMessage(
        authorUid: widget.profile.uid,
        authorName: widget.profile.fullName,
        text: text,
      );
      if (mounted) _composer.clear();
    } catch (error) {
      if (mounted) {
        setState(
          () => _composerError = firestoreErrorMessage(
            error,
            action: 'post this message',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _editMessage(Message message) async {
    final updatedText = await showDialog<String>(
      context: context,
      builder: (_) => MessageDialog(initialText: message.text),
    );
    if (updatedText == null || !mounted) return;
    setState(() {
      _workingMessageId = message.id;
      _actionError = null;
    });
    try {
      await _boardService.editMessage(
        messageId: message.id,
        newText: updatedText,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _actionError = firestoreErrorMessage(
            error,
            action: 'edit this message',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _workingMessageId = null);
    }
  }

  Future<void> _deleteMessage(Message message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('This message will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _workingMessageId = message.id;
      _actionError = null;
    });
    try {
      await _boardService.deleteMessage(messageId: message.id);
    } catch (error) {
      if (mounted) {
        setState(
          () => _actionError = firestoreErrorMessage(
            error,
            action: 'delete this message',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _workingMessageId = null);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await _authService.signOut();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              firestoreErrorMessage(error, action: 'sign out'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ChatBoards',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton.icon(
            onPressed: _signingOut ? null : _signOut,
            icon: _signingOut
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome, ${widget.profile.firstName}',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Share an update with your community.',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        widget.profile.firstName.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _composer,
                          minLines: 2,
                          maxLines: 5,
                          maxLength: 1000,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText: 'What would you like to share?',
                            border: InputBorder.none,
                            counterText: '',
                          ),
                          onChanged: (_) {
                            if (_composerError != null) {
                              setState(() => _composerError = null);
                            }
                          },
                        ),
                        if (_composerError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _composerError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _posting ? null : _postMessage,
                            icon: _posting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(_posting ? 'Posting…' : 'Post message'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_actionError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _actionError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ),
              Expanded(
                child: StreamBuilder<List<Message>>(
                  stream: _messages,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _BoardStateMessage(
                        icon: Icons.cloud_off_outlined,
                        title: 'Messages could not be loaded',
                        detail: firestoreErrorMessage(
                          snapshot.error!,
                          action: 'read messages',
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final messages = snapshot.data ?? const <Message>[];
                    if (messages.isEmpty) {
                      return const _BoardStateMessage(
                        icon: Icons.forum_outlined,
                        title: 'It’s quiet here',
                        detail: 'Be the first to share a message.',
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        return MessageTile(
                          message: message,
                          isOwner: message.authorUid == widget.profile.uid,
                          busy: _workingMessageId == message.id,
                          onEdit: () => _editMessage(message),
                          onDelete: () => _deleteMessage(message),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardStateMessage extends StatelessWidget {
  const _BoardStateMessage({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
