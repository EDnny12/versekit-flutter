import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/catalog_resource.dart';
import '../../domain/repositories/resources_repository.dart';

class ResourcesDataSource implements ResourcesRepository {
  ResourcesDataSource(
    this.client, {
    this.timeout = const Duration(seconds: 15),
  });
  final http.Client client;
  final Duration timeout;
  @override
  Future<ResourcePage> load(
    String kind,
    int page, {
    Future<void>? abort,
  }) async {
    if (!['episode', 'location'].contains(kind) || page < 1) {
      throw const FormatException('Invalid resource');
    }
    final cancellation = Completer<void>();
    void cancel() {
      if (!cancellation.isCompleted) cancellation.complete();
    }

    abort?.then((_) => cancel());
    final request = http.AbortableRequest(
      'GET',
      Uri.https('rickandmortyapi.com', '/api/$kind/', {'page': '$page'}),
      abortTrigger: cancellation.future,
    );
    final response =
        await (() async {
          final streamed = await client.send(request);
          return http.Response.fromStream(streamed);
        })().timeout(
          timeout,
          onTimeout: () async {
            cancel();
            // Let the client's abort listener run before exposing the retry state.
            await Future<void>.delayed(Duration.zero);
            throw TimeoutException('Catalog request timed out', timeout);
          },
        );
    if (response.statusCode == 404) return const ResourcePage([], false);
    if (response.statusCode != 200) throw StateError('Catalog unavailable');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final info = body['info'] as Map<String, dynamic>;
    if (!info.containsKey('next')) {
      throw const FormatException('Missing next page');
    }
    final next = info['next'];
    if (next != null) {
      final uri = Uri.parse(next as String);
      if (uri.scheme != 'https' ||
          uri.host != 'rickandmortyapi.com' ||
          uri.hasPort ||
          uri.userInfo.isNotEmpty ||
          uri.fragment.isNotEmpty ||
          uri.path != '/api/$kind/' ||
          int.tryParse(uri.queryParameters['page'] ?? '') != page + 1) {
        throw const FormatException('Invalid next page');
      }
    }
    final items = (body['results'] as List).map((value) {
      final row = value as Map<String, dynamic>;
      if (kind == 'episode') {
        return EpisodeResource(
          row['id'] as int,
          row['name'] as String,
          row['episode'] as String,
          row['air_date'] as String,
        );
      }
      return LocationResource(
        row['id'] as int,
        row['name'] as String,
        row['type'] as String,
        row['dimension'] as String,
      );
    }).toList();
    return ResourcePage(items, next != null);
  }
}
