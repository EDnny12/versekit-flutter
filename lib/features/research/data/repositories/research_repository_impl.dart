import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' as http;
import 'package:json_annotation/json_annotation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/intelligence_preferences.dart';
import '../../domain/repositories/intelligence_preferences_repository.dart';
import '../../domain/entities/research_models.dart';
import '../../domain/repositories/research_repository.dart';
import '../../domain/repositories/portrait_repository.dart';
import '../data_sources/research_data_sources.dart';
import '../dto/character_dto.dart';

class CatalogRepositoryImpl
    implements CatalogRepository, AbortableCatalogRepository {
  const CatalogRepositoryImpl(this.source);
  final CatalogDataSource source;
  Future<Either<Failure, T>> _map<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on CatalogUnavailableException {
      return const Left(Failure(FailureCode.unavailable));
    } on TimeoutException {
      return const Left(Failure(FailureCode.network));
    } on SocketException {
      return const Left(Failure(FailureCode.network));
    } on http.ClientException {
      return const Left(Failure(FailureCode.network));
    } on CheckedFromJsonException {
      return const Left(Failure(FailureCode.invalidData));
    } on FormatException {
      return const Left(Failure(FailureCode.invalidData));
    }
  }

  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) => searchAbortable(query, status, page, null);
  @override
  Future<Either<Failure, CatalogPage>> searchAbortable(
    String query,
    String status,
    int page,
    Future<void>? abort,
  ) => _map(() async {
    final result = await source.search(query, status, page, abort: abort);
    return CatalogPage(
      characters: result.characters.map((dto) => dto.toEntity()).toList(),
      hasNext: result.hasNext,
    );
  });
  @override
  Future<Either<Failure, Character>> get(int id) => getAbortable(id, null);
  @override
  Future<Either<Failure, Character>> getAbortable(
    int id,
    Future<void>? abort,
  ) => _map(() async => (await source.get(id, abort: abort)).toEntity());
}

