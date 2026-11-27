import 'dart:async';

import '../domain/nearby_profile.dart';
import 'discovery_repository.dart';

class MockDiscoveryRepository implements DiscoveryRepository {
  MockDiscoveryRepository({List<NearbyProfile>? profiles})
    : _profiles = profiles ?? demoProfiles;

  static const demoProfiles = <NearbyProfile>[
    NearbyProfile(
      id: 'person-01',
      username: 'maya.rahman',
      name: 'Maya Rahman',
      initials: 'MR',
      occupation: 'Designer',
      interests: ['Design', 'Coffee', 'Photography', 'Travel'],
      sharedInterestCount: 2,
      hasActiveStory: true,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-02',
      username: 'samir.h',
      name: 'Samir Hasan',
      initials: 'SH',
      occupation: 'Engineer',
      interests: ['Music', 'Technology', 'Running'],
      sharedInterestCount: 1,
      hasActiveStory: false,
      verified: true,
      isFriend: true,
      isFollowing: true,
    ),
    NearbyProfile(
      id: 'person-03',
      username: 'nina.k',
      name: 'Nina Karim',
      initials: 'NK',
      occupation: 'Student',
      interests: ['Books', 'Nature', 'Art'],
      sharedInterestCount: 2,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-04',
      username: 'arif.draws',
      name: 'Arif Chowdhury',
      initials: 'AC',
      occupation: 'Artist',
      interests: ['Art', 'Food', 'Music'],
      sharedInterestCount: 1,
      hasActiveStory: true,
      verified: false,
      isFriend: false,
      isFollowing: true,
    ),
    NearbyProfile(
      id: 'person-05',
      username: 'talia.creates',
      name: 'Talia Ahmed',
      initials: 'TA',
      occupation: 'Creator',
      interests: ['Film', 'Travel', 'Food'],
      sharedInterestCount: 3,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-06',
      username: 'jules.m',
      name: 'Jules Morgan',
      initials: 'JM',
      occupation: 'Teacher',
      interests: ['Books', 'Fitness', 'Nature'],
      sharedInterestCount: 1,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-07',
      username: 'lee.park',
      name: 'Lee Park',
      initials: 'LP',
      occupation: 'Founder',
      interests: ['Technology', 'Design', 'Business'],
      sharedInterestCount: 2,
      hasActiveStory: true,
      verified: true,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-08',
      username: 'zara.ali',
      name: 'Zara Ali',
      initials: 'ZA',
      occupation: 'Photographer',
      interests: ['Photography', 'Travel', 'Art'],
      sharedInterestCount: 2,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-09',
      username: 'noah.lee',
      name: 'Noah Lee',
      initials: 'NL',
      occupation: 'Musician',
      interests: ['Music', 'Coffee', 'Film'],
      sharedInterestCount: 2,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-10',
      username: 'imani.r',
      name: 'Imani Reed',
      initials: 'IR',
      occupation: 'Healthcare',
      interests: ['Fitness', 'Food', 'Nature'],
      sharedInterestCount: 1,
      hasActiveStory: true,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-11',
      username: 'dev.sen',
      name: 'Dev Sen',
      initials: 'DS',
      occupation: 'Freelancer',
      interests: ['Technology', 'Games', 'Film'],
      sharedInterestCount: 1,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-12',
      username: 'ella.j',
      name: 'Ella James',
      initials: 'EJ',
      occupation: 'Marketing',
      interests: ['Travel', 'Food', 'Books'],
      sharedInterestCount: 2,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-13',
      username: 'omar.k',
      name: 'Omar Khan',
      initials: 'OK',
      occupation: 'Student',
      interests: ['Art', 'Games', 'Music'],
      sharedInterestCount: 1,
      hasActiveStory: false,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
    NearbyProfile(
      id: 'person-14',
      username: 'ana.m',
      name: 'Ana Malik',
      initials: 'AM',
      occupation: 'Designer',
      interests: ['Design', 'Nature', 'Travel'],
      sharedInterestCount: 2,
      hasActiveStory: true,
      verified: false,
      isFriend: false,
      isFollowing: false,
    ),
  ];

  static final demoRecent = <RecentProfile>[
    RecentProfile(profile: demoProfiles[1], dayLabel: 'Today'),
    RecentProfile(profile: demoProfiles[4], dayLabel: 'Yesterday'),
    RecentProfile(profile: demoProfiles[8], dayLabel: 'This week'),
  ];

  final List<NearbyProfile> _profiles;
  final _updates = StreamController<List<NearbyProfile>>.broadcast();
  bool _recentCleared = false;
  AvailabilityMode _availability = AvailabilityMode.available;
  DateTime? _pauseUntil;

  @override
  Future<AvailabilitySnapshot> fetchAvailability() async =>
      AvailabilitySnapshot(mode: _availability, pauseUntil: _pauseUntil);

  @override
  Future<List<NearbyProfile>> fetchNearby() async =>
      List<NearbyProfile>.unmodifiable(_profiles);

  @override
  Future<List<RecentProfile>> fetchRecent() async =>
      _recentCleared ? const [] : demoRecent;

  @override
  Future<void> clearRecent() async {
    _recentCleared = true;
  }

  @override
  Future<void> sendPresenceHeartbeat() async {}

  @override
  Future<void> setAvailability(
    AvailabilityMode mode, {
    DateTime? pauseUntil,
  }) async {
    _availability = mode;
    _pauseUntil = mode == AvailabilityMode.paused ? pauseUntil : null;
  }

  @override
  Stream<List<NearbyProfile>> get updates => _updates.stream;

  void emitUpdate(List<NearbyProfile> profiles) {
    _updates.add(List<NearbyProfile>.unmodifiable(profiles));
  }

  @override
  Future<void> dispose() => _updates.close();
}
