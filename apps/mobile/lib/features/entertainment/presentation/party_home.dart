import 'package:bingo/core/role_avatar_store.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/features/entertainment/domain/game_setup.dart';
import 'package:bingo/features/entertainment/presentation/entertainment_art.dart';
import 'package:bingo/features/entertainment/presentation/game_widgets.dart';
import 'package:bingo/features/entertainment/presentation/party_decoration.dart';
import 'package:flutter/material.dart';

class EntertainmentHome extends StatelessWidget {
  const EntertainmentHome(
      {required this.people,
      required this.loading,
      required this.failed,
      required this.onRefresh,
      required this.onCreate,
      required this.onCreateRole,
      required this.onStart,
      this.username = '我',
      this.userAvatarData,
      this.resumeTitle,
      this.resumeSubtitle = '回到上次的小聚',
      this.onResume,
      super.key});
  final List<GameCompanion> people;
  final bool loading, failed;
  final String username;
  final String? userAvatarData, resumeTitle;
  final String resumeSubtitle;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate, onCreateRole;
  final ValueChanged<CompanionGame> onStart;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5EBE2),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: HomePalette.accent,
          backgroundColor: HomePalette.recentSurface,
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 24, 12, 16),
            children: [
              // 1. Refined Editorial Header (exact Concept 3B vertical poise + high-contrast obsidian "+ 创建", zero underline!)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '一起坐坐',
                                  style: TextStyle(
                                    fontSize: 32,
                                    height: 1.12,
                                    color: HomePalette.ink,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Transform.translate(
                                  offset: const Offset(0, -2),
                                  child: const SizedBox(
                                    width: 22,
                                    height: 24,
                                    child: CustomPaint(
                                      painter: _TitleAccentPainter(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '和熟悉的搭子，玩点不一样的',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.8,
                              height: 1.35,
                              color: HomePalette.heroSubInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: '创建搭子或群聊',
                      child: FilledButton(
                        onPressed: onCreate,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFF7F0),
                          foregroundColor: HomePalette.ink,
                          elevation: 2,
                          shadowColor: const Color(0x33865D43),
                          shape: const StadiumBorder(),
                          minimumSize: const Size(81, 37),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 9,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded,
                                size: 17, color: HomePalette.ink),
                            SizedBox(width: 3),
                            Text('创建'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 29),
              if (loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: HomePalette.accent,
                    backgroundColor: HomePalette.pillIdle,
                  ),
                ),
              if (failed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '搭子暂时没读到，稍后重试。',
                          style: TextStyle(fontSize: 12, color: gameMuted),
                        ),
                      ),
                      TextButton(
                        onPressed: onRefresh,
                        style: TextButton.styleFrom(
                          foregroundColor: HomePalette.accent,
                        ),
                        child: const Text('重试'),
                      ),
                    ],
                  ),
                ),

              // 2. Slim Floating Resume Bar right below header (exact Concept 3B Y-position)
              if (resumeTitle != null) ...[
                _ResumePillBar(
                  title: resumeTitle!,
                  subtitle: resumeSubtitle,
                  onResume: onResume,
                ),
                const SizedBox(height: 13),
              ],

              // 3. Two Signature Warm 3D Clay Tabletop Game Cards (exact Concept 3B proportions!)
              for (final game in CompanionGame.values) ...[
                _ActivityCard(
                  game: game,
                  onTap: loading ? null : () => onStart(game),
                ),
                const SizedBox(height: 10),
              ],

              // 4. Bottom "我的搭子" Warm Cream Dock Card with 4 Circular Pastel Portraits
              _CompanionDockCard(
                people: people,
                loading: loading,
                onAll: () => onStart(CompanionGame.truth),
                onCreateRole: onCreateRole,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumePillBar extends StatelessWidget {
  const _ResumePillBar({
    required this.title,
    required this.subtitle,
    required this.onResume,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onResume;

  String get _compactSuffix {
    final trimmed = subtitle.trim();
    if (trimmed.isEmpty) return '';
    final cleaned = trimmed.replaceFirst('上次玩到', '').replaceAll(' ', '').trim();
    return cleaned.isEmpty ? '' : '（$cleaned）';
  }

  @override
  Widget build(BuildContext context) {
    final suffix = _compactSuffix;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B4B2E1E),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: HomePalette.recentSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFECE2D6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onResume,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 7, 9, 7),
            child: Row(
              children: [
                Container(
                  width: 8.5,
                  height: 8.5,
                  decoration: BoxDecoration(
                    color: HomePalette.accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: HomePalette.accent.withValues(alpha: 0.35),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                const Text(
                  '继续 · ',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: HomePalette.ink,
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: HomePalette.ink,
                          ),
                        ),
                      ),
                      if (suffix.isNotEmpty)
                        Flexible(
                          child: Text(
                            suffix,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: HomePalette.heroSubInk,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: const ShapeDecoration(
                    color: HomePalette.accent,
                    shape: StadiumBorder(),
                  ),
                  child: const Text(
                    '继续 ›',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.game, required this.onTap});
  final CompanionGame game;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final truth = game == CompanionGame.truth;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final badgeText = truth ? '热场首选 · 2-5人' : '烧脑推理 · 5/7人';
    final subtitleText = truth ? '聊真心，做挑战，更了解彼此' : '天黑请闭眼，找出隐藏的狼人';
    final ctaText = truth ? '去玩一玩' : '去组局';

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: truth ? const Color(0x18B56544) : const Color(0x18A87A32),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: truth ? 177 : 165),
            child: Stack(
              children: [
                // Lush warm peach (Truth) or warm golden-honey (Werewolf) gradient
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: truth
                            ? const [
                                Color(0xFFFDEEE4),
                                Color(0xFFFCD9C3),
                                Color(0xFFF7C2A2),
                              ]
                            : const [
                                Color(0xFFFDF3D2),
                                Color(0xFFFADFA4),
                                Color(0xFFF2C876),
                              ],
                        stops: const [0.0, 0.54, 1.0],
                      ),
                    ),
                  ),
                ),
                // Soft sunlit studio glow on left text side
                Positioned(
                  left: -24,
                  top: -24,
                  width: 190,
                  height: 190,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.42),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Right seamless sculpted 3D matte-clay tabletop artwork (exact Concept 3B scale & breathing corridor)
                if (truth)
                  Positioned(
                    right: textScale > 1.5 ? 2 : 10,
                    top: textScale > 1.5 ? 16 : 24,
                    bottom: textScale > 1.5 ? 12 : 12,
                    width: textScale > 1.5 ? 106 : 134,
                    child: ExcludeSemantics(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: PartyDecoration(
                          PartyDecorationKind.truth,
                          width: textScale > 1.5 ? 106 : 134,
                          height: textScale > 1.5 ? 110 : 139,
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    right: textScale > 1.5 ? -8 : -10,
                    bottom: textScale > 1.5 ? -10 : -26,
                    width: textScale > 1.5 ? 118 : 180,
                    height: textScale > 1.5 ? 126 : 187,
                    child: ExcludeSemantics(
                      child: PartyDecoration(
                        PartyDecorationKind.wolf,
                        width: textScale > 1.5 ? 118 : 180,
                        height: textScale > 1.5 ? 126 : 187,
                      ),
                    ),
                  ),
                // Left editorial content column (exact Concept 3B vertical rhythm, zero overflow at 2.0x!)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    truth ? 20 : 16,
                    textScale > 1.5 ? 94 : 128,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10.5, vertical: 4),
                        decoration: ShapeDecoration(
                          color: truth
                              ? const Color(0xFFFFD4AD)
                              : const Color(0xF2FFF7DB),
                          shape: const StadiumBorder(),
                          shadows: truth
                              ? null
                              : const [
                                  BoxShadow(
                                    color: Color(0x169B6B1E),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Text(
                          badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.8,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            color: truth
                                ? const Color(0xFF35291E)
                                : const Color(0xFF493418),
                          ),
                        ),
                      ),
                      SizedBox(height: truth ? 12 : 9),
                      Text(
                        game.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: truth ? 28 : 32,
                          height: 1.14,
                          fontWeight: FontWeight.w900,
                          color: HomePalette.ink,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4.5),
                      Text(
                        subtitleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: HomePalette.heroSubInk,
                        ),
                      ),
                      SizedBox(height: truth ? 16 : 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 7),
                        decoration: ShapeDecoration(
                          gradient: LinearGradient(
                            colors: truth
                                ? const [Color(0xFFE96943), Color(0xFFE55D39)]
                                : const [Color(0xFF302D28), Color(0xFF201E1B)],
                          ),
                          shape: const StadiumBorder(),
                          shadows: [
                            BoxShadow(
                              color: truth
                                  ? const Color(0x2EBD4726)
                                  : const Color(0x261E1C1A),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                ctaText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: truth ? 14.5 : 16,
                                  height: truth ? 1.3 : 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14.5,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Delicate luminous editorial glass/paper inner rim matching Concept 3B
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.58),
                          width: 1.2,
                        ),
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
}

class _CompanionDockCard extends StatelessWidget {
  const _CompanionDockCard({
    required this.people,
    required this.loading,
    required this.onAll,
    required this.onCreateRole,
  });

  final List<GameCompanion> people;
  final bool loading;
  final VoidCallback onAll;
  final VoidCallback onCreateRole;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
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
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFECE2D6)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '我的搭子',
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        color: HomePalette.ink,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onAll,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(64, 26),
                      foregroundColor: HomePalette.muted,
                    ),
                    child: const Text(
                      '全部搭子 ›',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (people.isNotEmpty)
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 8.0;
                    final shown = people.take(4).toList();
                    final avatarSize = ((constraints.maxWidth - gap * 3) / 4)
                        .clamp(52.0, 82.0);
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < shown.length; i++) ...[
                          if (i > 0) const SizedBox(width: gap),
                          Expanded(
                            child: InkWell(
                              onTap: loading ? null : onAll,
                              borderRadius: BorderRadius.circular(16),
                              child: Column(
                                children: [
                                  ListenableBuilder(
                                    listenable: RoleAvatarStore.backgrounds,
                                    builder: (context, _) => Container(
                                      width: avatarSize,
                                      height: avatarSize,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(
                                          RoleAvatarStore.backgroundFor(
                                            shown[i].avatarKey,
                                          ),
                                        ),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Transform.scale(
                                        scale: 1.12,
                                        alignment: const Alignment(0, -0.35),
                                        child: EntertainmentPortrait(
                                          shown[i],
                                          cacheWidth: 220,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5.5),
                                  Text(
                                    shown[i].name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      height: 1.25,
                                      color: HomePalette.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        for (var pad = shown.length; pad < 4; pad++) ...[
                          const SizedBox(width: gap),
                          const Expanded(child: SizedBox.shrink()),
                        ],
                      ],
                    );
                  },
                )
              else if (!loading)
                Center(
                  child: TextButton(
                    onPressed: onCreateRole,
                    style: TextButton.styleFrom(
                      foregroundColor: HomePalette.accent,
                    ),
                    child: const Text('先创建两位搭子，一起开场'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleAccentPainter extends CustomPainter {
  const _TitleAccentPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HomePalette.accent
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(2.5, 9), const Offset(6, 1.5), paint);
    canvas.drawLine(const Offset(8, 12.5), const Offset(17, 6.5), paint);
    canvas.drawLine(const Offset(10, 18.5), const Offset(19, 17.5), paint);
  }

  @override
  bool shouldRepaint(covariant _TitleAccentPainter oldDelegate) => false;
}
