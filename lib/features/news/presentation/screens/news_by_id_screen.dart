import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/news/presentation/screens/news_detail_screen.dart';
import 'package:dabbler/features/news/providers/news_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A news story opened by its address or reloaded (KAN-1137): the story isn't
/// handed over by the page before, so it is read by its id.
class NewsByIdScreen extends ConsumerWidget {
  const NewsByIdScreen({super.key, required this.newsId});

  final String newsId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final story = ref.watch(newsItemProvider(newsId));
    final item = story.valueOrNull;
    if (item != null) return NewsDetailScreen(item: item);
    return DabblerPageLayout(
      type: DabblerPageType.reading,
      topBar: DabblerNavigationTopBar.titled(
        title: l.news_page_title,
        backLabel: l.auth_back,
        onBack: () => backOrTab(context),
      ),
      child: story.when(
        skipLoadingOnRefresh: false,
        loading: () => const Center(child: DabblerSpinner()),
        error: (e, _) => LoadError(
          error: e,
          title: l.news_load_failed,
          onRetry: () => ref.invalidate(newsItemProvider(newsId)),
        ),
        data: (_) => DabblerEmptyState(
          key: const ValueKey<String>('news-not-found'),
          icon: 'document-text',
          title: l.news_not_found,
          size: DabblerEmptyStateSize.page,
        ),
      ),
    );
  }
}
