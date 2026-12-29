import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_intention.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The persona-specific words of the welcome frame.
class WelcomePersonaWords {
  const WelcomePersonaWords({
    required this.icon,
    required this.name,
    required this.headline,
    required this.principle,
    required this.listTitle,
    required this.items,
    required this.cta,
  });

  final String icon;
  final String name;
  final String headline;
  final String principle;
  final String listTitle;
  final List<String> items;
  final String cta;
}

/// The words for [persona]; [intention] picks the Contributor variant.
WelcomePersonaWords welcomePersonaWords(
  AppLocalizations l,
  String persona,
  OnboardingIntention? intention,
) {
  switch (persona) {
    case 'host':
    case 'partner':
      return WelcomePersonaWords(
        icon: 'location',
        name: l.persona_label_partner,
        headline: l.persona_host_headline,
        principle: l.persona_host_principle,
        listTitle: l.persona_host_list_title,
        items: [
          l.persona_host_item1,
          l.persona_host_item2,
          l.persona_host_item3,
        ],
        cta: l.persona_host_cta,
      );
    // KAN-681: the design's Contributor. The first three intentions all
    // store the existing 'player' value, so the welcome variant is chosen
    // from the intention the onboarding already holds (read only).
    default:
      return switch (intention) {
        OnboardingIntention.connectPlay => WelcomePersonaWords(
          icon: 'people',
          name: l.persona_contributor_name,
          headline: l.persona_contributor_connect_headline,
          principle: l.persona_contributor_connect_principle,
          listTitle: l.persona_contributor_connect_list_title,
          items: [
            l.persona_contributor_connect_item1,
            l.persona_contributor_connect_item2,
            l.persona_contributor_connect_item3,
          ],
          cta: l.persona_contributor_connect_cta,
        ),
        OnboardingIntention.organise => WelcomePersonaWords(
          icon: 'people',
          name: l.persona_contributor_name,
          headline: l.persona_contributor_organise_headline,
          principle: l.persona_contributor_organise_principle,
          listTitle: l.persona_contributor_organise_list_title,
          items: [
            l.persona_contributor_organise_item1,
            l.persona_contributor_organise_item2,
            l.persona_contributor_organise_item3,
          ],
          cta: l.persona_contributor_organise_cta,
        ),
        _ => WelcomePersonaWords(
          icon: 'people',
          name: l.persona_contributor_name,
          headline: l.persona_contributor_headline,
          principle: l.persona_contributor_principle,
          listTitle: l.persona_contributor_list_title,
          items: [
            l.persona_contributor_item1,
            l.persona_contributor_item2,
            l.persona_contributor_item3,
          ],
          cta: l.persona_contributor_cta,
        ),
      };
  }
}
