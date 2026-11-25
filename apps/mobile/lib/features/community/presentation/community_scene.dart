import 'dart:math' as math;

import 'package:bingo/core/design/companion_launch_ui.dart';
import 'package:bingo/core/role_avatar_assets.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/features/community/data/community_gateway.dart';
import 'package:bingo/features/community/presentation/community_widgets.dart';
import 'package:bingo/features/roles/presentation/home_editorial_art.dart';
import 'package:bingo/features/roles/presentation/home_postcard_background.dart';
import 'package:bingo/shared/widgets/avatar_frame.dart';
import 'package:flutter/material.dart';

class CommunityScene extends StatefulWidget {
  const CommunityScene(
      {required this.gateway,
      required this.items,
      required this.hotItems,
      required this.loading,
      required this.failed,
      required this.tab,
      required this.onTab,
      required this.onRefresh,
      required this.onPublish,
      required this.onDetail,
      required this.onInstall,
      required this.onFavorite,
      required this.onLike,
      required this.search,
      required this.onSearch,
      required this.installing,
      required this.onMore,
      required this.hasMore,
      this.onPartners,
      super.key});
  final CommunityGateway gateway;
  final List<CommunityShare> items, hotItems;
  final bool loading, failed, hasMore;
  final int tab;
  final ValueChanged<int> onTab;
  final Future<void> Function() onRefresh;
  final VoidCallback onPublish, onMore;
  final VoidCallback? onPartners;
  final ValueChanged<CommunityShare> onDetail, onInstall, onFavorite, onLike;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final Set<String> installing;
  @override
  State<CommunityScene> createState() => _CommunitySceneState();
}

class _CommunitySceneState extends State<CommunityScene> {
  int _category = 0;
  int _spotlightIndex = 0;
  final _spotlightController = PageController();
  static const _categories = ['推荐', '朋友', '学习', '生活'];

  @override
  void dispose() {
    _spotlightController.dispose();
    super.dispose();
  }

  void _scope(int tab) {
    setState(() {
      _category = 0;
      _spotlightIndex = 0;
    });
    widget.search.clear();
    widget.onTab(tab);
  }

