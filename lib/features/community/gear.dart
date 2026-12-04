import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../routing/routes.dart';
import '../../state/community_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/soft.dart';
import 'community_app.dart';
import 'people.dart';

void openListingEditor(BuildContext context, CommunityStore store) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ListingEditor(store: store)),
    );

(Color, Color) gearKindColors(String kind) => switch (kind) {
  'Give away' => (
    AppColors.marigold.withValues(alpha: AppColors.isDark ? 0.25 : 0.3),
    AppColors.isDark ? AppColors.marigold : AppColors.onMarigold,
  ),
  'Lend' => (AppColors.sage, AppColors.mossDeep),
  _ => (AppColors.powderLight, AppColors.powderInk),
};

/// The Gear tab: trade, lend, or give away gear and materials.
class GearPage extends StatefulWidget {
  const GearPage({super.key, required this.store});
  final CommunityStore store;
  @override
  State<GearPage> createState() => _GearPageState();
}

class _GearPageState extends State<GearPage> {
  String _kind = 'All';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.store, _search]),
    builder: (context, _) {
      final store = widget.store;
      final text = Theme.of(context).textTheme;
      final query = _search.text.trim().toLowerCase();
      final items =
          store.listings
              .where((l) => _kind == 'All' || l['kind'] == _kind)
              .where(
                (l) =>
                    query.isEmpty ||
                    '${l['title']} ${l['description']} '
                            '${store.hobbyFor('${l['hobby_id']}').name}'
                        .toLowerCase()
                        .contains(query),
              )
              .toList()
            // Available items first, newest first within each group.
            ..sort((a, b) {
              final claimed = (a['status'] == 'claimed' ? 1 : 0).compareTo(
                b['status'] == 'claimed' ? 1 : 0,
              );
              return claimed != 0
                  ? claimed
                  : '${b['created_at']}'.compareTo('${a['created_at']}');
            });
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: pagePadding(context, nav: true),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Text('Gear swap', style: packetType(44)),
                  FilledButton.icon(
                    style: pillStyle(
                      background: AppColors.marigold,
                      foreground: AppColors.onMarigold,
                    ),
                    onPressed: store.gearAvailable
                        ? () => openListingEditor(context, store)
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('List an item'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Trade, lend, or give away gear and materials you are not using.',
                style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
              if (!store.gearAvailable) ...[
                const SizedBox(height: 16),
                SoftCard(
                  color: AppColors.blushLight,
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Gear swap is not set up on this server yet. Run '
                    'supabase/migrations/202612040004_gear_listings.sql in '
                    'the Supabase SQL Editor, then refresh.',
                    style: text.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Search gear',
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedPills(
                  semanticLabel: 'Listing type',
                  options: const ['All', ...CommunityStore.listingKinds],
                  value: _kind,
                  onChanged: (v) => setState(() => _kind = v),
                ),
              ),
              const SizedBox(height: 18),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    store.listings.isEmpty
                        ? 'Nothing listed yet. List something you are not using.'
                        : 'No listings match. Try another type or search.',
                    style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
                  ),
                ),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: GearCard(store: store, listing: item),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class GearCard extends StatefulWidget {
  const GearCard({super.key, required this.store, required this.listing});
  final CommunityStore store;
  final RecordData listing;
  @override
  State<GearCard> createState() => _GearCardState();
}

class _GearCardState extends State<GearCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && done != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _contact(String ownerId, String owner) {
    final store = widget.store;
    return switch (store.peerStatus(ownerId)) {
      PeerStatus.connected => FilledButton.icon(
        style: pillStyle(),
        onPressed: () => openChat(context, store, ownerId),
        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
        label: Text('Message $owner'),
      ),
      PeerStatus.incoming => FilledButton(
        style: pillStyle(),
        onPressed: _busy
            ? null
            : () => _run(() async {
                await store.acceptConnection(ownerId);
                if (mounted) openChat(context, store, ownerId);
              }),
        child: const Text('Accept and message'),
      ),
      PeerStatus.requested => OutlinedButton(
        onPressed: null,
        child: Text('Waiting for $owner'),
      ),
      PeerStatus.none => FilledButton(
        style: pillStyle(),
        onPressed: _busy
            ? null
            : () => _run(
                () => store.requestConnection(ownerId),
                'Connection request sent to $owner. You can message them '
                'once they accept.',
              ),
        child: Text('Connect with $owner'),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final item = widget.listing;
    final text = Theme.of(context).textTheme;
    final hobby = store.hobbyFor('${item['hobby_id']}');
    final kind = '${item['kind']}';
    final (kindBg, kindFg) = gearKindColors(kind);
    final ownerId = '${item['owner_id']}';
    final owner = store.author(ownerId);
    final mine = ownerId == store.userId;
    final claimed = item['status'] == 'claimed';
    final created = DateTime.tryParse('${item['created_at'] ?? ''}');
    final description = '${item['description'] ?? ''}'.trim();

    return Opacity(
      opacity: claimed ? 0.6 : 1,
      child: SoftCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                HobbyBadge(hobby, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hobby.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.moss,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (claimed) ...[
                  PillTag(
                    'Claimed',
                    color: AppColors.sunken,
                    textColor: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 6),
                ],
                PillTag(kind, color: kindBg, textColor: kindFg),
              ],
            ),
            if (store.listingPhoto(item) case final photo?) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: Image(
                    image: photo,
                    fit: BoxFit.cover,
                    semanticLabel: 'Photo of ${item['title']}',
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: AppColors.sunken,
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              '${item['title']}',
              style: text.titleLarge?.copyWith(fontSize: 19),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                description,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                InitialAvatar(owner, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: mine ? 'You' : owner,
                      children: [
                        if (created != null)
                          TextSpan(
                            text: '  ${timeAgo(created.toLocal())}',
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              color: AppColors.inkMuted,
                            ),
                          ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (mine) ...[
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => store.setListingClaimed(
                              '${item['id']}',
                              !claimed,
                            ),
                          ),
                    child: Text(claimed ? 'Mark available' : 'Mark claimed'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => store.deleteListing('${item['id']}'),
                            'Listing removed.',
                          ),
                    child: const Text('Remove listing'),
                  ),
                ] else if (!claimed)
                  _contact(ownerId, owner),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The form for listing an item.
class ListingEditor extends StatefulWidget {
  const ListingEditor({super.key, required this.store});
  final CommunityStore store;
  @override
  State<ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends State<ListingEditor> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _kind = CommunityStore.listingKinds.first;
  late String? _hobbyId = widget.store.joined.isNotEmpty
      ? widget.store.joined.first
      : null;
  bool _busy = false;
  Uint8List? _photo;
  String _photoType = 'image/jpeg';

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // Small enough to keep in browser storage for the local demo.
        maxWidth: widget.store.isCloud ? 1200 : 800,
        maxHeight: widget.store.isCloud ? 1200 : 800,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > CommunityStore.maxPhotoBytes) {
        throw ArgumentError('That photo is too large. Choose one under 2 MB.');
      }
      final type =
          file.mimeType ??
          (file.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : file.name.toLowerCase().endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg');
      setState(() {
        _photo = bytes;
        _photoType = type;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.store.createListing(
        hobbyId: _hobbyId!,
        title: _title.text,
        description: _description.text,
        kind: _kind,
        photo: _photo,
        photoType: _photoType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Item listed.')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final text = Theme.of(context).textTheme;
    // Joined communities first, then the rest.
    final hobbies = [
      ...store.hobbies.where((h) => store.joined.contains(h.id)),
      ...store.hobbies.where((h) => !store.joined.contains(h.id)),
    ];
    return AppFrame(
      store: store,
      showNav: false,
      showHeader: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _form,
            child: ListView(
              padding: pagePadding(context),
              children: [
                Row(
                  children: [
                    SoftIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('List an item', style: packetType(44)),
                const SizedBox(height: 6),
                Text(
                  'Members can ask to connect with you, then message you to '
                  'arrange the swap.',
                  style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
                ),
                const SizedBox(height: 24),
                Text('What do you want to do with it?', style: eyebrowStyle),
                const SizedBox(height: 8),
                SegmentedPills(
                  semanticLabel: 'Listing type',
                  expand: true,
                  options: CommunityStore.listingKinds,
                  value: _kind,
                  onChanged: (v) => setState(() => _kind = v),
                ),
                const SizedBox(height: 18),
                _PhotoField(
                  photo: _photo,
                  onPick: _busy ? null : _pickPhoto,
                  onRemove: _busy ? null : () => setState(() => _photo = null),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _hobbyId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Community'),
                  items: [
                    for (final h in hobbies)
                      DropdownMenuItem(value: h.id, child: Text(h.name)),
                  ],
                  validator: (v) =>
                      v == null ? 'Choose a community for this item.' : null,
                  onChanged: (v) => setState(() => _hobbyId = v),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _title,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'Item name'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Give the item a name.' : null,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _description,
                  maxLength: 1000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Condition and details (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Listing…' : 'List item'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoField extends StatelessWidget {
  const _PhotoField({
    required this.photo,
    required this.onPick,
    required this.onRemove,
  });
  final Uint8List? photo;
  final VoidCallback? onPick, onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (photo == null) {
      return Material(
        color: AppColors.sunken,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPick,
          child: SizedBox(
            height: 132,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 30,
                  color: AppColors.moss,
                ),
                const SizedBox(height: 8),
                Text(
                  'Add a photo',
                  style: text.labelLarge?.copyWith(color: AppColors.ink),
                ),
                Text('Optional, up to 2 MB', style: text.bodySmall),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.memory(
              photo!,
              fit: BoxFit.cover,
              semanticLabel: 'Selected photo',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Replace photo'),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onRemove, child: const Text('Remove')),
          ],
        ),
      ],
    );
  }
}
