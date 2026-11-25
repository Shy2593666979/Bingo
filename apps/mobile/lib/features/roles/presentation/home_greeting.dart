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
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
        child: Row(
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
                        EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 16, color: Colors.white),
                        SizedBox(width: 3),
                        Text(
                          '创建搭子',
                          style: TextStyle(
                            fontSize: 13,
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
      ),
    );
  }
}
