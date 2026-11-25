import 'dart:io';
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/intelligence/apple_composer.dart';
import '../../data/intelligence/android_composer.dart';
import '../../data/intelligence/cloud_composer.dart';
import '../../domain/repositories/composition_repository.dart';
import '../../domain/repositories/local_intelligence_repository.dart';
import '../../domain/use_cases/route_composition.dart';

part 'composition_providers.g.dart';

@Riverpod(keepAlive: true)
bool cloudConfigured(Ref ref) => CloudComposer.configured;

@Riverpod(keepAlive: true)
CompositionRepository cloudComposer(Ref ref) => CloudComposer();

@Riverpod(keepAlive: true)
LocalIntelligenceRepository localComposer(Ref ref) =>
    Platform.isAndroid ? AndroidComposer() : AppleComposer();

@Riverpod(keepAlive: true)
RouteComposition routeComposition(Ref ref) => RouteComposition(
  ref.watch(cloudComposerProvider),
  ref.watch(localComposerProvider),
);

/// A short connectivity probe precedes any cloud request. It sends no query.
@Riverpod(keepAlive: true)
Future<bool> Function() publicConnectivity(Ref ref) => () async {
  try {
    final socket = await Socket.connect(
      'rickandmortyapi.com',
      443,
      timeout: const Duration(seconds: 3),
    );
    socket.destroy();
    return true;
  } catch (_) {
    return false;
  }
};

/// Transport absence is definitive; transport presence does not prove internet.
@Riverpod(keepAlive: true)
Future<bool> Function() knownOffline(Ref ref) => () async {
  try {
    final transports = await Connectivity().checkConnectivity();
    return transports.isEmpty ||
        transports.every((t) => t == ConnectivityResult.none);
  } catch (_) {
    return false;
  }
};

enum ConnectivityState { offline, confirmed, unknown }

@riverpod
class PublicConnection extends _$PublicConnection {
  int _revision = 0;
  @override
  ConnectivityState build() {
    final subscription = Connectivity().onConnectivityChanged.listen(
      (_) => refresh(),
    );
    ref.onDispose(() {
      _revision++;
      subscription.cancel();
    });
    scheduleMicrotask(() {
      if (ref.mounted) refresh();
    });
    return ConnectivityState.unknown;
  }

  Future<void> refresh() async {
    if (!ref.mounted) return;
    final revision = ++_revision;
    state = ConnectivityState.unknown;
    final offline = await ref.read(knownOfflineProvider)();
    if (!ref.mounted || revision != _revision) return;
    if (offline) {
      state = ConnectivityState.offline;
      return;
    }
    final confirmed = await ref.read(publicConnectivityProvider)();
    if (!ref.mounted || revision != _revision) return;
    state = confirmed ? ConnectivityState.confirmed : ConnectivityState.unknown;
  }
}
