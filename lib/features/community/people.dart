import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../state/community_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/soft.dart';
import 'community_app.dart';

void openChat(BuildContext context, CommunityStore store, String otherId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatPage(store: store, otherId: otherId),
      ),
    );

/// The People tab: connection requests, connections, and everyone else.
class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key, required this.store});
  final CommunityStore store;
  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final _search = TextEditingController();
  final _busy = <String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _run(String id, Future<void> Function() action) async {
    setState(() => _busy.add(id));
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.store, _search]),
    builder: (context, _) {
      final store = widget.store;
      final text = Theme.of(context).textTheme;
      final query = _search.text.trim().toLowerCase();
      bool matches(String id) =>
          query.isEmpty || store.author(id).toLowerCase().contains(query);
      final incoming = store.incomingRequests.where(matches).toList();
      final connected = store.connectedPeople.where(matches).toList();
      final others = [
        for (final p in store.people)
          if (matches(p['id'] as String) &&
              const [
                PeerStatus.none,
                PeerStatus.requested,
              ].contains(store.peerStatus(p['id'] as String)))
            p['id'] as String,
      ];

      Widget section(String title, List<String> ids, String empty) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 22),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          if (ids.isEmpty)
            Text(
              empty,
              style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
            ),
          for (final id in ids)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PersonTile(
                store: store,
                id: id,
                busy: _busy.contains(id),
                run: (action) => _run(id, action),
              ),
            ),
        ],
      );

      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: pagePadding(context, nav: true),
            children: [
              Text('People', style: packetType(44)),
              const SizedBox(height: 6),
              Text(
                'Connect with members, then message them privately.',
                style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
              if (!store.socialAvailable) ...[
                const SizedBox(height: 16),
                SoftCard(
                  color: AppColors.blushLight,
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Connections are not set up on this server yet. Run '
                    'supabase/migrations/202612040002_connections_messages.sql '
                    'in the Supabase SQL Editor, then refresh.',
                    style: text.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Search people',
                ),
              ),
              if (incoming.isNotEmpty)
                section('Connection requests', incoming, ''),
              section(
                'Your connections',
                connected,
                'No connections yet. Connect with someone below.',
              ),
              section(
                'Find people',
                others,
                query.isEmpty
                    ? 'Everyone here is already connected with you.'
                    : 'No one matches that search.',
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.store,
    required this.id,
    required this.busy,
    required this.run,
  });
  final CommunityStore store;
  final String id;
  final bool busy;
  final void Function(Future<void> Function() action) run;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = store.author(id);
    final status = store.peerStatus(id);
    final profile = store.profiles.firstWhere(
      (p) => p['id'] == id,
      orElse: () => const {},
    );
    final bio = '${profile['bio'] ?? ''}'.trim();
    final chat = store.conversation(id);
    final subtitle = switch (status) {
      PeerStatus.connected when chat.isNotEmpty =>
        '${chat.last['sender_id'] == store.userId ? 'You: ' : ''}'
            '${chat.last['body']}',
      PeerStatus.incoming => 'Wants to connect with you',
      _ => bio,
    };

    final List<Widget> actions = switch (status) {
      PeerStatus.none => [
        FilledButton(
          style: pillStyle(),
          onPressed: busy ? null : () => run(() => store.requestConnection(id)),
          child: const Text('Connect'),
        ),
      ],
      PeerStatus.requested => [
        Tooltip(
          message: 'Cancel request',
          child: OutlinedButton(
            onPressed: busy
                ? null
                : () => run(() => store.removeConnection(id)),
            child: const Text('Requested'),
          ),
        ),
      ],
      PeerStatus.incoming => [
        FilledButton(
          style: pillStyle(),
          onPressed: busy ? null : () => run(() => store.acceptConnection(id)),
          child: const Text('Accept'),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Decline',
          onPressed: busy ? null : () => run(() => store.removeConnection(id)),
          icon: const Icon(Icons.close_rounded),
        ),
      ],
      PeerStatus.connected => [
        IconButton.filled(
          tooltip: 'Message',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.blush,
            foregroundColor: AppColors.blushInk,
          ),
          onPressed: () => openChat(context, store, id),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
        ),
      ],
    };

    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: status == PeerStatus.connected
          ? () => openChat(context, store, id)
          : null,
      child: Row(
        children: [
          InitialAvatar(
            name,
            size: 40,
            color: AppColors.powder,
            textColor: AppColors.powderInk,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: AppColors.inkMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ...actions,
        ],
      ),
    );
  }
}

/// A private conversation with one connected member.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.store, required this.otherId});
  final CommunityStore store;
  final String otherId;
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _message = TextEditingController();
  final _scroll = ScrollController();
  Timer? _poll;
  bool _busy = false;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    // Hosted builds check for new messages while the chat is open.
    if (widget.store.isCloud) {
      _poll = Timer.periodic(const Duration(seconds: 4), (_) async {
        try {
          await widget.store.refreshSocial();
        } catch (_) {
          // A missed poll is retried on the next tick.
        }
      });
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_message.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.store.sendMessage(widget.otherId, _message.text);
      if (mounted) _message.clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final text = Theme.of(context).textTheme;
      final name = store.author(widget.otherId);
      final chat = store.conversation(widget.otherId);
      final connected =
          store.peerStatus(widget.otherId) == PeerStatus.connected;
      if (chat.length != _shown) {
        _shown = chat.length;
        _scrollToEnd();
      }
      return AppFrame(
        store: store,
        showNav: false,
        showHeader: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Padding(
              padding: isWide(context)
                  ? const EdgeInsets.only(bottom: 24)
                  : const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SoftIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      InitialAvatar(
                        name,
                        size: 36,
                        color: AppColors.powder,
                        textColor: AppColors.powderInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(name, style: text.titleLarge)),
                      SoftIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Refresh messages',
                        onPressed: () async {
                          try {
                            await store.refreshSocial();
                          } catch (e) {
                            if (context.mounted) showError(context, e);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: chat.isEmpty
                        ? Center(
                            child: Text(
                              'Say hello to $name.',
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scroll,
                            itemCount: chat.length,
                            itemBuilder: (_, i) => _MessageBubble(
                              body: '${chat[i]['body']}',
                              mine: chat[i]['sender_id'] == store.userId,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  if (connected)
                    SoftCard(
                      radius: 30,
                      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _message,
                              maxLength: 2000,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _busy ? null : _send(),
                              decoration: const InputDecoration(
                                hintText: 'Write a message',
                                counterText: '',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                              ),
                            ),
                          ),
                          IconButton.filled(
                            tooltip: 'Send message',
                            onPressed: _busy ? null : _send,
                            icon: const Icon(Icons.send_rounded, size: 18),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'You are no longer connected with $name.',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.body, required this.mine});
  final String body;
  final bool mine;

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 480),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: mine ? AppColors.blushLight : AppColors.powderLight,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(mine ? 22 : 6),
          bottomRight: Radius.circular(mine ? 6 : 22),
        ),
      ),
      child: Text(body),
    ),
  );
}
