import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bingo/core/role_avatar_store.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/roles/presentation/home_editorial_art.dart';
import 'package:bingo/features/roles/presentation/home_postcard_background.dart';
import 'package:bingo/shared/widgets/assistant_avatar.dart';
import 'package:bingo/shared/widgets/avatar_frame.dart';
import 'package:flutter/material.dart';

class HomeCompanionCarousel extends StatefulWidget {
  const HomeCompanionCarousel({
    required this.roles,
    required this.active,
    required this.onChat,
    required this.onDetail,
    required this.onAll,
    this.headline,
    super.key,
  });

  final List<RoleOption> roles;
  final bool active;
  final Future<void> Function(RoleOption) onChat, onDetail;
  final VoidCallback onAll;
  final String? headline;

  @override
  State<HomeCompanionCarousel> createState() => _HomeCompanionCarouselState();
}

class _HomeCompanionCarouselState extends State<HomeCompanionCarousel>
    with WidgetsBindingObserver {
  static const _greetings = [
    '今天想聊点什么？',
    '今天过得怎么样呀？',
    '今天有什么事让你笑了？',
    '最近有什么想跟我分享的？',
    '有什么想说的？我听着呢。',
    '今天有啥想吐槽的吗？',
    '最近在期待什么呀？',
    '有什么纠结的事？我们一起想想。',
    '最近听到什么好听的歌了吗？',
    '今天吃到什么好吃的了？',
    '要是现在能出去走走，你想去哪儿？',
    '最近遇到什么新鲜事了吗？',
    '今天有什么值得记住的小事？',
    '有什么好消息想跟我说吗？',
    '明天有什么打算呀？',
    '今天有没有哪一刻，觉得还挺不错的？',
    '最近有没有什么想试试的？',
    '现在心情怎么样呀？',
    '来啦，陪你说会儿话。',
    '要不要随便聊两句？',
  ];
  final _random = math.Random();
  final _slideGreetings = <int, String>{};
  late final _pages = PageController(
      initialPage: widget.roles.length == 1 ? 0 : widget.roles.length * 1024);
  late int _page = _pages.initialPage;
  final _strip = ScrollController();
  double _pillWidth = 0, _pillGap = 0;
  double? _stripFromPage, _stripToPage;
  double _stripFromOffset = 0, _stripToOffset = 0;
  Timer? _timer;
  bool _opening = false, _touching = false;
  bool _foreground = true;
  bool get _multiple => widget.roles.length > 1;
  int get _index => _page % widget.roles.length;

  @override
  void initState() {
    super.initState();
    _pages.addListener(_followHeroProgress);
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _schedule();
  }

  @override
  void didUpdateWidget(covariant HomeCompanionCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_multiple || !widget.active || !_foreground) return;
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted &&
          !_touching &&
          !_opening &&
          (ModalRoute.of(context)?.isCurrent ?? true) &&
          !MediaQuery.disableAnimationsOf(context) &&
          _pages.hasClients &&
          !_pages.position.isScrollingNotifier.value &&
          (!_strip.hasClients || !_strip.position.isScrollingNotifier.value)) {
        _move(_page + 1);
      } else {
        _schedule();
      }
    });
  }

  void _move(int page) {
    if (!_multiple || !_pages.hasClients || page < 0) return;
    final current = _pages.page ?? _page.toDouble();
    if ((current - page).abs() < .000001) return;
    _beginStripFollow(current, target: page);
    _schedule();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      unawaited(_pages.animateToPage(page,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic));
    }
  }

  Future<void> _open(
      Future<void> Function(RoleOption) action, RoleOption role) async {
    if (_opening) return;
    _opening = true;
    try {
      await action(role);
    } finally {
      _opening = false;
      if (mounted) _schedule();
    }
  }

  void _pageChanged(int page) {
    if (page == _page) return;
    setState(() {
      _page = page;
    });
  }

  double _stripOffsetFor(int page, double from) {
    final position = _strip.position;
    final left = (page % widget.roles.length) * (_pillWidth + _pillGap);
    final right = left + _pillWidth;
    final target = left < from
        ? left
        : right > from + position.viewportDimension
            ? right - position.viewportDimension
            : from;
    return target.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  void _beginStripFollow(double page, {int? target}) {
    _stripFromPage = page;
    _stripToPage = target?.toDouble();
    if (!_strip.hasClients || !_strip.position.hasContentDimensions) return;
    _stripFromOffset = _strip.offset;
    if (target != null) {
      _stripToOffset = _stripOffsetFor(target, _stripFromOffset);
    }
  }

  // The hero's fractional page is the only animation clock. Do not start a
  // second strip animation from onPageChanged (which fires halfway through).
  void _followHeroProgress() {
    if (!_strip.hasClients ||
        !_strip.position.hasContentDimensions ||
        _pillWidth == 0 ||
        _strip.position.isScrollingNotifier.value) {
      return;
    }
    final page = _pages.page ?? _page.toDouble();
    final from = _stripFromPage;
    if (from == null) {
      _jumpStrip(_stripOffsetFor(page.round(), _strip.offset));
      return;
    }
    final to = _stripToPage;
    if (to != null) {
      final t = ((page - from) / (to - from)).clamp(0.0, 1.0);
      _jumpStrip(ui.lerpDouble(_stripFromOffset, _stripToOffset, t)!);
      return;
    }
    var anchor = from;
    var offset = _stripFromOffset;
    // A drag may cross several pages, or reverse direction before it settles.
    while ((page - anchor).abs() > .000001) {
      final direction = page > anchor ? 1 : -1;
      final next = direction > 0 ? anchor.floor() + 1 : anchor.ceil() - 1;
      final target = _stripOffsetFor(next, offset);
      if ((page - next) * direction >= 0) {
        anchor = next.toDouble();
        offset = target;
        _stripFromPage = anchor;
        _stripFromOffset = offset;
      } else {
        final t = ((page - anchor) / (next - anchor)).clamp(0.0, 1.0);
        _jumpStrip(ui.lerpDouble(offset, target, t)!);
        return;
      }
    }
    _jumpStrip(offset);
  }

  void _jumpStrip(double offset) {
    if ((_strip.offset - offset).abs() > .000001) _strip.jumpTo(offset);
  }

  double _selectionWeight(int index) {
    final current =
        (_pages.hasClients ? _pages.page : null) ?? _page.toDouble();
    final distance = (current % widget.roles.length - index).abs();
    return (1.0 - math.min(distance, widget.roles.length - distance))
        .clamp(0.0, 1.0);
  }

  String _greetingFor(int page) => _slideGreetings.putIfAbsent(
      page, () => _greetings[_random.nextInt(_greetings.length)]);

  bool _onCarouselScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _beginStripFollow(_pages.page ?? _page.toDouble());
    }
    if (notification is ScrollEndNotification) {
      _stripFromPage = _stripToPage = null;
      _slideGreetings.removeWhere((page, _) => (page - _page).abs() > 1);
      _schedule();
    }
    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pages.removeListener(_followHeroProgress);
    _pages.dispose();
    _strip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final narrowScreen = screenWidth < 340;
    final dotCount = math.min(widget.roles.length, 5);
    final firstDot =
        (_index - dotCount ~/ 2).clamp(0, widget.roles.length - dotCount);
    final popOut = narrowScreen ? 34.0 : 44.0;
    final cardHeight = (screenWidth - 28).clamp(260.0, 440.0) * .51 +
        math.max(0, scale.scale(24) - 24) * 2.2 +
        math.max(0, scale.scale(13) - 13) * 3.8;
    final totalHeight = cardHeight + popOut;
    final pillHeight =
        (narrowScreen ? 38.0 : 45.0) + math.max(0, scale.scale(13) - 13) * 1.4;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Listener(
        onPointerDown: (_) => _touching = true,
        onPointerUp: (_) {
          _touching = false;
          _schedule();
        },
        onPointerCancel: (_) {
          _touching = false;
          _schedule();
        },
        child: SizedBox(
          height: totalHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: _onCarouselScroll,
                child: PageView.builder(
                  controller: _pages,
                  clipBehavior: Clip.none,
                  physics: _multiple
                      ? const PageScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  itemCount: _multiple ? null : 1,
                  onPageChanged: _pageChanged,
                  itemBuilder: (context, page) {
                    final roleIndex = page % widget.roles.length;
                    return _card(
                      widget.roles[roleIndex],
                      roleIndex,
                      _greetingFor(page),
                      popOut,
                    );
                  },
                ),
              ),
              if (widget.headline != null)
                Positioned(
                  top: 3,
                  left: 2,
                  right: screenWidth * .34,
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.headline!,
                          maxLines: 1,
                          style: BingoTypography.sectionTitle.copyWith(
                            fontSize: narrowScreen ? 17.5 : 19.5,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: HomePalette.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_multiple)
                Positioned(
                  left: 22,
                  bottom: 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = firstDot; i < firstDot + dotCount; i++)
                        Semantics(
                          button: true,
                          selected: i == _index,
                          label: '切换到${widget.roles[i].displayName}',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _move(_page + i - _index),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 2.2, vertical: 4),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                key: ValueKey(
                                    'carousel-dot-${widget.roles[i].id}'),
                                width: i == _index ? 11 : 3.5,
                                height: 3.5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: i == _index
                                      ? const Color(0xFFC9785A)
                                          .withValues(alpha: .52)
                                      : const Color(0xFFC9785A)
                                          .withValues(alpha: .20),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 11),
      Listener(
        onPointerDown: (_) => _touching = true,
        onPointerUp: (_) {
          _touching = false;
          _schedule();
        },
        onPointerCancel: (_) {
          _touching = false;
          _schedule();
        },
        child: SizedBox(
          key: const ValueKey('companion-preview'),
          height: pillHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 335;
              final gap = narrow ? 5.0 : 7.0;
              final pillWidth = (constraints.maxWidth - gap * 3) / 4;
              final avatarSize = narrow ? 28.0 : 34.0;
              _pillWidth = pillWidth;
              _pillGap = gap;
              return ListView.separated(
                controller: _strip,
                scrollDirection: Axis.horizontal,
                itemCount: widget.roles.length,
                separatorBuilder: (_, __) => SizedBox(width: gap),
                itemBuilder: (context, index) {
                  final role = widget.roles[index];
                  return AnimatedBuilder(
                    animation: _pages,
                    builder: (context, _) {
                      final selected = index == _index;
                      final weight = _selectionWeight(index);
                      return Semantics(
                        selected: selected,
                        button: true,
                        child: SizedBox(
                          width: pillWidth,
                          height: pillHeight,
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              key: ValueKey('companion-card-${role.id}'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _move(_page + index - _index),
                              child: Container(
                                padding: EdgeInsets.fromLTRB(
                                    narrow ? 2.5 : 3.5, 0, narrow ? 4 : 5, 0),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: weight > 0
                                      ? LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color.lerp(
                                                HomePalette.pillIdle,
                                                const Color(0xFFE97D58),
                                                weight)!,
                                            Color.lerp(
                                                HomePalette.pillIdle,
                                                HomePalette.accentDeep,
                                                weight)!,
                                          ],
                                        )
                                      : null,
                                  color:
                                      weight > 0 ? null : HomePalette.pillIdle,
                                  boxShadow: weight > 0
                                      ? [
                                          BoxShadow(
                                            color: HomePalette.accent
                                                .withValues(
                                                    alpha: .26 * weight),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: avatarSize,
                                      height: avatarSize,
                                      child: ClipOval(
                                        child: AssistantAvatar(
                                          role: role.name,
                                          size: avatarSize,
                                          cornerRadius: avatarSize / 2,
                                          closePortrait: true,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: narrow ? 3 : 4),
                                    Expanded(
                                      child: Text(
                                        role.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: narrow ? 11 : 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color.lerp(HomePalette.ink,
                                              Colors.white, weight),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    ]);
  }

  static final Map<int, bool> _transparencyCache = <int, bool>{};
  static final Set<int> _probingTransparency = <int>{};

  static int _bytesKey(Uint8List bytes) => Object.hash(
      bytes.length,
      bytes.isEmpty ? 0 : bytes[0],
      bytes.length > 32 ? bytes[32] : 0,
      bytes.isEmpty ? 0 : bytes.last);

  static bool _isTransparentWebp(Uint8List bytes) =>
      bytes.length > 20 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50 &&
      bytes[12] == 0x56 &&
      bytes[13] == 0x50 &&
      bytes[14] == 0x38 &&
      bytes[15] == 0x58 &&
      (bytes[20] & 0x10) != 0;

  static bool _looksLikeAlphaPng(Uint8List bytes) =>
      bytes.length > 26 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      (bytes[25] == 4 || bytes[25] == 6);

  bool _isTransparentCutout(Uint8List bytes) {
    if (_isTransparentWebp(bytes)) return true;
    final key = _bytesKey(bytes);
    final cached = _transparencyCache[key];
    if (cached != null) return cached;
    if (_probingTransparency.add(key)) {
      unawaited(_probeTransparency(bytes, key));
    }
    // Optimistically avoid flashing a frame on RGBA PNG cutouts while 32x32 probe finishes (~1ms).
    return _looksLikeAlphaPng(bytes);
  }

  Future<void> _probeTransparency(Uint8List bytes, int key) async {
    var transparent = false;
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 32,
        targetHeight: 32,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data != null) {
        final w = image.width;
        final h = image.height;
        int alphaAt(int x, int y) => data.getUint8((y * w + x) * 4 + 3);
        final tl = alphaAt(1.clamp(0, w - 1), 1.clamp(0, h - 1));
        final tr = alphaAt((w - 2).clamp(0, w - 1), 1.clamp(0, h - 1));
        transparent = tl < 30 && tr < 30;
      }
      image.dispose();
      codec.dispose();
    } catch (_) {
      transparent = false;
    } finally {
      _probingTransparency.remove(key);
      final prev = _transparencyCache[key];
      _transparencyCache[key] = transparent;
      if (mounted && prev != transparent) {
        setState(() {});
      }
    }
  }

  Widget _card(RoleOption role, int roleIndex, String greeting, double popOut) {
    final name = role.displayName;
    final action = name.runes.length > 7 ? '和搭子聊聊' : '和$name聊聊';
    final (topColor, bottomColor, hillColor) =
        HomePalette.tintForIndex(roleIndex);

    return LayoutBuilder(builder: (context, constraints) {
      final portraitAreaWidth =
          (constraints.maxWidth * .64).clamp(152.0, 240.0);
      final photoSize = math
          .min(portraitAreaWidth - 28, constraints.maxHeight - popOut - 22)
          .clamp(86.0, 144.0);
      final textAreaWidth = (constraints.maxWidth * .41).clamp(112.0, 166.0);

      return Stack(
        clipBehavior: Clip.none,
        children: [
          // Organic double-cloud warm studio hero card
          Positioned(
            top: popOut,
            left: 0,
            right: 0,
            bottom: 0,
            child: CustomPaint(
              painter: HomePostcardBackground(
                topColor: topColor,
                bottomColor: bottomColor,
                hillColor: hillColor,
              ),
            ),
          ),
          // Right portrait:
          // - Transparent cutouts (official, community & custom transparent PNG/WebP): pop-out standee.
          // - Opaque user-uploaded photos: panoramic right-side cloud melt clipped strictly to the
          //   exact organic cloud path, with a silky horizontal fade starting safely past the left text.
          Positioned.fill(
            child: ListenableBuilder(
              listenable: RoleAvatarStore.images,
              builder: (context, _) {
                final uploaded = RoleAvatarStore.images.value[role.name];
                if (uploaded == null || _isTransparentCutout(uploaded)) {
                  final asset = squareAvatarAsset(
                    RoleAvatarStore.assets[role.name] ??
                        assistantAvatarAsset(role.name),
                  );
                  return Align(
                    alignment: Alignment.bottomRight,
                    child: SizedBox(
                      width: portraitAreaWidth,
                      height: constraints.maxHeight,
                      child: Semantics(
                        button: true,
                        label: '查看$name的资料',
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => _open(widget.onDetail, role),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomRight,
                            children: [
                              Positioned(
                                right: 8,
                                top: math.max(2, popOut - 18),
                                child: const WarmSparksDecoration(),
                              ),
                              ClipPath(
                                clipper: const HeroPortraitBottomClipper(),
                                child: SizedBox(
                                  width: portraitAreaWidth,
                                  height: constraints.maxHeight,
                                  child: uploaded != null
                                      ? Image.memory(
                                          uploaded,
                                          gaplessPlayback: true,
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomRight,
                                          cacheWidth: 640,
                                        )
                                      : Image.asset(
                                          asset,
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomRight,
                                          cacheWidth: 640,
                                          errorBuilder: (_, __, ___) =>
                                              AssistantAvatar(
                                            role: role.name,
                                            size: photoSize,
                                            cornerRadius: 20,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }
                // Opaque user photo: panoramic blend clipped to exact cloud silhouette;
                // image sits in the right 55% and remains 100% transparent until past the left text zone.
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: popOut,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ClipPath(
                        clipper: const HomePostcardCloudClipper(),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FractionallySizedBox(
                            widthFactor: 0.55,
                            heightFactor: 1.0,
                            child: Semantics(
                              button: true,
                              label: '查看$name的资料',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _open(widget.onDetail, role),
                                child: ShaderMask(
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (rect) =>
                                      const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Colors.transparent,
                                      Colors.transparent,
                                      Color(0x52FFFFFF),
                                      Color(0xD8FFFFFF),
                                      Colors.white,
                                      Colors.white,
                                    ],
                                    stops: [0.0, 0.08, 0.24, 0.42, 0.58, 1.0],
                                  ).createShader(rect),
                                  child: Image.memory(
                                    uploaded,
                                    gaplessPlayback: true,
                                    fit: BoxFit.cover,
                                    alignment: const Alignment(0.0, -0.18),
                                    cacheWidth: 640,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: math.max(4, popOut - 10),
                      child: const IgnorePointer(
                        child: WarmSparksDecoration(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          // Left text + sleek obsidian CTA button matching Concept 1 poise
          Positioned(
            top: popOut + 12,
            bottom: 18,
            left: 22,
            width: textAreaWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: BingoTypography.sectionTitle.copyWith(
                    fontSize: 27,
                    height: 1.12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    color: HomePalette.heroInk,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '“$greeting”',
                  key: ValueKey('carousel-greeting-${role.id}'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.38,
                    color: HomePalette.heroSubInk,
                  ),
                ),
                const SizedBox(height: 11),
                FilledButton(
                  onPressed: () => _open(widget.onChat, role),
                  style: FilledButton.styleFrom(
                    backgroundColor: HomePalette.action,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 7,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          action,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
