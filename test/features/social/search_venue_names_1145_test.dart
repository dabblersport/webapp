// KAN-1145: a venue result reads as the Venues list writes it: the Arabic
// name and area in Arabic, English when there is none.
import 'package:dabbler/core/utils/search_query_parser.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/search/search_result_bundle.dart';
import 'package:dabbler/data/models/search/venue_search_result.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/features/social/presentation/providers/search_providers.dart';
import 'package:dabbler/features/social/presentation/widgets/search_results_view.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

const _named = VenueSearchResult(
  id: 'v1',
  name: 'Padel Club',
  nameAr: 'نادي البادل',
  area: 'Marina',
  areaAr: 'المارينا',
);

// What a server without the Arabic columns sends.
const _old = VenueSearchResult(id: 'v2', name: 'Sky Courts', area: 'Al Quoz');

final _areas = AreaNames([
  Area.fromJson(const {
    'id': 'q',
    'name': 'Al Quoz',
    'district': 'Dubai',
    'city': 'Dubai',
    'country': 'UAE',
    'center_lat': 25.0,
    'center_lng': 55.0,
    'name_ar': 'القوز',
  }),
]);

Future<void> _pump(
  WidgetTester t,
  String lang,
  SearchMode mode,
  SearchResultBundle bundle,
) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [areaNamesProvider.overrideWith((ref) async => _areas)],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: Scaffold(
          body: SearchResultsView(
            state: SearchState(query: 'word', mode: mode, bundle: bundle),
            mode: mode,
            onViewAll: (_) {},
            onProfileTap: (_) {},
            onRetry: () {},
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

String _texts(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .map((r) => r.text.toPlainText())
    .join('\n');

void main() {
  const bundle = SearchResultBundle(venues: [_named, _old]);

  for (final mode in [SearchMode.all, SearchMode.venues]) {
    testWidgets('${mode.name}: Arabic names in Arabic', (t) async {
      await _pump(t, 'ar', mode, bundle);
      final shown = _texts(t);
      expect(shown, contains('نادي البادل'));
      expect(shown, contains('المارينا'));
      expect(shown, isNot(contains('Padel Club')));
      // No Arabic name: English, with the area the app itself knows.
      expect(shown, contains('Sky Courts'));
      expect(shown, contains('القوز'));
    });

    testWidgets('${mode.name}: English names in English', (t) async {
      await _pump(t, 'en', mode, bundle);
      final shown = _texts(t);
      expect(shown, contains('Padel Club'));
      expect(shown, contains('Marina'));
      expect(shown, contains('Al Quoz'));
      expect(shown, isNot(contains('نادي البادل')));
    });
  }

  testWidgets('no result left shows the normal empty state', (t) async {
    await _pump(t, 'en', SearchMode.games, SearchResultBundle.empty);
    expect(find.byType(DabblerEmptyState), findsOneWidget);
  });
}
