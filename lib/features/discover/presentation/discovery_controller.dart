import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/api_auth_gateway.dart';
import '../../auth/data/auth_gateway.dart';
import '../../auth/domain/app_session.dart';
import '../../../core/location/nearby_location.dart';
import '../data/api_discovery_repository.dart';
import '../data/discovery_repository.dart';
import '../data/mock_discovery_repository.dart';
import '../data/unavailable_discovery_repository.dart';
import '../domain/discovery_state.dart';
import '../domain/nearby_profile.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  final gateway = appSession.authGateway;
  final DiscoveryRepository repository;
  if (gateway is ApiAuthGateway) {
    repository = ApiDiscoveryRepository(gateway, NearbyLocationService());
  } else if (gateway is UnavailableAuthGateway) {
    repository = const UnavailableDiscoveryRepository();
  } else {
    repository = MockDiscoveryRepository();
  }
  ref.onDispose(() => unawaited(repository.dispose()));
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
    _updates = repository.updates.listen(
      (profiles) {
        state = state.copyWith(
          profiles: profiles,
          viewState: profiles.isEmpty
              ? DiscoveryViewState.empty
              : DiscoveryViewState.ready,
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        state = state.copyWith(viewState: _viewStateFor(error));
      },
    );
    ref.onDispose(() {
      unawaited(_updates?.cancel());
    });
    final isMock = repository is MockDiscoveryRepository;
    final initial = DiscoveryState(
      profiles: isMock ? MockDiscoveryRepository.demoProfiles : const [],
      viewState: isMock ? DiscoveryViewState.ready : DiscoveryViewState.loading,
    );
    unawaited(_restore(repository));
    return initial;
  }

  Future<void> _restore(DiscoveryRepository repository) async {
    try {
      final availability = await repository.fetchAvailability();
      state = state.copyWith(
        availability: availability.mode,
        pauseUntil: availability.pauseUntil,
        clearPause: availability.pauseUntil == null,
      );
      if (availability.mode != AvailabilityMode.available) {
        state = state.copyWith(
          profiles: const [],
          viewState: DiscoveryViewState.empty,
        );
        return;
      }
      if (!appSession.mockLocationGranted &&
          repository is ApiDiscoveryRepository) {
        state = state.copyWith(viewState: DiscoveryViewState.locationDenied);
        await repository.setAvailability(AvailabilityMode.invisible);
        state = state.copyWith(
          availability: AvailabilityMode.invisible,
          clearPause: true,
        );
        return;
      }
      await repository.sendPresenceHeartbeat();
      final profiles = await repository.fetchNearby();
      state = state.copyWith(
        profiles: profiles,
        viewState: profiles.isEmpty
            ? DiscoveryViewState.empty
            : DiscoveryViewState.ready,
      );
    } catch (error) {
      state = state.copyWith(viewState: _viewStateFor(error));
    }
  }

  Future<void> setAvailability(
    AvailabilityMode mode, {
    DateTime? pauseUntil,
  }) async {
    final repository = ref.read(discoveryRepositoryProvider);
    try {
      if (mode == AvailabilityMode.available &&
          !appSession.mockLocationGranted &&
          repository is ApiDiscoveryRepository) {
        state = state.copyWith(viewState: DiscoveryViewState.locationDenied);
        return;
      }
      await repository.setAvailability(mode, pauseUntil: pauseUntil);
      state = state.copyWith(
        availability: mode,
        pauseUntil: pauseUntil,
        clearPause: mode != AvailabilityMode.paused,
      );
      if (mode == AvailabilityMode.available) {
        await repository.sendPresenceHeartbeat();
        final profiles = await repository.fetchNearby();
        state = state.copyWith(
          profiles: profiles,
          viewState: profiles.isEmpty
              ? DiscoveryViewState.empty
              : DiscoveryViewState.ready,
        );
      } else {
        state = state.copyWith(
          profiles: const [],
          viewState: DiscoveryViewState.empty,
        );
      }
    } catch (error) {
      state = state.copyWith(viewState: _viewStateFor(error));
    }
  }

  Future<void> refreshNearby() async {
    state = state.copyWith(viewState: DiscoveryViewState.loading);
    final repository = ref.read(discoveryRepositoryProvider);
    try {
      if (state.availability == AvailabilityMode.available) {
        if (!appSession.mockLocationGranted &&
            repository is ApiDiscoveryRepository) {
          await repository.setAvailability(AvailabilityMode.invisible);
          state = state.copyWith(
            availability: AvailabilityMode.invisible,
            clearPause: true,
          );
          state = state.copyWith(viewState: DiscoveryViewState.locationDenied);
          return;
        }
        await repository.sendPresenceHeartbeat();
      }
      final profiles = await repository.fetchNearby();
      state = state.copyWith(
        profiles: profiles,
        viewState: profiles.isEmpty
            ? DiscoveryViewState.empty
            : DiscoveryViewState.ready,
      );
    } catch (error) {
      state = state.copyWith(viewState: _viewStateFor(error));
    }
  }

  Future<List<RecentProfile>> fetchRecent() =>
      ref.read(discoveryRepositoryProvider).fetchRecent();

  Future<void> clearRecent() =>
      ref.read(discoveryRepositoryProvider).clearRecent();

  Future<void> sendPresenceHeartbeat() async {
    try {
      await ref.read(discoveryRepositoryProvider).sendPresenceHeartbeat();
    } catch (error) {
      state = state.copyWith(viewState: _viewStateFor(error));
    }
  }

  void showPreviewState(DiscoveryViewState viewState) {
    state = state.copyWith(viewState: viewState);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
  }

  DiscoveryViewState _viewStateFor(Object error) {
    if (error is LocationAccessException ||
        error is AuthGatewayException &&
            [
              'location_services_disabled',
              'location_permission_required',
              'precise_location_required',
            ].contains(error.message)) {
      return DiscoveryViewState.locationDenied;
    }
    if (error is SocketException || error is HttpException) {
      return DiscoveryViewState.offline;
    }
    return DiscoveryViewState.error;
  }
}
