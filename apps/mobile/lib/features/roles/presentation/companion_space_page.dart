import 'dart:async';

import 'package:bingo/core/design/bingo_icon.dart';
import 'package:bingo/core/role_avatar_store.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/core/widgets/recent_chat_feedback.dart';
import 'package:bingo/core/widgets/unread_badge.dart';
import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/chat/data/chat_gateway.dart';
import 'package:bingo/features/group_chat/data/group_gateway.dart';
import 'package:bingo/features/roles/data/local_role_order_store.dart';
import 'package:bingo/features/roles/presentation/home_companion_carousel.dart';
import 'package:bingo/features/roles/presentation/home_editorial_art.dart';
import 'package:bingo/features/roles/presentation/home_greeting.dart';
import 'package:bingo/features/stickers/sticker.dart';
import 'package:bingo/shared/widgets/assistant_avatar.dart';
import 'package:bingo/shared/widgets/avatar_frame.dart';
import 'package:bingo/shared/widgets/group_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CompanionSpacePage extends StatefulWidget {
  const CompanionSpacePage(
      {required this.gateway,
      required this.groups,
      required this.userId,
      required this.onChat,
      required this.onDetail,
      required this.onOpenGroup,
      required this.onCreateGroup,
      required this.onCreateRole,
      required this.onAllGroups,
      required this.onCommunity,
      required this.onMessages,
      this.onEntertainment,
      this.onReady,
      this.showHeader = true,
      this.nickname,
      this.active = true,
      super.key});
  final RoleGateway gateway;
  final GroupGateway groups;
  final String userId;
  final Future<void> Function(RoleOption) onChat, onDetail;
  final Future<void> Function(ChatGroup) onOpenGroup;
  final Future<void> Function(String) onCreateGroup;
  final Future<void> Function() onCreateRole;
  final VoidCallback? onReady, onEntertainment;
  final VoidCallback onAllGroups, onCommunity, onMessages;
  final bool showHeader, active;
  final String? nickname;
  @override
  State<CompanionSpacePage> createState() => CompanionSpacePageState();
}

class CompanionSpacePageState extends State<CompanionSpacePage> {
  bool _startupReported = false;
  List<RoleOption>? _roles;
  List<ChatGroup> _groups = [];
  bool _failed = false, _loading = false;
  int _version = 0;
  final _order = const AndroidLocalRoleOrderStore();
  @override
  void initState() {
    super.initState();
    unawaited(refresh());
  }

