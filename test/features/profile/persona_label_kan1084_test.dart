import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1084: the user only ever sees Contributor or Partner. Legacy values
/// from old rows read as Contributor, and the legacy host reads as Partner.
void main() {
  Future<Map<String?, String>> labels(
    WidgetTester tester,
    Locale locale,
  ) async {
    final out = <String?, String>{};
    await tester.pumpWidget(
      Localizations(
        locale: locale,
        delegates: AppLocalizations.localizationsDelegates,
        child: Builder(
          builder: (context) {
            for (final t in const [
              'contributor',
              'partner',
              'player',
              'organiser',
              'socialiser',
              'host',
              'PLAYER',
              '',
              null,
            ]) {
              out[t] = personaLabel(context, t);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return out;
  }

  for (final (locale, contributor, partner) in const [
    (Locale('en'), 'Contributor', 'Partner'),
    (Locale('ar'), 'مساهم', 'شريك'),
  ]) {
    testWidgets('labels in ${locale.languageCode}', (tester) async {
      final l = await labels(tester, locale);
      expect(l['contributor'], contributor);
      expect(l['partner'], partner);
      for (final legacy in ['player', 'organiser', 'socialiser', 'PLAYER']) {
        expect(l[legacy], contributor, reason: legacy);
      }
      expect(l['host'], partner);
      expect(l[''], '');
      expect(l[null], '');
    });
  }

  test('isPartnerPersona', () {
    expect(isPartnerPersona('partner'), isTrue);
    expect(isPartnerPersona('host'), isTrue);
    expect(isPartnerPersona('contributor'), isFalse);
    expect(isPartnerPersona(null), isFalse);
  });
}
