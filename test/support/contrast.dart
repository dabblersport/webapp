import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The WCAG 2 contrast ratio of two opaque colours.
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// The colour each non-empty run of [span] is painted in.
List<Color?> textInks(InlineSpan span, [Color? inherited]) {
  if (span is! TextSpan) return const <Color?>[];
  final Color? ink = span.style?.color ?? inherited;
  return <Color?>[
    if ((span.text ?? '').trim().isNotEmpty) ink,
    for (final InlineSpan child in span.children ?? const <InlineSpan>[])
      ...textInks(child, ink),
  ];
}
