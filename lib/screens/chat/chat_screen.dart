import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_message.dart';
import '../../services/chat_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/error_view.dart';
import '../app_shell.dart';
import '../station_board/station_board_screen.dart';
import '../train_info/train_info_screen.dart';

/// Community chat (Android: `ChatFragment`).
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.roomId,
    this.roomTitle,
    this.service,
    this.embedded = false,
    this.showEmbeddedHeader = true,
    this.onMessageCountChanged,
    this.onProfileChanged,
  });

  /// Train id (`IC3834`) or station room (`station:008813003`). Null = global.
  final String? roomId;
  final String? roomTitle;
  final ChatService? service;

  /// When true, renders only the chat body (for embedding in a tab).
  final bool embedded;
  final bool showEmbeddedHeader;

  /// Notifies the parent tab when the loaded message count changes.
  final ValueChanged<int>? onMessageCountChanged;
  final ValueChanged<ChatProfile>? onProfileChanged;

  static Future<void> open(
    BuildContext context, {
    String? roomId,
    String? roomTitle,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatScreen(roomId: roomId, roomTitle: roomTitle),
    ),
  );

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  late final ChatService _service = widget.service ?? ChatService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  List<ChatMessage>? _messages;
  Object? _error;
  bool _loading = true;
  bool _sending = false;
  ChatProfile _profile = const ChatProfile(nickname: 'Anonymous');
  String? _activeRoomId;
  String? _activeRoomTitle;
  Timer? _pollTimer;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    _activeRoomId = widget.roomId;
    _activeRoomTitle = widget.roomTitle;
    _init();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => _load(silent: true),
    );
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId ||
        oldWidget.roomTitle != widget.roomTitle) {
      _activeRoomId = widget.roomId;
      _activeRoomTitle = widget.roomTitle;
      _messages = null;
      _load();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _profile = await _service.readProfile();
    if (mounted) widget.onProfileChanged?.call(_profile);
    await _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await _service.fetchMessages(roomId: _activeRoomId);
      if (!mounted) return;
      final hadNone = _messages == null;
      setState(() {
        _messages = list;
        _error = null;
      });
      widget.onMessageCountChanged?.call(list.length);
      if (hadNone) _scrollToTop();
    } catch (e) {
      if (!mounted) return;
      if (!silent) setState(() => _error = e);
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      await _service.sendMessage(
        userName: _profile.nickname,
        message: text,
        roomId: _activeRoomId,
        picUrl: _profile.photoUrl,
        userId: _profile.email,
      );
      _controller.clear();
      await _load(silent: true);
      _scrollToTop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _editProfile() async {
    final l10n = AppLocalizations.of(context);
    final editCtrl = TextEditingController(
      text: _profile.nickname == 'Anonymous' ? '' : _profile.nickname,
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.chatProfileTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isAndroid) ...[
                if (_profile.isGoogleSignedIn)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _Avatar(
                      name: _profile.nickname,
                      photoUrl: _profile.photoUrl,
                    ),
                    title: Text(_profile.nickname),
                    subtitle: Text(
                      _profile.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      tooltip: l10n.chatSignOutGoogle,
                      icon: const Icon(Icons.logout),
                      onPressed: () async {
                        final updated = await _service.signOutGoogleAndroid();
                        if (mounted) {
                          setState(() => _profile = updated);
                          widget.onProfileChanged?.call(updated);
                        }
                        setDialogState(() {});
                      },
                    ),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      try {
                        final updated =
                            await _service.signInWithGoogleAndroid();
                        if (updated != null && mounted) {
                          setState(() => _profile = updated);
                          widget.onProfileChanged?.call(updated);
                          editCtrl.text = updated.nickname == 'Anonymous'
                              ? ''
                              : updated.nickname;
                          setDialogState(() {});
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.login),
                    label: Text(l10n.chatSignInGoogle),
                  ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: editCtrl,
                autofocus: !_isAndroid,
                decoration: InputDecoration(
                  labelText: l10n.chatNickname,
                  hintText: l10n.chatNicknameHint,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () async {
                await _service.writeNickname(editCtrl.text);
                final updated = await _service.readProfile();
                if (mounted) {
                  setState(() => _profile = updated);
                  widget.onProfileChanged?.call(updated);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProfileButton() => _buildProfileButton();

  Widget _buildProfileButton() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _editProfile,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Avatar(
                  name: _profile.nickname,
                  photoUrl: _profile.photoUrl,
                  radius: 13,
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Text(
                    _profile.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = _activeRoomId == null
        ? l10n.navChat
        : (_activeRoomTitle ?? formatTrainName(_activeRoomId));
    final isTopLevel = widget.roomId == null;

    final content = Column(
      children: [
        if (widget.embedded && widget.showEmbeddedHeader)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.navMessages} · $title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                _buildProfileButton(),
              ],
            ),
          ),
        if (_loading && _messages == null)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _buildList(context),
          ),
        ),
        _ComposerBar(
          controller: _controller,
          sending: _sending,
          onSend: _send,
        ),
      ],
    );

    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(
        leading: isTopLevel ? AppDrawerButton.maybeOf(context) : null,
        title: Text(title),
        actions: [
          if (_activeRoomId != null && isTopLevel)
            IconButton(
              tooltip: l10n.chatAllMessages,
              icon: const Icon(Icons.filter_alt_off),
              onPressed: () {
                setState(() {
                  _activeRoomId = null;
                  _activeRoomTitle = null;
                });
                _load();
              },
            ),
          _buildProfileButton(),
        ],
      ),
      body: content,
    );
  }

  Widget _buildList(BuildContext context) {
    if (_error != null && _messages == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [ErrorCard(error: _error!, onRetry: _load)],
      );
    }
    final list = _messages;
    if (list == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (list.isEmpty) {
      final l10n = AppLocalizations.of(context);
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(child: Text(l10n.chatEmpty)),
          ),
        ],
      );
    }

    // Consecutive messages from the same speaker stay on the same side;
    // whenever the speaker changes, the bubble alternates sides.
    final alignRights = List<bool>.filled(list.length, false);
    String? prevSpeaker;
    var currentRight = false;
    for (var i = 0; i < list.length; i++) {
      final msg = list[list.length - 1 - i];
      final speaker = _speakerKey(msg);
      if (i == 0) {
        currentRight = _isMyMessage(msg);
      } else if (speaker != prevSpeaker) {
        currentRight = !currentRight;
      }
      alignRights[i] = currentRight;
      prevSpeaker = speaker;
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final msg = list[list.length - 1 - i];
        final isMe = _isMyMessage(msg);
        return _MessageBubble(
          message: msg,
          isMe: isMe,
          alignRight: alignRights[i],
          showRoomChip: _activeRoomId == null && msg.trainId.isNotEmpty,
          onTapRoom: () => _openMessageTarget(context, msg),
        );
      },
    );
  }

  bool _isMyMessage(ChatMessage msg) =>
      (_profile.email.isNotEmpty && msg.userId == _profile.email) ||
      (_profile.nickname != 'Anonymous' && msg.userName == _profile.nickname);

  static String _speakerKey(ChatMessage msg) =>
      msg.userId.isNotEmpty ? msg.userId : msg.userName;

  void _openMessageTarget(BuildContext context, ChatMessage msg) {
    final clean = msg.cleanRoomId.trim();
    if (clean.isEmpty) return;
    if (msg.isStationRoom) {
      final target = clean.replaceFirst(ChatMessage.stationPrefix, '').trim();
      if (target.isEmpty) return;
      final isId = RegExp(r'^(BE\.NMBS\.)?\d+$').hasMatch(target);
      StationBoardScreen.open(
        context,
        stationId: isId ? target : null,
        stationName: isId ? null : target,
      );
      return;
    }
    TrainInfoScreen.open(context, vehicleId: clean);
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.name,
    required this.photoUrl,
    this.radius = 16,
  });

  final String name;
  final String photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: scheme.secondaryContainer,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.85,
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (photoUrl.isEmpty) return fallback;

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: ClipOval(
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.alignRight,
    required this.showRoomChip,
    required this.onTapRoom,
  });

  final ChatMessage message;
  final bool isMe;
  final bool alignRight;
  final bool showRoomChip;
  final VoidCallback onTapRoom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = message.textWithoutGif;
    final gif = message.gifUrl;

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(alignRight ? 18 : 4),
      bottomRight: Radius.circular(alignRight ? 4 : 18),
    );
    final bubble = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Material(
        color: isMe ? scheme.primaryContainer : scheme.surfaceContainer,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: showRoomChip ? onTapRoom : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  message.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isMe ? scheme.onPrimaryContainer : scheme.primary,
                  ),
                ),
              ),
              if (message.shortTime.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  message.displayTimestamp(
                    locale: Localizations.localeOf(context).toLanguageTag(),
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          if (gif != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                gif,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isMe ? scheme.onPrimaryContainer : scheme.onSurface,
              ),
            ),
          ],
          if (showRoomChip) ...[
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTapRoom,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      message.isStationRoom ? Icons.place : Icons.train,
                      size: 12,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      message.isStationRoom
                          ? message.cleanRoomId.replaceFirst('station:', '')
                          : formatTrainName(message.cleanRoomId),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
          ),
        ),
      ),
    );

    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && !alignRight) ...[
            _Avatar(name: message.userName, photoUrl: message.picUrl),
            const SizedBox(width: 8),
          ],
          Flexible(child: bubble),
          if (!isMe && alignRight) ...[
            const SizedBox(width: 8),
            _Avatar(name: message.userName, photoUrl: message.picUrl),
          ],
        ],
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: l10n.chatMessageHint,
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
