/// KAN-1067: which rating a venue shows.
///
/// Dabbler's own aggregate wins whenever it has at least one rating (the
/// server publishes it only past the KAN-997b rater floor); otherwise the
/// venue's Google rating, labelled "Google"; otherwise nothing.
sealed class VenueRatingDisplay {
  const VenueRatingDisplay();

  factory VenueRatingDisplay.resolve({
    double? dabblerAverage,
    int dabblerCount = 0,
    double? googleRating,
  }) {
    if (dabblerAverage != null && dabblerCount > 0) {
      return VenueRatingDabbler(dabblerAverage, dabblerCount);
    }
    if (googleRating != null && googleRating > 0) {
      return VenueRatingGoogle(googleRating);
    }
    return const VenueRatingNone();
  }

  /// One decimal, e.g. "4.3"; null when there is nothing to show.
  String? get starsLabel => switch (this) {
    VenueRatingDabbler(:final average) => average.toStringAsFixed(1),
    VenueRatingGoogle(:final rating) => rating.toStringAsFixed(1),
    VenueRatingNone() => null,
  };
}

final class VenueRatingDabbler extends VenueRatingDisplay {
  const VenueRatingDabbler(this.average, this.count);
  final double average;
  final int count;
}

final class VenueRatingGoogle extends VenueRatingDisplay {
  const VenueRatingGoogle(this.rating);
  final double rating;
}

final class VenueRatingNone extends VenueRatingDisplay {
  const VenueRatingNone();
}