  Future<void> _creator() async {
    final value = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        backgroundColor: HomePalette.recentSurface,
        builder: (sheet) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final entry in [
                (3, Icons.edit_note_rounded, '我的分享'),
                (2, Icons.favorite_border_rounded, '我的收藏'),
                (4, Icons.add_rounded, '分享搭子')
              ])
                ListTile(
                    leading: Icon(entry.$2, color: HomePalette.accent),
                    title: Text(entry.$3,
                        style: const TextStyle(
                            color: HomePalette.ink,
                            fontWeight: FontWeight.w600)),
                    onTap: () => Navigator.pop(sheet, entry.$1)),
            ])));
    if (!mounted || value == null) return;
    if (value == 4) {
      widget.onPublish();
    } else {
      _scope(value);
    }
  }

  List<CommunityShare> _spotlightShares() {
    if (widget.items.isEmpty) return const [];
    final withArt = widget.items
        .where((s) => s.hasAvatar || roleAvatarFiles.contains(s.avatarAsset))
        .toList();
    final source = withArt.isNotEmpty ? withArt : widget.items;
    return source.take(4).toList();
  }

  Widget _headerPill(
    String title,
    IconData icon,
    VoidCallback? onTap, {
    required bool narrow,
  }) =>
      Material(
        color: HomePalette.recentSurface,
        shape: const StadiumBorder(
          side: BorderSide(color: Color(0xFFE8DDD0)),
        ),
        elevation: 0,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 9 : 12,
              vertical: 7.5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: HomePalette.ink),
                SizedBox(width: narrow ? 4 : 5),
                Text(
                  title,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: narrow ? 12 : 12.5,
                    fontWeight: FontWeight.w600,
                    color: HomePalette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final personal = widget.tab == 2 || widget.tab == 3;
    final narrow = CompanionLaunch.narrow(context);
    final spotlight = (!personal && widget.search.text.trim().isEmpty)
        ? _spotlightShares()
        : const <CommunityShare>[];
    final safeSpotlightIdx =
        spotlight.isEmpty ? 0 : _spotlightIndex.clamp(0, spotlight.length - 1);

    return ColoredBox(
      color: HomePalette.canvas,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: HomePalette.accent,
          backgroundColor: HomePalette.recentSurface,
          onRefresh: widget.onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              // 1. Editorial Header Row: "搭子社区" + sparks on left; 创作者 / 好友 / + on right
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '搭子社区',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                height: 1.12,
                                color: HomePalette.ink,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Transform.translate(
                              offset: const Offset(0, -3),
                              child: const _HeaderSparkMarks(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: narrow ? 6 : 8),
                    Tooltip(
                      message: '我的社区',
                      child: _headerPill(
                        '创作者',
                        Icons.person_outline_rounded,
                        _creator,
                        narrow: narrow,
                      ),
                    ),
                    SizedBox(width: narrow ? 6 : 8),
                    _headerPill(
                      '好友',
                      Icons.people_outline_rounded,
                      widget.onPartners,
                      narrow: narrow,
                    ),
                    SizedBox(width: narrow ? 6 : 8),
                    Tooltip(
                      message: '分享搭子',
                      child: Material(
                        color: HomePalette.action,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.onPublish,
                          child: const SizedBox.square(
                            dimension: 36,
                            child: Icon(
                              Icons.add_rounded,
                              size: 21,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Warm Cream Pill Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A4B2E1E),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: widget.search,
                    onChanged: (value) {
                      setState(() => _category = 0);
                      widget.onSearch(value);
                    },
                    style: CompanionLaunch.text(14, color: HomePalette.ink),
                    decoration: InputDecoration(
                      hintText: '搜索搭子',
                      filled: true,
                      fillColor: HomePalette.recentSurface,
                      hintStyle:
                          CompanionLaunch.text(13.5, color: HomePalette.muted),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: HomePalette.muted,
                      ),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 42, minHeight: 40),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      isDense: true,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide:
                            const BorderSide(color: Color(0xFFEAE0D4)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                            color: HomePalette.accent, width: 1.3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Four Balanced Category Filter Pills
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (var i = 0; i < _categories.length; i++) ...[
                      if (i > 0) SizedBox(width: narrow ? 7 : 10),
                      Expanded(child: _categoryChip(i)),
                    ],
                  ],
                ),
              ),

              // 4. Featured Editorial Spotlight Cloud Card ("今日精选")
              if (spotlight.isNotEmpty) ...[
                const SizedBox(height: 12),
                _spotlightCarousel(spotlight, safeSpotlightIdx),
              ],

              // 5. Section Header: 全部搭子 + 最新 / 最热 (with terracotta active underline)
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, spotlight.isNotEmpty ? 16 : 20, 20, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 30),
                  child: Row(
                    children: [
                      if (personal) ...[
                        Expanded(
                          child: Text(
                            widget.tab == 2
                                ? '我的收藏'
                                : widget.tab == 3
                                    ? '我的分享'
                                    : '',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: HomePalette.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _scope(5),
                          style: TextButton.styleFrom(
                            foregroundColor: HomePalette.accent,
                            textStyle: const TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('返回广场'),
                        ),
                      ] else ...[
                        const Expanded(
                          child: Text(
                            '全部搭子',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: HomePalette.ink,
                            ),
                          ),
                        ),
                        _sortTab('最新', 0),
                        const SizedBox(width: 22),
                        _sortTab('最热', 5),
                      ],
                    ],
                  ),
                ),
              ),

              // 6. Refined Editorial Companion Feed
              if (widget.loading && widget.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: HomePalette.accent,
                      strokeWidth: 2.6,
                    ),
                  ),
                )
              else if (widget.failed && widget.items.isEmpty)
                CommunityEmpty(
                  title: '社区暂时没有连接上',
                  description: '稍后重试，或者下拉刷新。',
                  action: '重新加载',
                  onAction: widget.onRefresh,
                )
              else if (widget.items.isEmpty)
                CommunityEmpty(
                  title: personal ? '这里还没有搭子分享' : '还没有相关搭子分享',
                  description: widget.search.text.isEmpty
                      ? '分享你的搭子，也发现合拍的朋友。'
                      : '试试其他关键词。',
                  onAction: widget.tab == 2 ? null : widget.onPublish,
                )
              else ...[
                for (final share in widget.items) _post(share),
                if (widget.hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Center(
                      child: TextButton(
                        onPressed: widget.onMore,
                        style: TextButton.styleFrom(
                          foregroundColor: HomePalette.accent,
                        ),
                        child: const Text('加载更多'),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _spotlightCarousel(List<CommunityShare> shares, int activeIndex) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cardHeight = (206 + (textScale - 1).clamp(0.0, 0.8) * 52).toDouble();
    const popOut = 26.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: cardHeight,
        child: PageView.builder(
          controller: _spotlightController,
          clipBehavior: Clip.none,
          itemCount: shares.length,
          onPageChanged: (idx) => setState(() => _spotlightIndex = idx),
          itemBuilder: (context, index) => _spotlightCard(
            shares[index],
            index,
            shares.length,
            activeIndex,
            popOut,
          ),
        ),
      ),
    );
  }

  Widget _spotlightCard(
    CommunityShare share,
    int index,
    int total,
    int activeIndex,
    double popOut,
  ) {
    final (topColor, bottomColor, hillColor) = HomePalette.tintForIndex(index);
    final installed = share.installedRoleId != null;
    final busy = widget.installing.contains(share.id);
    final ctaLabel = busy
        ? '添加中'
        : installed
            ? '去聊聊'
            : '添加搭子';

    return LayoutBuilder(
      key: ValueKey('community-spotlight-${share.id}'),
      builder: (context, constraints) {
        final portraitWidth =
            (constraints.maxWidth * 0.50).clamp(132.0, 198.0);
        final textWidth = (constraints.maxWidth * 0.56).clamp(148.0, 212.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Warm organic cloud background matching Home Hero card
            Positioned(
              top: popOut,
              left: 0,
              right: 0,
              bottom: 0,
              child: GestureDetector(
                onTap: () => widget.onDetail(share),
                child: CustomPaint(
                  painter: HomePostcardBackground(
                    topColor: topColor,
                    bottomColor: bottomColor,
                    hillColor: hillColor,
                  ),
                ),
              ),
            ),

            // Right breaking-out portrait standee + warm coral sparks
            Positioned(
              top: 0,
              right: 2,
              bottom: 0,
              width: portraitWidth,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => widget.onDetail(share),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomRight,
                  children: [
                    Positioned(
                      right: 10,
                      top: math.max(2, popOut - 10),
                      child: const WarmSparksDecoration(),
                    ),
                    ClipPath(
                      clipper: const HeroPortraitBottomClipper(),
                      child: SizedBox(
                        width: portraitWidth,
                        height: constraints.maxHeight,
                        child: _spotlightPortrait(share),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Left editorial content: 今日精选 badge, title, intro, obsidian CTA & dots
            Positioned(
              top: popOut + 14,
              left: 18,
              bottom: 12,
              width: textWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: const ShapeDecoration(
                      color: HomePalette.accent,
                      shape: StadiumBorder(),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '今日精选',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    share.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      height: 1.15,
                      color: HomePalette.heroInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '“${share.introduction}”',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.38,
                      color: HomePalette.heroSubInk,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Flexible(
                        child: FilledButton(
                          onPressed: busy ? null : () => widget.onInstall(share),
                          style: FilledButton.styleFrom(
                            backgroundColor: HomePalette.action,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                HomePalette.action.withValues(alpha: 0.55),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 5,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  ctaLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (total > 1) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < total; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.only(right: 4),
                            width: i == activeIndex ? 14 : 5,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: i == activeIndex
                                  ? HomePalette.accent
                                  : HomePalette.accent.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _spotlightPortrait(CommunityShare share) {
    const allowed = roleAvatarFiles;
    final fallbackAsset = squareAvatarAsset(
      'assets/images/${allowed.contains(share.avatarAsset) ? share.avatarAsset : 'bingo_logo.png'}',
    );
    final fallback = Image.asset(
      fallbackAsset,
      fit: BoxFit.contain,
      alignment: Alignment.bottomRight,
    );
    if (!share.hasAvatar) return fallback;
    return Image.network(
      widget.gateway.communityAvatarUrl(share.id),
      fit: BoxFit.contain,
      alignment: Alignment.bottomRight,
      cacheWidth: 540,
      headers: {
        if (widget.gateway.communityAccessToken != null)
          'Authorization': 'Bearer ${widget.gateway.communityAccessToken}'
      },
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  Widget _sortTab(String label, int value) {
    final selected = widget.tab == value;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _scope(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: selected ? HomePalette.accent : HomePalette.muted,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 22 : 0,
              height: 2.5,
              decoration: BoxDecoration(
                color: HomePalette.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryChip(int index) {
    final selected = _category == index;
    return Material(
      color: selected ? HomePalette.accent : HomePalette.pillIdle,
      shape: const StadiumBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          setState(() => _category = index);
          widget.onSearch(
              index == 0 ? '' : const ['', '朋友', '学习', '生活'][index]);
        },
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Text(
            _categories[index],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              color: selected ? Colors.white : HomePalette.ink,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _post(CommunityShare share) {
    final tags = (share.shareTags.isNotEmpty ? share.shareTags : share.traits)
        .take(2)
        .toList();
    final installed = share.installedRoleId != null;
    final busy = widget.installing.contains(share.id);
    final likeTotal =
        share.likeCount > 0 ? share.likeCount : share.popularityScore;

    return Padding(
      key: ValueKey('community-share-${share.id}'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A4B2E1E),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: HomePalette.recentSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFECE2D6)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => widget.onDetail(share),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SharedCompanionAvatar(
                    share: share,
                    gateway: widget.gateway,
                    size: 80,
                    cornerRadius: 18,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    share.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                      color: HomePalette.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '@${share.authorName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: HomePalette.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: busy || installed
                                  ? null
                                  : () => widget.onInstall(share),
                              style: FilledButton.styleFrom(
                                backgroundColor: HomePalette.accent,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFFEFE6DC),
                                disabledForegroundColor: HomePalette.muted,
                                elevation: 0,
                                shape: const StadiumBorder(),
                                minimumSize: const Size(56, 29),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 4,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: Text(
                                busy
                                    ? '添加中'
                                    : installed
                                        ? '已添加'
                                        : '添加',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          share.introduction,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: Color(0xFF4B423B),
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: tags.isNotEmpty
                                  ? CommunityTags(tags)
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => widget.onLike(share),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      share.liked
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 15,
                                      color: share.liked
                                          ? HomePalette.accent
                                          : HomePalette.muted,
                                    ),
                                    if (likeTotal > 0) ...[
                                      const SizedBox(width: 3),
                                      Text(
                                        '$likeTotal',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: share.liked
                                              ? HomePalette.accent
                                              : HomePalette.muted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Playful 3-ray terracotta accent sparks next to the "搭子社区" header title.
class _HeaderSparkMarks extends StatelessWidget {
  const _HeaderSparkMarks();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 14,
      height: 14,
      child: CustomPaint(painter: _HeaderSparkPainter()),
    );
  }
}

class _HeaderSparkPainter extends CustomPainter {
  const _HeaderSparkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = HomePalette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(2, 6), const Offset(5, 1), p);
    canvas.drawLine(const Offset(5.5, 8.5), const Offset(12, 5.5), p);
    canvas.drawLine(const Offset(6.5, 12), const Offset(12.5, 12.2), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
