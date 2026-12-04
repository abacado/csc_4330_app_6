import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/community_style.dart';
import '../data/mock_data.dart';
import '../models/hobby.dart';

typedef RecordData = Map<String, dynamic>;

/// How experienced a member says they are in one community.
enum MemberLevel {
  interested('Interested', 'Curious, has not started yet'),
  beginner('Beginner', 'Learning the basics'),
  novice('Novice', 'Has the basics, building confidence'),
  experienced('Experienced', 'Comfortable, happy to answer questions'),
  mentor('Mentor', 'Can teach and guide beginners');

  const MemberLevel(this.label, this.description);
  final String label;
  final String description;

  static MemberLevel parse(Object? value) => MemberLevel.values.firstWhere(
    (l) => l.name == value,
    orElse: () => MemberLevel.beginner,
  );
}

/// Where the signed-in member stands with another member.
enum PeerStatus { none, requested, incoming, connected }

/// The social MVP's data boundary. Demo data never mixes with hosted data.
class CommunityStore extends ChangeNotifier {
  CommunityStore({this.client, this.persistDemo = true});

  final SupabaseClient? client;
  final bool persistDemo;
  static const _storageKey = 'skill_sprout_community_v1';
  bool get isCloud => client != null;
  bool ready = false;
  String? userId;
  List<RecordData> profiles = [];
  List<RecordData> posts = [];
  List<RecordData> comments = [];
  List<RecordData> memberships = [];

  /// Connection requests (pending or accepted) and private messages that
  /// involve the signed-in member.
  List<RecordData> connections = [];
  List<RecordData> messages = [];

  /// False when the hosted database has not run the connections migration.
  bool socialAvailable = true;

  /// Gear and materials members trade, lend, or give away, newest first.
  List<RecordData> listings = [];

  /// False when the hosted database has not run the gear migration.
  bool gearAvailable = true;

  static const listingKinds = ['Trade', 'Lend', 'Give away'];
  static const photoBucket = 'gear-photos';
  static const maxPhotoBytes = 2 * 1024 * 1024;
  final _photoCache = <String, ImageProvider>{};

  /// The listing's photo, or null when it has none.
  ImageProvider? listingPhoto(RecordData listing) {
    final id = '${listing['id']}';
    final cached = _photoCache[id];
    if (cached != null) return cached;
    final ImageProvider? image;
    if (listing['photo_data'] is String) {
      image = MemoryImage(base64Decode(listing['photo_data'] as String));
    } else if (listing['photo_path'] is String && isCloud) {
      image = NetworkImage(
        client!.storage
            .from(photoBucket)
            .getPublicUrl(listing['photo_path'] as String),
      );
    } else {
      image = null;
    }
    if (image != null) _photoCache[id] = image;
    return image;
  }

  /// Communities started by members. The built-in ones live in MockData.
  List<RecordData> communities = [];
  bool get signedIn => userId != null;
  RecordData get profile => profiles.firstWhere(
    (p) => p['id'] == userId,
    orElse: () => {'display_name': 'Friend', 'bio': ''},
  );
  String get name => profile['display_name'] as String;
  Set<String> get joined => memberships
      .where((m) => m['user_id'] == userId)
      .map((m) => m['hobby_id'] as String)
      .toSet();
  String author(String id) =>
      profiles.firstWhere(
            (p) => p['id'] == id,
            orElse: () => {'display_name': 'Community member'},
          )['display_name']
          as String;
  List<RecordData> replies(String postId) =>
      comments.where((c) => c['post_id'] == postId).toList();

  /// Built-in communities followed by member-started ones.
  List<Hobby> get hobbies => [
    ...MockData.hobbies,
    for (final row in communities) _hobbyFrom(row),
  ];

  Hobby hobbyFor(String id) => hobbies.firstWhere(
    (h) => h.id == id,
    orElse: () => Hobby(
      id: id,
      name: 'Community',
      tagline: '',
      icon: communityIcon(null),
      tint: communityTint(communityTints.first),
      basics: const [],
    ),
  );

  Hobby _hobbyFrom(RecordData row) => Hobby(
    id: row['id'] as String,
    name: row['name'] as String,
    tagline: (row['tagline'] as String?) ?? '',
    icon: communityIcon(row['icon'] as String?),
    tint: communityTint((row['tint'] as num?)?.toInt() ?? communityTints.first),
    basics: const [],
  );

