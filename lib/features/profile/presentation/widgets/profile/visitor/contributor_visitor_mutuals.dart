import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Followed by Aisha, Rami and 4 others you know" under a visitor's action
/// row (`Profiles.dc.html` `contributorVisitor`, KAN-1113): the profile's
/// followers the viewer follows too, from the two lists the Followers and
/// Following screens already read. Draws nothing without any, while loading
/// or when a read fails.
class ContributorVisitorMutuals extends ConsumerWidget {
  const ContributorVisitorMutuals({
    super.key,
    required this.profileId,
    required this.myProfileId,
    this.partner = false,
  });

  /// The viewed `profiles.id`.
  final String profileId;

  /// The viewer's `profiles.id`.
  final String myProfileId;

  /// The Partner frames' wording (KAN-1115).
  final bool partner;

  /// The avatars the frame draws.
  static const int _faces = 3;

  /// Each person once, by account: one user can follow from two personas.
  static List<Map<String, dynamic>> mutualsOf(
    List<Map<String, dynamic>> followers,
    List<Map<String, dynamic>> following,
  ) {
    String? who(Map<String, dynamic> p) => (p['user_id'] ?? p['id']) as String?;
    final Set<String?> known = following.map(who).toSet();
    final Set<String?> seen = <String?>{};
    return <Map<String, dynamic>>[
      for (final Map<String, dynamic> p in followers)
        if (who(p) != null &&
            _nameOf(p).isNotEmpty &&
            known.contains(who(p)) &&
            seen.add(who(p)))
          p,
    ];
  }

  static String _nameOf(Map<String, dynamic> p) {
    final String name = (p['display_name'] as String? ?? '').trim();
    return name.isNotEmpty ? name : (p['username'] as String? ?? '').trim();
  }

  static String _firstName(Map<String, dynamic> p) =>
      _nameOf(p).split(RegExp(r'\s+')).first;

  /// Keeps a Latin name in its own order inside the Arabic line.
  static String _iso(BuildContext context, String s) =>
      Directionality.of(context) == TextDirection.rtl ? '\u2068$s\u2069' : s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Map<String, dynamic>>? followers = ref
        .watch(followersListProvider(profileId))
        .valueOrNull;
    final List<Map<String, dynamic>>? following = ref
        .watch(followingListProvider(myProfileId))
        .valueOrNull;
    if (followers == null || following == null) return const SizedBox.shrink();
    final List<Map<String, dynamic>> people = mutualsOf(followers, following);
    if (people.isEmpty) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String a = _firstName(people.first);
    return Padding(
      padding: const EdgeInsets.only(top: DabblerSpacing.space4),
      child: Row(
        children: <Widget>[
          // The frame's avatar row carries a line's descent below it.
          Padding(
            padding: const EdgeInsets.only(
              bottom: DabblerSpacing.space1 + DabblerSizing.borderDefault,
            ),
            child: DabblerAvatarGroup(
              people: <String>[for (final p in people.take(_faces)) _nameOf(p)],
              imageUrls: <String?>[
                for (final p in people.take(_faces))
                  avatarImageUrl(p['avatar_url'] as String?),
              ],
            ),
          ),
          const DabblerGap.h(DabblerSpacing.space4),
          Expanded(
            child: DabblerText(
              switch (people.length) {
                1 => l10n.profile_mutual_one(a),
                2 when partner => l10n.profile_mutual_two(
                  _iso(context, a),
                  _iso(context, _firstName(people[1])),
                ),
                2 => l10n.profile_mutual_two(a, _firstName(people[1])),
                final int n when partner => l10n.profile_partner_mutual_many(
                  _iso(context, a),
                  _iso(context, _firstName(people[1])),
                  n - 2,
                ),
                final int n => l10n.profile_mutual_many(
                  a,
                  _firstName(people[1]),
                  n - 2,
                ),
              },
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
