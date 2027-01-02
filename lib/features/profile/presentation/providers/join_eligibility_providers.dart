// KAN-1120: who is offered Join, Book or RSVP. One rule for classes,
// courses, games and meetups: a Partner cannot join them, so a Partner who is
// neither the organiser nor already in one sees no action at all. Its page
// says why instead (KAN-1154).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';

/// True when the active persona is Partner: Create class is offered.
final isPartnerProvider = Provider<bool>(
  (ref) => isPartnerPersona(ref.watch(activePersonaProvider)?.name),
);

/// True while the persona is still unknown because the profile has not
/// loaded yet: a cold load of a deep link opens before anything else has
/// loaded it. Watching starts that load. It ends for a signed-out viewer and
/// after a failed load. Tests override it.
final classesPersonaPendingProvider = Provider<bool>((ref) {
  if (ref.watch(activePersonaProvider) != null) return false;
  return ref.watch(initializeProfileDataProvider).isLoading;
});

/// Whether the viewer is offered to join something they have no part in:
/// false for a Partner, and while the persona is not known yet, so no button
/// shows and then goes. Anyone else (signed out included) is offered it.
final canOfferJoinProvider = Provider<bool>(
  (ref) =>
      !ref.watch(isPartnerProvider) &&
      !ref.watch(classesPersonaPendingProvider),
);

/// Whether an item's actions show for this viewer: always for its organiser
/// and for someone who already has a place in it (booked, waitlisted, on the
/// roster, requested), otherwise by [canOfferJoinProvider].
bool showsItemActions(
  WidgetRef ref, {
  required bool isOrganiser,
  required bool hasPlace,
}) => ref.watch(canOfferJoinProvider) || isOrganiser || hasPlace;

/// KAN-1154: whether a page tells this viewer that a Partner cannot book or
/// join yet, in place of the action [showsItemActions] hides. [canJoin] is
/// whether anyone else would be offered Book, Join or RSVP there now.
bool showsPartnerCantJoin(
  WidgetRef ref, {
  required bool isOrganiser,
  required bool hasPlace,
  required bool canJoin,
}) =>
    canJoin &&
    !isOrganiser &&
    !hasPlace &&
    ref.watch(isPartnerProvider) &&
    !ref.watch(classesPersonaPendingProvider);
