import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import 'my_class_card.dart';

/// One card; while `rpc_my_classes` lacks the level, price or host, they
/// come from the class's own detail, and the card shows what it has.
class MyClassTile extends ConsumerWidget {
  const MyClassTile({
    super.key,
    required this.row,
    required this.hosting,
    required this.hostName,
    required this.onTap,
    this.history = false,
  });

  final MyClassRow row;
  final bool hosting;
  final String? hostName;
  final VoidCallback onTap;

  /// See [MyClassCard.history].
  final bool history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var r = row;
    if (r.needsDetail) {
      final d = ref.watch(classDetailProvider(r.classId)).valueOrNull;
      if (d != null) r = r.withDetail(d);
    }
    return MyClassCard(
      row: r,
      hosting: hosting,
      hostName: hostName,
      history: history,
      onTap: onTap,
    );
  }
}