  @override
  void didUpdateWidget(covariant CompanionSpacePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _version++;
      _loading = false;
      _roles = null;
      _groups = [];
      unawaited(refresh());
    }
  }

  Future<void> createCompanion() => widget.onCreateRole();
  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    final version = ++_version;
    try {
      final result = await Future.wait<Object>(
          [widget.gateway.listRoles(), widget.groups.listGroups()]);
      List<String> order = [];
      try {
        order = await _order.load(widget.userId);
      } catch (_) {}
      if (!mounted || version != _version) return;
      setState(() {
        _roles = applyLocalRoleOrder(result[0] as List<RoleOption>, order);
        _groups = result[1] as List<ChatGroup>;
        _failed = false;
      });
    } catch (_) {
      if (mounted && version == _version) setState(() => _failed = true);
    } finally {
      if (version == _version) _loading = false;
      if (!_startupReported && widget.onReady != null) {
        if (mounted && version == _version) {
          await _prepareHomeImages();
          await WidgetsBinding.instance.endOfFrame;
          if (mounted && version == _version) {
            _startupReported = true;
            widget.onReady?.call();
          }
        }
      }
    }
  }

  Future<void> _prepareHomeImages() async {
    ImageProvider portrait(String name) {
      final bytes = RoleAvatarStore.images.value[name];
      if (bytes != null) {
        return ResizeImage.resizeIfNeeded(640, null, MemoryImage(bytes));
      }
      return ResizeImage.resizeIfNeeded(
          640,
          null,
          AssetImage(squareAvatarAsset(
              RoleAvatarStore.assets[name] ?? assistantAvatarAsset(name))));
    }

    final names = {
      ...?_roles?.take(6).map((r) => r.name),
      for (final group in _groups.take(2))
        ...group.activeMembers.map((m) => m.roleName),
    };
    final jobs = <Future<void>>[
      AssistantAvatar.precacheAvatars(context, names),
      for (final name in names)
        precacheImage(portrait(name), context, onError: (_, __) {}),
    ];
    await Future.wait(jobs)
        .timeout(const Duration(seconds: 5), onTimeout: () => []);
  }

  void _allPartners() => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheet) => SafeArea(
          child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .65,
              child: Column(children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                    child: Row(children: [
                      const Expanded(
                          child: Text('我的搭子',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700))),
                      IconButton(
                          onPressed: () => Navigator.pop(sheet),
                          icon: const Icon(Icons.close_rounded))
                    ])),
                Expanded(
                    child: ListView(children: [
                  for (final role in _roles ?? <RoleOption>[])
                    ListTile(
                        leading: ClipOval(
                          child: AssistantAvatar(
                            role: role.name,
                            size: 44,
                            cornerRadius: 22,
                          ),
                        ),
                        title: Text(role.displayName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(role.cardDescription,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          Navigator.pop(sheet);
                          widget.onDetail(role);
                        })
                ]))
              ]))));

  Widget _editorialFeatureCard({
    required Widget illustration,
    required String title,
    required String subtitle,
    required Color startColor,
    required Color endColor,
    required Color badgeColor,
    required VoidCallback onTap,
    required bool compact,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [startColor, endColor],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: .55)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x149B6443),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: compact ? 82 : 96),
              child: Padding(
                padding: EdgeInsets.fromLTRB(compact ? 4 : 4, compact ? 10 : 10,
                    compact ? 7 : 9, compact ? 10 : 10),
                child: Row(
                  children: [
                    illustration,
                    SizedBox(width: compact ? 3 : 4),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BingoTypography.itemTitle.copyWith(
                              fontSize: compact ? 14 : 16,
                              fontWeight: FontWeight.w800,
                              color: HomePalette.ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: compact ? 9.5 : 10,
                                    color: HomePalette.heroSubInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 12.5,
                                  color: Colors.white,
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
      ),
    );
  }

  Widget _recentRow({
    required Widget avatar,
    required String name,
    required String preview,
    required int unread,
    required VoidCallback onTap,
    bool group = false,
    bool showDivider = true,
  }) =>
      RecentChatFeedback(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: showDivider
                ? const Border(bottom: BorderSide(color: HomePalette.divider))
                : null,
          ),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BingoTypography.itemTitle.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: HomePalette.ink,
                          ),
                        ),
                      ),
                      if (group) ...[
                        const SizedBox(width: 5),
                        const BingoIcon(
                          BingoSymbol.group,
                          size: 14,
                          color: HomePalette.muted,
                        ),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      ChatSticker.preview(preview),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: HomePalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (unread > 0) ...[
                UnreadBadge(count: unread, color: HomePalette.accent),
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: Color(0xFFC2B9B0),
              ),
            ],
          ),
        ),
      );

  List<Widget> _recentChats() {
    final items = <({
      DateTime date,
      Widget avatar,
      String name,
      String preview,
      int unread,
      bool group,
      VoidCallback onTap,
    })>[];
    for (final g
        in _groups.where((g) => !g.archived && g.lastMessage != null)) {
      items.add((
        date: g.lastActivity,
        avatar: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFF9ECE3),
          ),
          child: ClipOval(
            child: GroupAvatar(members: g.activeMembers, size: 54),
          ),
        ),
        name: g.name,
        preview: '${g.senderNameFor(g.lastMessage!)}：${g.lastMessage!.content}',
        unread: g.unread,
        group: true,
        onTap: () => widget.onOpenGroup(g),
      ));
    }
    for (final r in (_roles ?? <RoleOption>[])
        .where((r) => r.messageCount > 0 && !r.archived)) {
      items.add((
        date: r.lastMessageAt ?? DateTime(2000),
        avatar: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFF9ECE3),
          ),
          child: ClipOval(
            child: AssistantAvatar(
              role: r.name,
              size: 54,
              cornerRadius: 27,
              closePortrait: true,
            ),
          ),
        ),
        name: r.displayName,
        preview: r.lastMessage ?? '和搭子聊聊吧',
        unread: r.unreadCount,
        group: false,
        onTap: () => widget.onChat(r),
      ));
    }
    items.sort((a, b) => b.date.compareTo(a.date));
    final top = items.take(2).toList();
    return [
      for (var i = 0; i < top.length; i++)
        _recentRow(
          avatar: top[i].avatar,
          name: top[i].name,
          preview: top[i].preview,
          unread: top[i].unread,
          group: top[i].group,
          showDivider: i < top.length - 1,
          onTap: top[i].onTap,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final roles = _roles;
    final recent = _recentChats();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: HomePalette.canvas,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: ColoredBox(
        color: HomePalette.canvas,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: HomePalette.accent,
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
              children: [
                if (widget.showHeader)
                  HomeGreeting(
                    nickname: widget.nickname,
                    onCreateRole: widget.onCreateRole,
                  ),
                if (roles == null && !_failed)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: HomePalette.accent),
                    ),
                  )
                else if (roles == null)
                  TextButton(onPressed: refresh, child: const Text('加载失败，点击重试'))
                else if (roles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: HomePalette.action,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: widget.onCreateRole,
                      child: const Text('创建自己的第一位搭子'),
                    ),
                  )
                else
                  HomeCompanionCarousel(
                    key: ValueKey(
                      (widget.userId, roles.map((r) => r.id).join('|')),
                    ),
                    roles: roles,
                    active: widget.active,
                    headline: widget.showHeader ? '今天，想和谁一起？' : null,
                    onChat: widget.onChat,
                    onDetail: widget.onDetail,
                    onAll: _allPartners,
                  ),
                const SizedBox(height: 11),
                LayoutBuilder(builder: (context, constraints) {
                  final compact = constraints.maxWidth < 330 ||
                      MediaQuery.textScalerOf(context).scale(14) > 17.5;
                  final iconSize = compact ? 50.0 : 72.0;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _editorialFeatureCard(
                          illustration: ClayGamepadIllustration(size: iconSize),
                          title: '搭子小聚',
                          subtitle: '组队 · 派对',
                          startColor: HomePalette.partyStart,
                          endColor: HomePalette.partyEnd,
                          badgeColor: HomePalette.accent,
                          onTap: widget.onEntertainment ?? widget.onAllGroups,
                          compact: compact,
                        ),
                        const SizedBox(width: 10),
                        _editorialFeatureCard(
                          illustration:
                              ClayLightbulbIllustration(size: iconSize),
                          title: '社区灵感',
                          subtitle: '热门 · 搭子',
                          startColor: HomePalette.communityStart,
                          endColor: HomePalette.communityEnd,
                          badgeColor: const Color(0xFFE78946),
                          onTap: widget.onCommunity,
                          compact: compact,
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Material(
                      color: HomePalette.pillIdle,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: widget.onCommunity,
                        borderRadius: BorderRadius.circular(999),
                        child: const Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.explore_outlined,
                                size: 15,
                                color: HomePalette.ink,
                              ),
                              SizedBox(width: 5),
                              Text(
                                '社区推荐',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: HomePalette.ink,
                                ),
                              ),
                              SizedBox(width: 3),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 15,
                                color: HomePalette.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _allPartners,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 28),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: HomePalette.muted,
                      ),
                      child: const Text(
                        '全部 ›',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: HomePalette.recentSurface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: HomePalette.entryBorder.withValues(alpha: .75),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0660412E),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: widget.onMessages,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '最近聊天',
                                  style: BingoTypography.sectionTitle.copyWith(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    color: HomePalette.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (recent.isNotEmpty)
                        ...recent
                      else if (roles != null)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 18),
                          child: Text(
                            '最近的对话会显示在这里',
                            style: BingoTypography.caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
