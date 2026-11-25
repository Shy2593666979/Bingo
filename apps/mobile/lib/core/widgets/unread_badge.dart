import 'package:flutter/material.dart';
import 'package:bingo/core/theme/app_theme.dart';

class UnreadBadge extends StatelessWidget {
  const UnreadBadge({required this.count, this.color, super.key});
  final int count;
  final Color? color;
  @override
  Widget build(BuildContext context) => Semantics(
      label: '$count条未读消息',
      child: Container(
          constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
              color: color ?? BingoPalette.primary,
              borderRadius: BorderRadius.circular(99)),
          child: Text(count > 99 ? '99+' : '$count',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  color: Colors.white,
                  fontWeight: FontWeight.w400))));
}
