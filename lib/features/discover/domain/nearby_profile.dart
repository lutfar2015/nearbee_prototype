class NearbyProfile {
  const NearbyProfile({
    required this.id,
    required this.username,
    required this.name,
    required this.initials,
    required this.occupation,
    required this.interests,
    required this.sharedInterestCount,
    required this.hasActiveStory,
    required this.verified,
    required this.isFriend,
    required this.isFollowing,
  });

  final String id;
  final String username;
  final String name;
  final String initials;
  final String occupation;
  final List<String> interests;
  final int sharedInterestCount;
  final bool hasActiveStory;
  final bool verified;
  final bool isFriend;
  final bool isFollowing;
}

enum AvailabilityMode { available, invisible, paused }

enum DiscoveryViewState {
  loading,
  ready,
  empty,
  error,
  offline,
  locationDenied,
}

class RecentProfile {
  const RecentProfile({required this.profile, required this.dayLabel});

  final NearbyProfile profile;
  final String dayLabel;
}
