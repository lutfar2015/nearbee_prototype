import 'nearby_profile.dart';

class DiscoveryState {
  const DiscoveryState({
    this.availability = AvailabilityMode.available,
    this.viewState = DiscoveryViewState.ready,
    this.profiles = const [],
    this.pauseUntil,
    this.reduceMotion = false,
  });

  final AvailabilityMode availability;
  final DiscoveryViewState viewState;
  final List<NearbyProfile> profiles;
  final DateTime? pauseUntil;
  final bool reduceMotion;

  DiscoveryState copyWith({
    AvailabilityMode? availability,
    DiscoveryViewState? viewState,
    List<NearbyProfile>? profiles,
    DateTime? pauseUntil,
    bool clearPause = false,
    bool? reduceMotion,
  }) => DiscoveryState(
    availability: availability ?? this.availability,
    viewState: viewState ?? this.viewState,
    profiles: profiles ?? this.profiles,
    pauseUntil: clearPause ? null : pauseUntil ?? this.pauseUntil,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );
}
