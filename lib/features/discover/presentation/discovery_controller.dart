import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/discovery_repository.dart';
import '../data/mock_discovery_repository.dart';
import '../domain/discovery_state.dart';
import '../domain/nearby_profile.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  final repository = MockDiscoveryRepository();
  ref.onDispose(() => repository.dispose());
  return repository;
});

final discoveryControllerProvider =
    NotifierProvider<DiscoveryController, DiscoveryState>(
      DiscoveryController.new,
    );

class DiscoveryController extends Notifier<DiscoveryState> {
  StreamSubscription<List<NearbyProfile>>? _updates;

  @override
  DiscoveryState build() {
    final repository = ref.read(discoveryRepositoryProvider);
    _updates = repository.updates.listen((profiles) {
      state = state.copyWith(
        profiles: profiles,
        viewState: profiles.isEmpty
            ? DiscoveryViewState.empty
            : DiscoveryViewState.ready,
      );
    });
    ref.onDispose(() {
      unawaited(_updates?.cancel());
    });
    return const DiscoveryState(profiles: MockDiscoveryRepository.demoProfiles);
  }

  Future<void> setAvailability(
    AvailabilityMode mode, {
    DateTime? pauseUntil,
  }) async {
    await ref
        .read(discoveryRepositoryProvider)
        .setAvailability(mode, pauseUntil: pauseUntil);
    state = state.copyWith(
      availability: mode,
      pauseUntil: pauseUntil,
      clearPause: mode != AvailabilityMode.paused,
    );
  }

  Future<void> refreshNearby() async {
    state = state.copyWith(viewState: DiscoveryViewState.loading);
    final profiles = await ref.read(discoveryRepositoryProvider).fetchNearby();
    state = state.copyWith(
      profiles: profiles,
      viewState: profiles.isEmpty
          ? DiscoveryViewState.empty
          : DiscoveryViewState.ready,
    );
  }

  Future<List<RecentProfile>> fetchRecent() =>
      ref.read(discoveryRepositoryProvider).fetchRecent();

  Future<void> clearRecent() =>
      ref.read(discoveryRepositoryProvider).clearRecent();

  Future<void> sendPresenceHeartbeat() =>
      ref.read(discoveryRepositoryProvider).sendPresenceHeartbeat();

  void showPreviewState(DiscoveryViewState viewState) {
    state = state.copyWith(viewState: viewState);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
  }
}
