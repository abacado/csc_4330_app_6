import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:skill_sprout/state/community_store.dart';

void main() {
  test('membership gates publishing and replies; two identities share conversations', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    await store.enterDemo('Abigail');
    await expectLater(
      store.publish('crochet', 'Scarf', 'Hello', 'Project'),
      throwsStateError,
    );
    await store.join('crochet', true);
    await store.publish('crochet', 'Scarf', 'Hello', 'Project');
    final id = store.posts.first['id'] as String;
    await store.signOut();
    await store.enterDemo('Jordan');
    expect(store.joined, isEmpty);
    await expectLater(store.reply(id, 'Hello back'), throwsStateError);
    await store.join('crochet', true);
    await expectLater(store.reply(id, '   '), throwsArgumentError);
    await store.reply(id, 'Hello back');
    await store.signOut();
    await store.enterDemo('Abigail');
    expect(store.joined, contains('crochet'));
    expect(store.replies(id).single['body'], 'Hello back');
    expect(store.author(store.replies(id).single['author_id']), 'Jordan');
    await store.join('crochet', false);
    await expectLater(
      store.publish('crochet', 'Again', 'Hello', 'Project'),
      throwsStateError,
    );
  });

  test(
    'members start communities, join them, and only creators can edit',
    () async {
      final store = CommunityStore(persistDemo: false);
      addTearDown(store.dispose);
      await store.initialize();
      await store.enterDemo('Abigail');

      // Validation: name, tagline, icon, colour and unique names.
      await expectLater(
        store.createCommunity(
          name: 'A',
          tagline: 'x',
          icon: 'art',
          tint: 0x4E7A4F,
        ),
        throwsArgumentError,
      );
      await expectLater(
        store.createCommunity(
          name: 'Painting',
          tagline: '  ',
          icon: 'art',
          tint: 0x4E7A4F,
        ),
        throwsArgumentError,
      );
      await expectLater(
        store.createCommunity(
          name: 'Painting',
          tagline: 'Colour',
          icon: 'nope',
          tint: 0x4E7A4F,
        ),
        throwsArgumentError,
      );
      await expectLater(
        store.createCommunity(
          name: 'crochet',
          tagline: 'Again',
          icon: 'craft',
          tint: 0x4E7A4F,
        ),
        throwsArgumentError,
      );

      final painting = await store.createCommunity(
        name: '  Watercolour   painting ',
        tagline: 'Brushes, paper, and happy accidents',
        icon: 'art',
        tint: 0x3F7C80,
      );
      expect(painting.name, 'Watercolour painting');
      expect(store.hobbies.map((h) => h.id), contains(painting.id));
      expect(store.joined, contains(painting.id));
      expect(store.canEdit(painting.id), isTrue);
      expect(store.canEdit('crochet'), isFalse);

      // The creator's community works like any other.
      await store.publish(painting.id, 'First wash', 'Hello', 'Project');
      await store.updateCommunity(
        painting.id,
        name: 'Watercolours',
        tagline: 'Wet on wet',
        icon: 'art',
        tint: 0x6B5288,
      );
      expect(store.hobbyFor(painting.id).name, 'Watercolours');

      // Another member can join and post, but not edit.
      await store.signOut();
      await store.enterDemo('Jordan');
      expect(store.canEdit(painting.id), isFalse);
      await expectLater(
        store.updateCommunity(
          painting.id,
          name: 'Mine now',
          tagline: 'Nope',
          icon: 'art',
          tint: 0x6B5288,
        ),
        throwsStateError,
      );
      await store.join(painting.id, true);
      await store.publish(painting.id, 'Hi all', 'New here', 'Question');
      expect(
        store.posts.where((p) => p['hobby_id'] == painting.id),
        hasLength(2),
      );
    },
  );

  test('members connect, then message each other privately', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    await store.enterDemo('Abigail');
    // New demo members get a starter request from Maya.
    expect(store.incomingRequests, ['seed-maya']);
    await store.acceptConnection('seed-maya');
    expect(store.connectedPeople, ['seed-maya']);

    await store.signOut();
    await store.enterDemo('Jordan');
    await store.removeConnection('seed-maya'); // decline Maya
    expect(store.peerStatus('seed-maya'), PeerStatus.none);
    await expectLater(
      store.sendMessage('demo-abigail', 'Hi'),
      throwsStateError,
    );
    await store.requestConnection('demo-abigail');
    expect(store.peerStatus('demo-abigail'), PeerStatus.requested);
    await expectLater(store.acceptConnection('demo-abigail'), throwsStateError);

    await store.signOut();
    await store.enterDemo('Abigail');
    expect(store.peerStatus('demo-jordan'), PeerStatus.incoming);
    await store.acceptConnection('demo-jordan');
    await expectLater(
      store.sendMessage('demo-jordan', '  '),
      throwsArgumentError,
    );
    await store.sendMessage('demo-jordan', 'Want to climb Saturday?');

    await store.signOut();
    await store.enterDemo('Jordan');
    expect(
      store.conversation('demo-abigail').single['body'],
      'Want to climb Saturday?',
    );
    await store.sendMessage('demo-abigail', 'Yes!');
    expect(store.conversation('demo-abigail'), hasLength(2));
    // Nobody else can read the conversation.
    expect(store.conversation('seed-maya'), isEmpty);

    await store.removeConnection('demo-abigail');
    await expectLater(
      store.sendMessage('demo-abigail', 'Hi'),
      throwsStateError,
    );
  });

  test('members set their own level in each community they join', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    await store.enterDemo('Abigail');
    expect(store.levelOf('demo-abigail', 'crochet'), isNull);
    await expectLater(
      store.setLevel('crochet', MemberLevel.mentor),
      throwsStateError,
    );
    await store.join('crochet', true);
    expect(store.levelOf('demo-abigail', 'crochet'), MemberLevel.beginner);
    await store.setLevel('crochet', MemberLevel.experienced);
    await store.join('hiking', true);
    expect(store.levelOf('demo-abigail', 'crochet'), MemberLevel.experienced);
    expect(store.levelOf('demo-abigail', 'hiking'), MemberLevel.beginner);

    // Other members see the level next to Abigail's name.
    await store.signOut();
    await store.enterDemo('Jordan');
    expect(store.levelOf('demo-abigail', 'crochet'), MemberLevel.experienced);
  });

  test('members list gear, and only owners can change their listings', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    expect(store.listings, hasLength(2)); // demo seed items
    await store.enterDemo('Abigail');
    await expectLater(
      store.createListing(
        hobbyId: 'crochet',
        title: '  ',
        description: '',
        kind: 'Trade',
      ),
      throwsArgumentError,
    );
    await expectLater(
      store.createListing(
        hobbyId: 'crochet',
        title: 'Hooks',
        description: '',
        kind: 'Sell',
      ),
      throwsArgumentError,
    );
    final item = await store.createListing(
      hobbyId: 'crochet',
      title: 'Set of bamboo hooks',
      description: 'Sizes 3 to 6 mm.',
      kind: 'Give away',
    );
    expect(store.listings.first['id'], item['id']);
    await store.setListingClaimed(item['id'], true);
    expect(item['status'], 'claimed');

    await store.signOut();
    await store.enterDemo('Jordan');
    await expectLater(
      store.setListingClaimed(item['id'], false),
      throwsStateError,
    );
    await expectLater(store.deleteListing(item['id']), throwsStateError);

    await store.signOut();
    await store.enterDemo('Abigail');
    await store.deleteListing(item['id']);
    expect(store.listings.where((l) => l['id'] == item['id']), isEmpty);
  });

  test('demo listings keep their photo on this device', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    await store.enterDemo('Abigail');
    await expectLater(
      store.createListing(
        hobbyId: 'crochet',
        title: 'Too big',
        description: '',
        kind: 'Trade',
        photo: Uint8List(CommunityStore.maxPhotoBytes + 1),
      ),
      throwsArgumentError,
    );
    final photo = Uint8List.fromList([1, 2, 3, 4]);
    final item = await store.createListing(
      hobbyId: 'crochet',
      title: 'Yarn swift',
      description: '',
      kind: 'Lend',
      photo: photo,
    );
    expect(store.listingPhoto(item), isNotNull);
    expect(store.listingPhoto(store.listings.last), isNull);
  });

  test('only the author can delete a post, and its replies go with it', () async {
    final store = CommunityStore(persistDemo: false);
    addTearDown(store.dispose);
    await store.initialize();
    await store.enterDemo('Abigail');
    await store.join('crochet', true);
    await store.publish('crochet', 'Granny squares', 'Tips?', 'Question');
    final id = store.posts.first['id'] as String;
    await store.signOut();
    await store.enterDemo('Jordan');
    await store.join('crochet', true);
    await store.reply(id, 'Use a bigger hook');
    await expectLater(store.deletePost(id), throwsStateError);
    await store.signOut();
    await store.enterDemo('Abigail');
    await store.deletePost(id);
    expect(store.posts.where((p) => p['id'] == id), isEmpty);
    expect(store.replies(id), isEmpty);
  });
}
