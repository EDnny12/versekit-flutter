import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/intelligence/apple_composer.dart';
import '../../data/intelligence/android_composer.dart';
import '../../data/intelligence/cloud_composer.dart';
import '../../domain/repositories/composition_repository.dart';
import '../../domain/repositories/local_intelligence_repository.dart';
import '../../domain/use_cases/route_composition.dart';

part 'composition_providers.g.dart';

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
final publicConnectivityProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    try {
      final socket = await Socket.connect(
        'rickandmortyapi.com',
        443,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      return true;
    } on SocketException {
      return false;
    }
  },
);

/// Transport absence is definitive; transport presence does not prove internet.
final knownOfflineProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    try {
      final transports = await Connectivity().checkConnectivity();
      return transports.isEmpty ||
          transports.every((t) => t == ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  },
);
