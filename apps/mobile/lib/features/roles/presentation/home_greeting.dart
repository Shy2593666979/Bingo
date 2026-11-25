import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/features/roles/presentation/home_editorial_art.dart';
import 'package:flutter/material.dart';

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    required this.nickname,
    this.onCreateRole,
    super.key,
  });

  final String? nickname;
  final VoidCallback? onCreateRole;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? '上午好' : (hour < 18 ? '下午好' : '晚上好');
    final trimmed = nickname?.trim() ?? '';
    final name = trimmed.isEmpty ? '你' : trimmed;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 12, 2, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: BingoEditorialMark(),
                    ),
                  ),
                ),
                if (onCreateRole != null) ...[
                  const SizedBox(width: 8),
                  Material(
                    color: HomePalette.action,
                    borderRadius: BorderRadius.circular(999),
                    elevation: 0,
                    child: InkWell(
                      onTap: onCreateRole,
                      borderRadius: BorderRadius.circular(999),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded,
                                size: 16, color: Colors.white),
                            SizedBox(width: 3),
                            Text(
                              '创建搭子',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '今天，想和谁一起？',
              style: BingoTypography.sectionTitle.copyWith(
                fontSize: 21,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: HomePalette.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$greeting，$name · 慢慢聊，搭子一直都在',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: HomePalette.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
