import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/features/roles/role_traits.dart';
import 'package:flutter/material.dart';

class EditorChoiceCard extends StatelessWidget {
  const EditorChoiceCard(
      {required this.label,
      required this.selected,
      required this.onTap,
      this.subtitle,
      this.icon,
      super.key});
  final String label;
  final String? subtitle;
  final Widget? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
              color:
                  selected ? const Color(0xFFFAE6DC) : const Color(0xFFFFFDFA),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected ? BingoPalette.primary : BingoPalette.line,
                  width: selected ? 1.4 : 1)),
          child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            if (icon != null) ...[
                              icon!,
                              const SizedBox(width: 8)
                            ],
                            Expanded(
                                child: Text(label,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.35,
                                        fontWeight: FontWeight.w500,
                                        color: BingoPalette.ink))),
                            const SizedBox(width: 4),
                            Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                size: 17,
                                color: selected
                                    ? BingoPalette.primary
                                    : BingoPalette.accentBorder),
                          ]),
                          if (subtitle != null) ...[
                            const SizedBox(height: 7),
                            Text(subtitle!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: BingoPalette.muted))
                          ],
                        ])),
              )),
        ),
      );
}

class EditorChoiceGrid extends StatelessWidget {
  const EditorChoiceGrid({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
        final single = MediaQuery.textScalerOf(context).scale(14) > 22;
        final width = single ? size.maxWidth : (size.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final child in children) SizedBox(width: width, child: child)
        ]);
      });
}

class RoleTraitPicker extends StatefulWidget {
  const RoleTraitPicker(
      {required this.selected, required this.onToggle, super.key});
  final List<String> selected;
  final ValueChanged<String> onToggle;
  @override
  State<RoleTraitPicker> createState() => _RoleTraitPickerState();
}

class _RoleTraitPickerState extends State<RoleTraitPicker> {
  int _group = 0;
  bool _expanded = false;
  static const _connection = [
    '主动关心',
    '温柔体贴',
    '善于倾听',
    '安心陪伴',
    '情绪安抚',
    '温暖治愈',
    '耐心倾听',
    '专属陪伴',
    '贴心恋人',
    '甜蜜互动',
    '生活关怀',
    '暖心叮嘱',
    '安静陪伴',
    '尊重节奏'
  ];
  static const _character = [
    '阳光开朗',
    '有趣好聊',
    '陪伴聊天',
    '幽默风趣',
    '轻松幽默',
    '沉稳可靠',
    '思路清晰',
    '沉稳温和',
    '天马行空',
    '童真快乐',
    '积极活泼',
    '积极向上',
    '正能量',
    '鼓励支持'
  ];

  @override
  Widget build(BuildContext context) {
    final groups = [
      _connection,
      _character,
      roleTraits.keys
          .where((v) => !_connection.contains(v) && !_character.contains(v))
          .toList()
    ];
    final options = groups[_group];
    final visible = _expanded ? options : options.take(8);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0xFFF5E9DC),
              borderRadius: BorderRadius.circular(20)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                  child: Text('TA 的性格',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: BingoPalette.ink))),
              Text('已选 ${widget.selected.length} / 3',
                  style: const TextStyle(
                      fontSize: 12, color: BingoPalette.primaryText)),
            ]),
            const SizedBox(height: 6),
            const Text('选择 2～3 个性格标签',
                style: TextStyle(fontSize: 12, color: BingoPalette.muted)),
            const SizedBox(height: 12),
            if (widget.selected.isEmpty)
              const Text('从下面挑两个，慢慢认识 TA。',
                  style: TextStyle(fontSize: 13, color: BingoPalette.muted)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final label in widget.selected)
                InputChip(
                    key: ValueKey('selected-trait-$label'),
                    label: Text(label,
                        style: const TextStyle(
                            fontSize: 12, color: BingoPalette.ink)),
                    backgroundColor: const Color(0xFFFFFDFA),
                    side: BorderSide.none,
                    deleteIcon: const Icon(Icons.close_rounded, size: 15),
                    deleteButtonTooltipMessage: '移除$label',
                    onDeleted: () => widget.onToggle(label)),
            ]),
          ])),
      const SizedBox(height: 20),
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < 3; i++)
              Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                      label: Text(const ['相处方式', '聊天个性', '兴趣日常'][i]),
                      selected: _group == i,
                      showCheckmark: false,
                      selectedColor: BingoPalette.ink,
                      backgroundColor: const Color(0xFFF0E6DB),
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                          fontSize: 13,
                          color:
                              _group == i ? Colors.white : BingoPalette.muted),
                      onSelected: (_) => setState(() {
                            _group = i;
                            _expanded = false;
                          }))),
          ])),
      const SizedBox(height: 14),
      EditorChoiceGrid(children: [
        for (final label in visible)
          EditorChoiceCard(
              key: ValueKey('trait-option-$label'),
              label: label,
              selected: widget.selected.contains(label),
              icon: TraitIcon(roleTraits[label]!,
                  size: 17, color: BingoPalette.primary),
              onTap: () => widget.onToggle(label))
      ]),
      Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              icon: Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18),
              label: Text(_expanded ? '收起更多标签' : '展开更多标签',
                  style: const TextStyle(fontSize: 12)))),
    ]);
  }
}