  RecordData? communityRow(String id) {
    for (final row in communities) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  /// Who started a member-made community, or null for a built-in one.
  String? creatorOf(String hobbyId) =>
      communityRow(hobbyId)?['created_by'] as String?;

  bool canEdit(String hobbyId) =>
      signedIn && creatorOf(hobbyId) != null && creatorOf(hobbyId) == userId;

  Future<void> initialize() async {
    if (isCloud) {
      userId = client!.auth.currentUser?.id;
      if (signedIn) await refresh();
    } else {
      final saved = persistDemo
          ? await SharedPreferencesAsync().getString(_storageKey)
          : null;
      if (saved != null) {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        profiles = _rows(data['profiles']);
        posts = _rows(data['posts']);
        comments = _rows(data['comments']);
        memberships = _rows(data['memberships']);
        communities = data['communities'] == null
            ? []
            : _rows(data['communities']);
        connections = data['connections'] == null
            ? []
            : _rows(data['connections']);
        messages = data['messages'] == null ? [] : _rows(data['messages']);
        listings = data['listings'] == null
            ? _seedListings()
            : _rows(data['listings']);
      } else {
        _seed();
        listings = _seedListings();
      }
    }
    ready = true;
    notifyListeners();
  }

  List<RecordData> _rows(dynamic data) =>
      (data as List).map((v) => Map<String, dynamic>.from(v as Map)).toList();

  void _seed() {
    profiles = [
      {
        'id': 'seed-maya',
        'display_name': 'Maya',
        'bio': 'Making things, one stitch at a time.',
      },
      {
        'id': 'seed-jules',
        'display_name': 'Jules',
        'bio': 'Always up for a new route.',
      },
    ];
    final stories = [
      (
        'climbing',
        'seed-jules',
        'Anyone up for a climbing session?',
        'Looking for a friendly climbing buddy this week. All experience levels welcome!',
      ),
      (
        'crochet',
        'seed-maya',
        'A little progress on my first tote',
        'The edges are finally straight! What are you working on this week?',
      ),
    ];
    posts = [
      for (final (i, story) in stories.indexed)
        {
          'id': 'seed-$i',
          'hobby_id': story.$1,
          'author_id': story.$2,
          'title': story.$3,
          'body': story.$4,
          'kind': i == 0 ? 'Meet up' : 'Project',
          'created_at': DateTime.now()
              .subtract(Duration(hours: i + 1))
              .toIso8601String(),
        },
    ];
  }

  Future<void> _save() async {
    if (!isCloud && persistDemo) {
      await SharedPreferencesAsync().setString(
        _storageKey,
        jsonEncode({
          'profiles': profiles,
          'posts': posts,
          'comments': comments,
          'memberships': memberships,
          'communities': communities,
          'connections': connections,
          'messages': messages,
          'listings': listings,
        }),
      );
    }
    notifyListeners();
  }

  Future<String?> authenticate(
    String email,
    String password, {
    required bool create,
    String displayName = '',
  }) async {
    if (!isCloud) throw StateError('Use the demo entry in local mode.');
    final response = create
        ? await client!.auth.signUp(
            email: email,
            password: password,
            data: {'display_name': displayName.trim()},
          )
        : await client!.auth.signInWithPassword(
            email: email,
            password: password,
          );
    if (response.session == null) {
      return 'Check your email to confirm your account, then sign in.';
    }
    userId = response.user!.id;
    await refresh();
    return null;
  }

  Future<void> enterDemo(String displayName) async {
    if (isCloud) {
      throw StateError('Demo mode is unavailable in a connected build.');
    }
    final name = displayName.trim();
    if (name.isEmpty) throw ArgumentError('Enter a demo name.');
    userId = 'demo-${name.toLowerCase()}';
    if (!profiles.any((p) => p['id'] == userId)) {
      profiles.add({'id': userId, 'display_name': name, 'bio': ''});
      // A friendly first request so the People tab has something to show.
      connections.add({
        'id': 'conn-${DateTime.now().microsecondsSinceEpoch}',
        'requester_id': 'seed-maya',
        'addressee_id': userId,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _save();
  }

  Future<void> refresh() async {
    if (isCloud && signedIn) {
      // Assign only after all reads succeed, preserving the last good screen.
      final result = await Future.wait([
        client!.from('profiles').select(),
        client!
            .from('community_posts')
            .select()
            .order('created_at', ascending: false)
            .limit(100),
        client!.from('community_comments').select().order('created_at'),
        // Everyone's memberships, so levels show next to their posts.
        client!.from('memberships').select(),
        // The original schema has a name but no creation timestamp.
        client!.from('hobbies').select().order('name'),
      ]);
      profiles = _rows(result[0]);
      posts = _rows(result[1]);
      comments = _rows(result[2]);
      memberships = _rows(result[3]);
      final builtIn = {for (final h in MockData.hobbies) h.id};
      communities = _rows(result[4])
          .where((row) => !builtIn.contains(row['id']))
          .toList();
      await _loadSocial();
      await _loadGear();
    }
    notifyListeners();
  }

  Future<void> _loadGear() async {
    try {
      listings = _rows(
        await client!
            .from('listings')
            .select()
            .order('created_at', ascending: false),
      );
      gearAvailable = true;
    } on PostgrestException {
      listings = [];
      gearAvailable = false;
    }
  }

  List<RecordData> _seedListings() {
    final now = DateTime.now();
    return [
      {
        'id': 'gear-seed-1',
        'owner_id': 'seed-maya',
        'hobby_id': 'crochet',
        'title': 'Bag of leftover worsted yarn',
        'description':
            'About ten partial skeins in blues and creams. Perfect for '
            'practice squares. Free to a beginner.',
        'kind': 'Give away',
        'status': 'available',
        'created_at': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        'id': 'gear-seed-2',
        'owner_id': 'seed-jules',
        'hobby_id': 'climbing',
        'title': 'Harness and belay device',
        'description':
            'Happy to lend these for a weekend if you want to try top-rope '
            'before buying your own.',
        'kind': 'Lend',
        'status': 'available',
        'created_at': now.subtract(const Duration(hours: 9)).toIso8601String(),
      },
    ];
  }

  /// Fetches only connections and messages, for polling an open chat.
  Future<void> refreshSocial() async {
    if (isCloud && signedIn) {
      await _loadSocial();
      notifyListeners();
    }
  }

  Future<void> _loadSocial() async {
    try {
      final result = await Future.wait([
        client!.from('connections').select(),
        client!.from('messages').select().order('created_at'),
      ]);
      connections = _rows(result[0]);
      messages = _rows(result[1]);
      socialAvailable = true;
    } on PostgrestException {
      // The connections migration has not been run; keep the rest working.
      connections = [];
      messages = [];
      socialAvailable = false;
    }
  }

  void _requireUser() {
    if (!signedIn) throw StateError('Please sign in first.');
  }

  Future<void> join(String hobbyId, bool value) async {
    _requireUser();
    if (!hobbies.any((h) => h.id == hobbyId)) {
      throw ArgumentError('Unknown hobby');
    }
    if (isCloud) {
      if (value) {
        await client!.from('memberships').upsert({
          'user_id': userId,
          'hobby_id': hobbyId,
        });
      } else {
        await client!
            .from('memberships')
            .delete()
            .eq('user_id', userId!)
            .eq('hobby_id', hobbyId);
      }
    }
    memberships.removeWhere(
      (m) => m['user_id'] == userId && m['hobby_id'] == hobbyId,
    );
    if (value) {
      memberships.add({
        'user_id': userId,
        'hobby_id': hobbyId,
        'level': MemberLevel.beginner.name,
      });
    }
    await _save();
  }

  /// A member's level in a community, or null if they have not joined it.
  MemberLevel? levelOf(String memberId, String hobbyId) {
    for (final m in memberships) {
      if (m['user_id'] == memberId && m['hobby_id'] == hobbyId) {
        return MemberLevel.parse(m['level']);
      }
    }
    return null;
  }

  Future<void> setLevel(String hobbyId, MemberLevel level) async {
    _requireUser();
    final row = memberships.firstWhere(
      (m) => m['user_id'] == userId && m['hobby_id'] == hobbyId,
      orElse: () => throw StateError('Join this community to set your level.'),
    );
    if (isCloud) {
      await client!
          .from('memberships')
          .update({'level': level.name})
          .eq('user_id', userId!)
          .eq('hobby_id', hobbyId);
    }
    row['level'] = level.name;
    await _save();
  }

  Future<void> publish(
    String hobbyId,
    String title,
    String body,
    String kind,
  ) async {
    _requireUser();
    if (!joined.contains(hobbyId)) {
      throw StateError('Join this community before posting.');
    }
    if (title.trim().isEmpty || body.trim().isEmpty) {
      throw ArgumentError('Add a title and message.');
    }
    if (title.trim().length > 120 ||
        body.trim().length > 4000 ||
        !['Project', 'Question', 'Meet up'].contains(kind)) {
      throw ArgumentError('Check the post length and type.');
    }
    final data = {
      'hobby_id': hobbyId,
      'author_id': userId,
      'title': title.trim(),
      'body': body.trim(),
      'kind': kind,
    };
    if (isCloud) {
      final row = await client!
          .from('community_posts')
          .insert(data)
          .select()
          .single();
      posts.insert(0, row);
    } else {
      posts.insert(0, {
        ...data,
        'id': 'post-${DateTime.now().microsecondsSinceEpoch}',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _save();
  }

  /// Deletes one of the member's own posts along with its replies.
  Future<void> deletePost(String postId) async {
    _requireUser();
    final post = posts.firstWhere(
      (p) => p['id'] == postId,
      orElse: () => throw StateError('This post no longer exists.'),
    );
    if (post['author_id'] != userId) {
      throw StateError('Only the author can delete this post.');
    }
    if (isCloud) {
      // Replies go with the post (on delete cascade). An empty result means
      // the delete policy is missing, so say how to fix it.
      final deleted = await client!
          .from('community_posts')
          .delete()
          .eq('id', postId)
          .select('id');
      if (deleted.isEmpty) {
        throw StateError(
          'Run the 202612040006_delete_posts migration to allow deleting posts.',
        );
      }
    }
    posts.removeWhere((p) => p['id'] == postId);
    comments.removeWhere((c) => c['post_id'] == postId);
    await _save();
  }

  Future<void> reply(String postId, String body) async {
    _requireUser();
    if (body.trim().isEmpty) throw ArgumentError('Write a reply first.');
    if (body.trim().length > 2000) {
      throw ArgumentError('Keep replies under 2000 characters.');
    }
    final post = posts.firstWhere((p) => p['id'] == postId);
    if (!joined.contains(post['hobby_id'])) {
      throw StateError('Join this community to reply.');
    }
    final data = {'post_id': postId, 'author_id': userId, 'body': body.trim()};
    if (isCloud) {
      comments.add(
        await client!.from('community_comments').insert(data).select().single(),
      );
    } else {
      comments.add({
        ...data,
        'id': 'reply-${DateTime.now().microsecondsSinceEpoch}',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _save();
  }

  Future<void> updateProfile(String displayName, String bio) async {
    _requireUser();
    if (displayName.trim().isEmpty) {
      throw ArgumentError('Enter a display name.');
    }
    if (displayName.trim().length > 40 || bio.trim().length > 160) {
      throw ArgumentError(
        'Keep your name under 40 characters and bio under 160.',
      );
    }
    final data = {'display_name': displayName.trim(), 'bio': bio.trim()};
    if (isCloud) await client!.from('profiles').update(data).eq('id', userId!);
    profile.addAll(data);
    await _save();
  }

  Future<void> signOut() async {
    if (isCloud) await client!.auth.signOut();
    userId = null;
    if (isCloud) {
      profiles = [];
      posts = [];
      comments = [];
      memberships = [];
      communities = [];
      connections = [];
      messages = [];
      listings = [];
    }
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Gear swap
  // -------------------------------------------------------------------------

  void _requireGear() {
    _requireUser();
    if (!gearAvailable) {
      throw StateError('Gear swap is not set up yet. Run the gear migration.');
    }
  }

  RecordData _listing(String id) => listings.firstWhere(
    (l) => l['id'] == id,
    orElse: () => throw StateError('That listing no longer exists.'),
  );

  Future<RecordData> createListing({
    required String hobbyId,
    required String title,
    required String description,
    required String kind,
    Uint8List? photo,
    String photoType = 'image/jpeg',
  }) async {
    _requireGear();
    if (photo != null && photo.length > maxPhotoBytes) {
      throw ArgumentError('That photo is too large. Choose one under 2 MB.');
    }
    final cleanTitle = title.trim();
    final cleanDescription = description.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 80) {
      throw ArgumentError('Give the item a name of up to 80 characters.');
    }
    if (cleanDescription.length > 1000) {
      throw ArgumentError('Keep the description under 1000 characters.');
    }
    if (!listingKinds.contains(kind)) {
      throw ArgumentError('Choose trade, lend, or give away.');
    }
    if (!hobbies.any((h) => h.id == hobbyId)) {
      throw ArgumentError('Choose a community for this item.');
    }
    final data = {
      'owner_id': userId,
      'hobby_id': hobbyId,
      'title': cleanTitle,
      'description': cleanDescription,
      'kind': kind,
    };
    final RecordData row;
    if (isCloud) {
      String? path;
      if (photo != null) {
        final ext = photoType.split('/').last.replaceAll('jpeg', 'jpg');
        path = '$userId/${DateTime.now().microsecondsSinceEpoch}.$ext';
        await client!.storage
            .from(photoBucket)
            .uploadBinary(
              path,
              photo,
              fileOptions: FileOptions(contentType: photoType),
            );
      }
      try {
        row = await client!
            .from('listings')
            .insert({...data, 'photo_path': ?path})
            .select()
            .single();
      } catch (_) {
        // Do not leave an orphaned photo behind.
        if (path != null) {
          await client!.storage.from(photoBucket).remove([path]).catchError(
            (_) => <FileObject>[],
          );
        }
        rethrow;
      }
    } else {
      row = {
        ...data,
        // The demo keeps small photos inline, in this browser's storage.
        if (photo != null) 'photo_data': base64Encode(photo),
        'id': 'gear-${DateTime.now().microsecondsSinceEpoch}',
        'status': 'available',
        'created_at': DateTime.now().toIso8601String(),
      };
    }
    listings.insert(0, row);
    await _save();
    return row;
  }

  Future<void> setListingClaimed(String id, bool claimed) async {
    _requireGear();
    final row = _listing(id);
    if (row['owner_id'] != userId) {
      throw StateError('Only the owner can change this listing.');
    }
    final status = claimed ? 'claimed' : 'available';
    if (isCloud) {
      await client!.from('listings').update({'status': status}).eq('id', id);
    }
    row['status'] = status;
    await _save();
  }

  Future<void> deleteListing(String id) async {
    _requireGear();
    final row = _listing(id);
    if (row['owner_id'] != userId) {
      throw StateError('Only the owner can remove this listing.');
    }
    if (isCloud) {
      await client!.from('listings').delete().eq('id', id);
      final path = row['photo_path'] as String?;
      if (path != null) {
        // Best effort: the listing is gone even if the photo lingers.
        await client!.storage.from(photoBucket).remove([path]).catchError(
          (_) => <FileObject>[],
        );
      }
    }
    listings.remove(row);
    _photoCache.remove(id);
    await _save();
  }

  // -------------------------------------------------------------------------
  // Connections and private messages
  // -------------------------------------------------------------------------

  /// Every other member, by name.
  List<RecordData> get people =>
      profiles.where((p) => p['id'] != userId).toList()..sort(
        (a, b) => '${a['display_name']}'.toLowerCase().compareTo(
          '${b['display_name']}'.toLowerCase(),
        ),
      );

  RecordData? connectionWith(String otherId) {
    for (final c in connections) {
      final pair = {c['requester_id'], c['addressee_id']};
      if (pair.contains(userId) && pair.contains(otherId)) return c;
    }
    return null;
  }

  PeerStatus peerStatus(String otherId) {
    final c = connectionWith(otherId);
    if (c == null) return PeerStatus.none;
    if (c['status'] == 'accepted') return PeerStatus.connected;
    return c['requester_id'] == userId
        ? PeerStatus.requested
        : PeerStatus.incoming;
  }

  List<String> _peopleWhere(PeerStatus state) => [
    for (final p in people)
      if (peerStatus(p['id'] as String) == state) p['id'] as String,
  ];

  List<String> get incomingRequests => _peopleWhere(PeerStatus.incoming);
  List<String> get connectedPeople => _peopleWhere(PeerStatus.connected);

  void _requireSocial() {
    _requireUser();
    if (!socialAvailable) {
      throw StateError(
        'Connections are not set up yet. Run the connections migration.',
      );
    }
  }

  Future<void> requestConnection(String otherId) async {
    _requireSocial();
    if (otherId == userId) {
      throw ArgumentError('You cannot connect to yourself.');
    }
    if (connectionWith(otherId) != null) return;
    final data = {
      'requester_id': userId,
      'addressee_id': otherId,
      'status': 'pending',
    };
    if (isCloud) {
      connections.add(
        await client!.from('connections').insert(data).select().single(),
      );
    } else {
      connections.add({
        ...data,
        'id': 'conn-${DateTime.now().microsecondsSinceEpoch}',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _save();
  }

  Future<void> acceptConnection(String otherId) async {
    _requireSocial();
    final c = connectionWith(otherId);
    if (c == null || c['addressee_id'] != userId) {
      throw StateError('There is no request from this member to accept.');
    }
    if (isCloud) {
      await client!
          .from('connections')
          .update({'status': 'accepted'})
          .eq('id', c['id']);
    }
    c['status'] = 'accepted';
    await _save();
  }

  /// Declines or cancels a request, or removes an existing connection.
  Future<void> removeConnection(String otherId) async {
    _requireSocial();
    final c = connectionWith(otherId);
    if (c == null) return;
    if (isCloud) await client!.from('connections').delete().eq('id', c['id']);
    connections.remove(c);
    await _save();
  }

  /// Messages between the signed-in member and [otherId], oldest first.
  List<RecordData> conversation(String otherId) => messages
      .where(
        (m) =>
            (m['sender_id'] == userId && m['recipient_id'] == otherId) ||
            (m['sender_id'] == otherId && m['recipient_id'] == userId),
      )
      .toList();

  Future<void> sendMessage(String otherId, String body) async {
    _requireSocial();
    if (peerStatus(otherId) != PeerStatus.connected) {
      throw StateError('Connect with this member before messaging.');
    }
    final text = body.trim();
    if (text.isEmpty) throw ArgumentError('Write a message first.');
    if (text.length > 2000) {
      throw ArgumentError('Keep messages under 2000 characters.');
    }
    final data = {'sender_id': userId, 'recipient_id': otherId, 'body': text};
    if (isCloud) {
      messages.add(
        await client!.from('messages').insert(data).select().single(),
      );
    } else {
      messages.add({
        ...data,
        'id': 'msg-${DateTime.now().microsecondsSinceEpoch}',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _save();
  }

  // -------------------------------------------------------------------------
  // Member-started communities
  // -------------------------------------------------------------------------

  RecordData _checkCommunity(
    String name,
    String tagline,
    String icon,
    int tint, {
    String? editing,
  }) {
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final cleanTagline = tagline.trim();
    if (cleanName.length < 2 || cleanName.length > 40) {
      throw ArgumentError('Give the community a name of 2 to 40 characters.');
    }
    if (cleanTagline.isEmpty || cleanTagline.length > 80) {
      throw ArgumentError('Add a tagline of up to 80 characters.');
    }
    if (!communityIcons.containsKey(icon) || !communityTints.contains(tint)) {
      throw ArgumentError('Pick an icon and a colour.');
    }
    final taken = hobbies.any(
      (h) => h.id != editing && h.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (taken) {
      throw ArgumentError('A community called "$cleanName" already exists.');
    }
    return {
      'name': cleanName,
      'tagline': cleanTagline,
      'icon': icon,
      'tint': tint,
    };
  }

  String _newCommunityId(String name) {
    var slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > 30) slug = slug.substring(0, 30);
    if (slug.isEmpty) slug = 'community';
    final suffix = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$slug-$suffix';
  }

  /// Starts a community, makes the creator its first member, and returns it.
  Future<Hobby> createCommunity({
    required String name,
    required String tagline,
    required String icon,
    required int tint,
  }) async {
    _requireUser();
    final data = {
      ..._checkCommunity(name, tagline, icon, tint),
      'id': _newCommunityId(name),
      'created_by': userId,
    };
    if (isCloud) {
      communities.add(
        await client!.from('hobbies').insert(data).select().single(),
      );
    } else {
      communities.add({
        ...data,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    final id = data['id'] as String;
    await join(id, true);
    return hobbyFor(id);
  }

  /// Lets a community's creator change its name, tagline, icon and colour.
  Future<void> updateCommunity(
    String hobbyId, {
    required String name,
    required String tagline,
    required String icon,
    required int tint,
  }) async {
    _requireUser();
    final row = communityRow(hobbyId);
    if (row == null || row['created_by'] != userId) {
      throw StateError(
        'Only the person who started this community can edit it.',
      );
    }
    final data = _checkCommunity(name, tagline, icon, tint, editing: hobbyId);
    if (isCloud) {
      await client!.from('hobbies').update(data).eq('id', hobbyId);
    }
    row.addAll(data);
    await _save();
  }
}