class LocalRepositoryImpl
    implements
        LocalRepository,
        IntelligencePreferencesRepository,
        PortraitRepository {
  LocalRepositoryImpl(this.source, {http.Client Function()? portraitClient})
    : _portraitClient = portraitClient ?? http.Client.new;
  final http.Client Function() _portraitClient;
  final Map<String, Future<bool>> _portraitPending = {};
  final LocalDataSource source;
  @override
  Future<Uint8List?> portrait(
    int profile,
    int character,
    int generation,
  ) async {
    final row = await source.portrait(profile, character);
    return row?.generation == generation ? row?.bytes : null;
  }

  @override
  Future<bool> downloadPortrait(
    int profile,
    int character,
    int generation,
  ) async {
    final key = '$profile:$character:$generation';
    final existing = _portraitPending[key];
    if (existing != null) return existing;
    final future = _downloadPortrait(profile, character, generation);
    _portraitPending[key] = future;
    try {
      return await future;
    } finally {
      _portraitPending.remove(key);
    }
  }

  Future<bool> _downloadPortrait(
    int profile,
    int character,
    int generation,
  ) async {
    try {
      final current = await source.portrait(profile, character);
      if (character <= 0 ||
          current == null ||
          current.generation != generation) {
        return false;
      }
      if (current.bytes != null) return true;
      final client = _portraitClient();
      try {
        Future<Uint8List?> fetch() async {
          final request = http.Request(
            'GET',
            Uri.https(
              'rickandmortyapi.com',
              '/api/character/avatar/$character.jpeg',
            ),
          )..followRedirects = false;
          final response = await client.send(request);
          final type = response.headers['content-type']
              ?.split(';')
              .first
              .trim()
              .toLowerCase();
          if (response.statusCode != 200 ||
              (type != 'image/jpeg' && type != 'image/png') ||
              (response.contentLength ?? 0) > 256 * 1024) {
            return null;
          }
          final bytes = BytesBuilder(copy: false);
          await for (final chunk in response.stream) {
            if (bytes.length + chunk.length > 256 * 1024) return null;
            bytes.add(chunk);
          }
          final data = bytes.takeBytes();
          final jpeg =
              data.length >= 3 &&
              data[0] == 255 &&
              data[1] == 216 &&
              data[2] == 255;
          final png =
              data.length >= 8 &&
              const [
                137,
                80,
                78,
                71,
                13,
                10,
                26,
                10,
              ].asMap().entries.every((e) => data[e.key] == e.value);
          if (!(type == 'image/jpeg' && jpeg || type == 'image/png' && png)) {
            return null;
          }
          final buffer = await ui.ImmutableBuffer.fromUint8List(data);
          try {
            final descriptor = await ui.ImageDescriptor.encoded(buffer);
            try {
              if (descriptor.width <= 0 ||
                  descriptor.height <= 0 ||
                  descriptor.width > 1024 ||
                  descriptor.height > 1024) {
                return null;
              }
              final codec = await descriptor.instantiateCodec();
              try {
                final frame = await codec.getNextFrame();
                frame.image.dispose();
              } finally {
                codec.dispose();
              }
            } finally {
              descriptor.dispose();
            }
          } finally {
            buffer.dispose();
          }
          return data;
        }

        final bytes = await fetch().timeout(const Duration(seconds: 10));
        return bytes != null &&
            await source.attachPortrait(profile, character, generation, bytes);
      } finally {
        client.close();
      }
    } catch (_) {
      return false;
    }
  }

  Future<Either<Failure, T>> _map<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on DatabaseException {
      return const Left(Failure(FailureCode.storage));
    } on CheckedFromJsonException {
      return const Left(Failure(FailureCode.invalidData));
    } on FormatException {
      return const Left(Failure(FailureCode.invalidData));
    }
  }

  @override
  Future<Either<Failure, IntelligencePreferences>> preferences(int profileId) =>
      _map(() async {
        final row = await source.intelligencePreferences(profileId);
        if (row == null) return const IntelligencePreferences();
        final mode = IntelligenceMode.values
            .where((v) => v.name == row['mode'])
            .firstOrNull;
        if (mode == null ||
            (row['cloud_consent'] != 0 && row['cloud_consent'] != 1)) {
          throw const FormatException('Invalid intelligence preferences');
        }
        return IntelligencePreferences(
          mode: mode,
          cloudConsent: row['cloud_consent'] == 1,
        );
      });

  @override
  Future<Either<Failure, void>> setPreferences(
    int profileId,
    IntelligencePreferences preferences,
  ) => _map(
    () => source.setIntelligencePreferences(
      profileId,
      preferences.mode.name,
      preferences.cloudConsent,
    ),
  );

  Profile _profile(Map<String, Object?> row) => Profile(
    id: row['id'] as int,
    phone: row['phone'] as String,
    query: row['query'] as String,
    status: row['status'] as String,
    lastId: row['last_id'] as int?,
    lastName: row['last_name'] as String?,
  );
  @override
  Future<Either<Failure, Profile?>> activeProfile() => _map(() async {
    final row = await source.activeProfile();
    return row == null ? null : _profile(row);
  });
  @override
  Future<Either<Failure, Profile>> signIn(String phone) =>
      _map(() async => _profile(await source.signIn(phone)));
  @override
  Future<Either<Failure, void>> signOut() => _map(source.signOut);
  @override
  Future<Either<Failure, void>> context(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  }) => _map(
    () => source.context(
      profile,
      query: query,
      status: status,
      lastId: lastId,
      lastName: lastName,
    ),
  );
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) => _map(
    () async => (await source.dossiers(profile))
        .map(
          (d) => Dossier(
            character: d.character.toEntity(),
            savedAt: d.savedAt,
            generation: d.generation,
            hasPortrait: d.hasPortrait,
            atlasSlot: d.atlasSlot,
          ),
        )
        .toList(),
  );
  @override
  Future<Either<Failure, Dossier>> save(int profile, Character character) =>
      _map(() async {
        final result = await source.saveWithGeneration(
          profile,
          CharacterDto.fromEntity(character),
        );
        return Dossier(
          character: character,
          savedAt: result.savedAt,
          generation: result.generation,
          atlasSlot: result.atlasSlot,
        );
      });
  @override
  Future<Either<Failure, AtlasPromotion?>> remove(int profile, int character) =>
      _map(() => source.remove(profile, character));
}
