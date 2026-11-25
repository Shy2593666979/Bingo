import 'package:bingo/core/role_avatar_assets.dart';
import 'package:bingo/shared/widgets/avatar_frame.dart';
import 'package:bingo/features/community/data/community_gateway.dart';
import 'package:flutter/material.dart';
import 'package:bingo/core/theme/app_theme.dart';

const communityInk = BingoPalette.ink;
const communityMuted = BingoPalette.muted;
const communityAccent = BingoPalette.primary;
const communityBackground = BingoPalette.ice;

String communityListAvatarUrl(CommunityGateway gateway, String id) {
  final uri = Uri.parse(gateway.communityAvatarUrl(id));
  return uri.replace(
      queryParameters: {...uri.queryParameters, 'size': '320'}).toString();
}

String companionShareDescription(CommunityShare share) {
  final description = share.persona?['description'];
  if (description is String && description.trim().isNotEmpty) {
    return description.trim();
  }
  return share.traits.isNotEmpty
      ? share.traits.take(2).join('，')
      : share.introduction;
}

class SharedCompanionAvatar extends StatelessWidget {
  const SharedCompanionAvatar(
      {required this.share,
      required this.gateway,
      this.size = 72,
      this.cornerRadius,
      super.key});
  final CommunityShare share;
  final CommunityGateway gateway;
  final double size;
  final double? cornerRadius;

  static const _warmBackdrops = <Color>[
    Color(0xFFFDE6DA), // Soft peach
    Color(0xFFFDF0D4), // Warm honey
    Color(0xFFFAE4E0), // Soft blush
    Color(0xFFF5ECE2), // Warm cream
    Color(0xFFF8E8DC), // Soft apricot
  ];

  static Color backdropFor(String id) {
    var hash = 2166136261;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 16777619) & 0xFFFFFFFF;
    }
    return _warmBackdrops[hash % _warmBackdrops.length];
  }

  @override
  Widget build(BuildContext context) {
    const allowed = roleAvatarFiles;
    final fallback = Image.asset(
        squareAvatarAsset(
            'assets/images/${allowed.contains(share.avatarAsset) ? share.avatarAsset : 'bingo_logo.png'}'),
        fit: BoxFit.cover);
    return AvatarFrame(
        size: size,
        cornerRadius: cornerRadius,
        color: backdropFor(share.id),
        child: SizedBox.square(
            dimension: size,
            child: Transform.scale(
                scale: allowed.contains(share.avatarAsset) ? 1.12 : 1.04,
                alignment: const Alignment(0, -0.35),
                child: share.hasAvatar
                    ? Image.network(
                        communityListAvatarUrl(gateway, share.id),
                        gaplessPlayback: true,
                        fit: BoxFit.cover,
                        cacheWidth: 320,
                        headers: {
                          if (gateway.communityAccessToken != null)
                            'Authorization':
                                'Bearer ${gateway.communityAccessToken}'
                        },
                        errorBuilder: (_, error, stack) => fallback)
                    : fallback)));
  }
}

class CompanionPortrait extends StatelessWidget {
  const CompanionPortrait(
      {required this.share,
      required this.gateway,
      this.fit = BoxFit.cover,
      super.key});
  final CommunityShare share;
  final CommunityGateway gateway;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    const allowed = roleAvatarFiles;
    final fallback = ColoredBox(
        color: const Color(0xFFEDE7EB),
        child: Image.asset(
            squareAvatarAsset(
                'assets/images/${allowed.contains(share.avatarAsset) ? share.avatarAsset : 'bingo_logo.png'}'),
            fit: fit));
    return share.hasAvatar
        ? Image.network(gateway.communityAvatarUrl(share.id),
            fit: fit,
            headers: {
              if (gateway.communityAccessToken != null)
                'Authorization': 'Bearer ${gateway.communityAccessToken}'
            },
            errorBuilder: (_, __, ___) => fallback)
        : fallback;
  }
}

class SharedPostImage extends StatelessWidget {
  const SharedPostImage(
      {required this.share,
      required this.gateway,
      required this.index,
      required this.fallback,
      super.key});
  final CommunityShare share;
  final CommunityGateway gateway;
  final int index;
  final Widget fallback;
  @override
  Widget build(BuildContext context) =>
      Image.network(gateway.communityImageUrl(share.id, index),
          fit: BoxFit.cover,
          cacheWidth: 600,
          headers: {
            if (gateway.communityAccessToken != null)
              'Authorization': 'Bearer ${gateway.communityAccessToken}'
          },
          errorBuilder: (_, error, stack) => fallback);
}

class CommunityTags extends StatelessWidget {
  const CommunityTags(this.tags, {super.key});
  final List<String> tags;

  static const _chipFills = <Color>[
    Color(0xFFFCE8DE), // Soft peach chip
    Color(0xFFFDF0D4), // Warm honey chip
    Color(0xFFF3E8DE), // Warm oat chip
  ];

  @override
  Widget build(BuildContext context) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < tags.length; i++)
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
              decoration: BoxDecoration(
                  color: _chipFills[i % _chipFills.length],
                  borderRadius: BorderRadius.circular(14)),
              child: Text(
                  tags[i].startsWith('#') ? tags[i].substring(1) : tags[i],
                  style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF5D4C41),
                      fontWeight: FontWeight.w600)))
      ]);
}

class CommunityEmpty extends StatelessWidget {
  const CommunityEmpty(
      {required this.title,
      required this.description,
      this.onAction,
      this.action = '分享我的搭子',
      super.key});
  final String title, description, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 35),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
                color: Color(0xFFF3E6DA), shape: BoxShape.circle),
            child: const Icon(Icons.diversity_1_outlined,
                size: 36, color: BingoPalette.muted)),
        const SizedBox(height: 17),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: communityInk)),
        const SizedBox(height: 8),
        Text(description,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, height: 1.7, color: communityMuted)),
        if (onAction != null) ...[
          const SizedBox(height: 20),
          FilledButton(onPressed: onAction, child: Text(action))
        ],
      ]));
}
