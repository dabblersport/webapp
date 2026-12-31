import 'package:dabbler/core/data/supabase_error_mapper.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/core/utils/search_query_parser.dart';
import 'package:dabbler/data/models/search/search_result_bundle.dart';
import 'package:dabbler/data/repositories/search_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/supabase_test_client.dart';

// The search RPC names a game by id and title only; its date, sport, place and
// player count come from one `v_game_card` read. A game with no row there is
// dropped; when the read fails they are unknown, never invented.

Map<String, dynamic> _hit(String id, String title) => {
  'entity_type': 'game',
  'entity_id': id,
  'title': title,
  'subtitle': null,
  'image_url': null,
  'route': '/game/$id',
  'score': 0.3,
};

final _sections = <String, dynamic>{
  'games': [_hit('g1', 'First'), _hit('g2', 'Second'), _hit('g3', 'Hidden')],
  'venues': [
    {'entity_id': 'v1', 'title': '321 Sports', 'subtitle': 'Al Quoz'},
    {
      'entity_id': 'v2',
      'title': 'Club',
      'title_ar': 'نادي',
      'subtitle': 'Al Quoz',
      'subtitle_ar': 'القوز',
    },
  ],
};

Future<(SearchResultBundle, List<Uri>)> _search(
  http.Response Function(http.Request) cards, {
  SearchMode mode = SearchMode.all,
}) async {
  final reads = <Uri>[];
  final client = buildTestSupabaseClient((r) async {
    if (r.url.path.endsWith('/rpc/rpc_unified_search_sectioned')) {
      return jsonObjectResponse(_sections, request: r);
    }
    reads.add(r.url);
    return cards(r);
  });
  final repo = SearchRepositoryImpl(
    SupabaseService(client, SupabaseErrorMapper()),
  );
  final result = await repo.unifiedSearch(query: 'word', mode: mode);
  return (result.fold((f) => throw StateError('$f'), (b) => b), reads);
}

void main() {
  http.Response cards(http.Request r) => jsonListResponse([
    // Not the search's order.
    {
      'id': 'g2',
      'start_at': '2027-01-05T14:00:00+00:00',
      'sport_key': 'padel',
      'sport_name_en': 'Padel',
      'sport_name_ar': 'بادل',
      'venue_name': null,
      'area_name': 'Al Quoz',
      'capacity': 4,
      'roster_count': 1,
    },
    {
      'id': 'g1',
      'start_at': '2027-01-03T15:30:00+00:00',
      'sport_key': 'football',
      'sport_name_en': 'Football',
      'sport_name_ar': 'كورة',
      'venue_name': '321 Sports',
      'area_name': 'Al Quoz',
      'capacity': 14,
      'roster_count': 9,
    },
  ], request: r);

  test('one read fills every game, in the search order', () async {
    final (bundle, reads) = await _search(cards);
    expect(reads, hasLength(1));
    expect(reads.single.path, endsWith('/v_game_card'));
    expect(reads.single.queryParameters['id'], contains('g1'));

    expect([for (final g in bundle.games) g.id], ['g1', 'g2']);
    final [g1, g2] = bundle.games;
    expect(g1.startAt, DateTime.utc(2027, 1, 3, 15, 30).toLocal());
    expect(g1.sportKey, 'football');
    expect((g1.playersIn, g1.capacity), (9, 14));
    expect(g1.place, '321 Sports');
    expect(g2.place, 'Al Quoz');
    // KAN-1143: g3 has no row the viewer may read, so it is not a result.
    expect(bundle.totalCount, 4);
  });

  test('only hidden games found is an empty result', () async {
    final (bundle, _) = await _search(
      (r) => jsonListResponse([], request: r),
      mode: SearchMode.games,
    );
    expect(bundle.games, isEmpty);
    expect(bundle.hasResults, isFalse);
  });

  test('a venue carries its Arabic names when the server sends them', () async {
    final (bundle, _) = await _search(cards);
    final [old, named] = bundle.venues;
    expect((old.nameAr, old.area, old.areaAr), (null, 'Al Quoz', null));
    expect((named.nameAr, named.areaAr), ('نادي', 'القوز'));
  });

  test('a failed details read does not fail the search', () async {
    final (bundle, _) = await _search(
      (r) => postgrestErrorResponse(message: 'no', status: 403, request: r),
    );
    expect(
      [for (final g in bundle.games) g.title],
      ['First', 'Second', 'Hidden'],
    );
    expect(bundle.games.map((g) => g.startAt), everyElement(isNull));
    expect(bundle.venues.first.name, '321 Sports');
  });

  test('a search showing no games reads no details', () async {
    final (_, reads) = await _search(cards, mode: SearchMode.venues);
    expect(reads, isEmpty);
  });
}
