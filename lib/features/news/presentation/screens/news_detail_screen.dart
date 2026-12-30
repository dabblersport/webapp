import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/features/home/presentation/widgets/home_news_rows.dart'
    show
        homeNewsReactionCountsProvider,
        showHomeNewsReactionPicker,
        toggleHomeNewsReaction;
import 'package:dabbler/features/news/presentation/widgets/news_comments_sheet.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show myReactionsProvider;

/// The user-agent / accept headers the news CDN requires for cover images —
/// the map the pre-migration cover `CachedNetworkImage` sent. Flutter web
/// ignores request headers on image loads.
const Map<String, String> _coverHeaders = <String, String>{
  'User-Agent':
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36',
  'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
};

/// One news story (`Article.dc.html`, frame Article).
class NewsDetailScreen extends ConsumerStatefulWidget {
  const NewsDetailScreen({super.key, required this.item});

  final FeedNewsItem item;

  @override
  ConsumerState<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends ConsumerState<NewsDetailScreen> {
  final _scrollController = ScrollController();
  late int _localCommentCount;

  @override
  void initState() {
    super.initState();
    _localCommentCount = widget.item.commentCount;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openComments(String lang) => showNewsCommentsSheet(
    context,
    item: widget.item,
    lang: lang,
    count: _localCommentCount,
    onPosted: () => setState(() => _localCommentCount++),
  );

  void _openShare(String title) {
    final l10n = AppLocalizations.of(context);
    final url = widget.item.sourceUrl;
    showAppSheet<void>(
      context: context,
      wide: DabblerSheetWide.menu,
      title: l10n.sfx_share_article,
      detent: DabblerSheetDetent.content,
      builder: (sheetContext) => Column(
        spacing: DabblerSpacing.space2,
        children: [
          if (url != null && url.isNotEmpty)
            DabblerActionRow(
              icon: 'link',
              label: l10n.sfx_copy_link,
              onTap: () {
                Navigator.of(sheetContext).pop();
                Clipboard.setData(ClipboardData(text: url));
                DabblerToastProvider.of(
                  context,
                ).show(DabblerToastSpec(message: l10n.sfx_link_copied));
              },
            ),
          DabblerActionRow(
            icon: 'share',
            label: l10n.sfx_share_to,
            onTap: () {
              Navigator.of(sheetContext).pop();
              SharePlus.instance.share(
                ShareParams(
                  text: url == null || url.isEmpty ? title : '$title\n$url',
                  subject: title,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider).languageCode;
    final item = widget.item;
    final title = item.localizedTitle(lang);
    final body = item.localizedBody(lang);
    final when = timeago.format(item.createdAt.toLocal(), locale: lang);
    final mine =
        ref.watch(myReactionsProvider(item.newsId)).valueOrNull ??
        const <String>{};
    final counts =
        ref.watch(homeNewsReactionCountsProvider(item.newsId)).valueOrNull ??
        const <String, int>{};
    final likes = counts.values.fold<int>(0, (a, b) => a + b);

    return DabblerPageLayout(
      type: DabblerPageType.reading,
      topBar: DabblerNavigationTopBar.titled(
        title: title,
        scrollController: _scrollController,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
        actions: [
          DabblerNavigationAction(
            icon: 'share',
            label: AppLocalizations.of(context).sfx_share,
            onPressed: () => _openShare(title),
          ),
        ],
      ),
      bottomBar: Row(
        spacing: DabblerSpacing.space3,
        children: [
          DabblerButton(
            label: '$likes',
            icon: 'heart',
            tone: mine.isNotEmpty
                ? DabblerButtonTone.primary
                : DabblerButtonTone.outlined,
            semanticLabel: AppLocalizations.of(context).sfx_like,
            onPressed: () => toggleHomeNewsReaction(ref, item.newsId, mine),
            // Long-press opens the reaction picker, as the original like bar
            // did.
            onLongPress: () =>
                showHomeNewsReactionPicker(context, ref, item.newsId, mine),
          ),
          DabblerButton(
            label: '$_localCommentCount',
            icon: 'message-text',
            tone: DabblerButtonTone.outlined,
            semanticLabel: AppLocalizations.of(context).sfx_comments,
            onPressed: () => _openComments(lang),
          ),
          Row(
            spacing: DabblerSpacing.space2,
            children: [
              const DabblerIcon('eye', size: DabblerSizing.iconSm),
              DabblerText(
                '${item.viewCount}',
                style: DabblerType.footnote,
                tone: DabblerTextTone.secondary,
              ),
            ],
          ),
          const Spacer(),
          DabblerButton(
            label: AppLocalizations.of(context).sfx_discuss,
            onPressed: () => _openComments(lang),
          ),
        ],
      ),
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: DabblerSpacing.space6,
          vertical: DabblerSpacing.space4,
        ),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space5,
            children: [
              Row(
                spacing: DabblerSpacing.space3,
                children: [
                  if (item.feedLabel != null)
                    DabblerBadge(label: item.feedLabel!),
                  DabblerText(
                    when,
                    style: DabblerType.footnote,
                    tone: DabblerTextTone.secondary,
                  ),
                ],
              ),
              DabblerText(title, style: DabblerType.title1),
              if (item.sourceLabel != null)
                Row(
                  spacing: DabblerSpacing.space3,
                  children: [
                    DabblerAvatar(
                      seed: item.sourceLabel!,
                      size: DabblerAvatarSize.sm,
                    ),
                    Expanded(
                      child: DabblerText(
                        item.sourceLabel!,
                        style: DabblerType.subheadline,
                        weight: DabblerTextWeight.semibold,
                      ),
                    ),
                  ],
                ),
              if (item.coverImageUrl != null)
                DabblerImage(
                  url: item.coverImageUrl,
                  height: DabblerSizing.articleHeroHeight,
                  semanticLabel: title,
                  headers: _coverHeaders,
                ),
              if (body.isNotEmpty) DabblerText(body, style: DabblerType.body),
              if (item.tags.isNotEmpty)
                Wrap(
                  spacing: DabblerSpacing.space2,
                  runSpacing: DabblerSpacing.space2,
                  children: [
                    for (final t in item.tags) DabblerChip(label: t, tag: true),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
