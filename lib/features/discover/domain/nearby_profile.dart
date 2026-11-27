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

  factory NearbyProfile.fromJson(Map<String, dynamic> json) => NearbyProfile(
    id: json['id'] as String,
    username: json['username'] as String,
    name: json['name'] as String,
    initials: json['initials'] as String,
    occupation: json['occupation'] as String? ?? '',
    interests: (json['interests'] as List<dynamic>).cast<String>(),
    sharedInterestCount: json['sharedInterestCount'] as int,
    hasActiveStory: json['hasActiveStory'] as bool,
    verified: json['verified'] as bool,
    isFriend: json['isFriend'] as bool,
    isFollowing: json['isFollowing'] as bool,
  );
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

class AvailabilitySnapshot {
  const AvailabilitySnapshot({required this.mode, this.pauseUntil});

  final AvailabilityMode mode;
  final DateTime? pauseUntil;
}
