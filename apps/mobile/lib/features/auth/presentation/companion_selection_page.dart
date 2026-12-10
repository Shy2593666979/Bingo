import 'dart:async';
import 'dart:convert';

import 'package:bingo/core/role_avatar_store.dart';
import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/features/auth/data/introduction_audio_player.dart';
import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/chat/data/chat_gateway.dart';
import 'package:bingo/features/roles/role_traits.dart';
import 'package:bingo/shared/widgets/avatar_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CompanionSelectionPage extends StatefulWidget {
  const CompanionSelectionPage(
      {required this.gateway, required this.onComplete, super.key});
  final CompanionSelectionGateway gateway;
  final Future<void> Function(UserProfile) onComplete;
  @override
  State<CompanionSelectionPage> createState() => _CompanionSelectionPageState();
}

class _CompanionSelectionPageState extends State<CompanionSelectionPage>
    with WidgetsBindingObserver {
  static const accent = HomePalette.accent;
  final _pager = PageController(viewportFraction: .88);
  final _audio = IntroductionAudioPlayer();
  final _selected = <String>{};
  List<RoleOption> _roles = [];
  Map<String, Map<String, dynamic>> _introductions = {};
  String? _error;
  bool _loading = true, _saving = false, _sound = true, _foreground = true;
  String? _audioError;
  int _index = 0, _voiceGeneration = 0;
  Timer? _voiceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.gateway.companionCandidates();
      final data = jsonDecode(
          await rootBundle.loadString('assets/onboarding/roles.json')) as List;
      if (!mounted) return;
      setState(() {
        _roles = items;
        _introductions = {
          for (final item in data)
            item['code'] as String: Map<String, dynamic>.from(item as Map)
        };
        _loading = false;
        if (items.isEmpty) _error = '暂时没有可选搭子，请稍后重试';
      });
      if (items.isNotEmpty) {
        _scheduleVoice();
        // 无限循环：跳到中间那份拷贝的首张，左右都能滑
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pager.hasClients) {
            _pager.jumpToPage(_roles.length);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '搭子加载失败，请检查网络后重试';
        });
      }
    }
  }

  String _code(RoleOption role) =>
      (role.avatarAsset ?? '').split('/').last.split('.').first;
  Map<String, dynamic> _intro(RoleOption role) =>
      _introductions[_code(role)] ?? {};
  String _line(RoleOption role) =>
      _intro(role)['intro'] as String? ?? role.openingLine;

  void _stopVoice() {
    _voiceGeneration++;
    _voiceTimer?.cancel();
    unawaited(_audio.stop());
  }

  void _scheduleVoice() {
    _stopVoice();
    if (!_sound || !_foreground || _saving || _roles.isEmpty) return;
    final generation = _voiceGeneration;
    _voiceTimer = Timer(const Duration(milliseconds: 280), () async {
      try {
        final data = await rootBundle
            .load('assets/onboarding/${_code(_roles[_index])}.m4a');
        if (!mounted || generation != _voiceGeneration) return;
        await _audio.play(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
        if (mounted && generation == _voiceGeneration) {
          setState(() => _audioError = null);
        }
      } catch (_) {
        if (mounted && generation == _voiceGeneration) {
          setState(() => _audioError = '语音暂未播放，点击重听');
        }
      }
    });
  }

  void _nudge(int delta) {
    if (!_pager.hasClients || _roles.isEmpty) return;
    final page = _pager.page ?? 0;
    _pager.animateToPage(page.round() + delta,
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _stopVoice();
  }

  Future<void> _submit() async {
    if (_selected.isEmpty || _saving) return;
    _stopVoice();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final profile = await widget.gateway.selectCompanions(_selected.toList());
      if (mounted) await widget.onComplete(profile);
    } catch (_) {
      if (mounted) setState(() => _error = '未能保存，请重试；已选搭子会保留');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopVoice();
    _pager.dispose();
    super.dispose();
  }

  Widget _portrait(
    RoleOption role, {
    BoxFit fit = BoxFit.contain,
    Alignment alignment = Alignment.bottomCenter,
  }) =>
      role.avatarData != null
          ? Image.memory(
              base64Decode(role.avatarData!.split(',').last),
              fit: fit,
              alignment: alignment,
            )
          : Image.asset(
              squareAvatarAsset(
                  role.avatarAsset ?? 'assets/images/bingo_logo.png'),
              fit: fit,
              alignment: alignment,
            );

  Widget _trait(String label, double s) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
        decoration: BoxDecoration(
          color: const Color(0xFFF6E3D6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TraitIcon(roleTraits[label] ?? 'chat',
                size: 13.5 * s, color: BingoPalette.primaryText),
            SizedBox(width: 4 * s),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5 * s,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: BingoPalette.primaryText,
              ),
            ),
          ],
        ),
      );

  /// Concept 2: Full-bleed editorial magazine portrait card with warm studio tint,
  /// floating glass voice button, silky bottom cream scrim, and inline select toggle.
  Widget _card(RoleOption role, int roleIndex, double s) {
    final selected = _selected.contains(role.id);
    final intro = _intro(role);
    final (tintLeft, tintRight, tintMid) = HomePalette.tintForIndex(roleIndex);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6 * s),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? HomePalette.accent.withValues(alpha: .20)
                  : const Color(0x1C9E5E3C),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight;
              return DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: selected
                        ? HomePalette.accent
                        : Colors.white.withValues(alpha: .82),
                    width: selected ? 2.2 : 1.6,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Lush sunlit editorial portrait backdrop
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [tintLeft, tintMid, tintRight],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                    // Soft sunlit studio halo behind the character
                    Positioned(
                      top: height * 0.04,
                      left: 16,
                      right: 16,
                      height: height * 0.56,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.52),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 2. Hero 3D Portrait centered generously in upper ~68%
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 6 * s,
                      height: height * 0.68,
                      child: IgnorePointer(
                        child: _portrait(
                          role,
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    // 3. Floating frosted-glass voice preview button (upper-right)
                    Positioned(
                      right: 14 * s,
                      top: 14 * s,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0x1E784A2E),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: IconButton(
                          tooltip: '重听${role.displayName}的介绍',
                          onPressed: _saving
                              ? null
                              : () {
                                  setState(() => _sound = true);
                                  _scheduleVoice();
                                },
                          style: IconButton.styleFrom(
                            fixedSize: Size.square(40 * s),
                            minimumSize: Size.square(40 * s),
                            padding: EdgeInsets.zero,
                            backgroundColor:
                                const Color(0xFFFFFDF9).withValues(alpha: .92),
                            side: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                          icon: Icon(
                            Icons.volume_up_rounded,
                            size: 21 * s,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                    // 4. Silky cream bottom editorial overlay melting upward seamlessly
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: height * 0.48,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00FCF7F0),
                              Color(0xD8FCF7F0),
                              Color(0xFFFCF7F0),
                              Color(0xFFFCF7F0),
                            ],
                            stops: [0.0, 0.24, 0.44, 1.0],
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                              20 * s, 32 * s, 20 * s, 18 * s),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          role.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 27 * s,
                                            height: 1.15,
                                            fontWeight: FontWeight.w900,
                                            color: HomePalette.ink,
                                            letterSpacing: -0.4,
                                          ),
                                        ),
                                        SizedBox(height: 2 * s),
                                        Text(
                                          intro['relation'] as String? ??
                                              role.typeLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5 * s,
                                            height: 1.35,
                                            color: HomePalette.muted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 8 * s),
                                  // Inline select toggle pill (preserves exact test labels!)
                                  FilledButton(
                                    onPressed: _saving
                                        ? null
                                        : () => setState(() {
                                              selected
                                                  ? _selected.remove(role.id)
                                                  : _selected.add(role.id);
                                            }),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: selected
                                          ? HomePalette.accentSoft
                                          : HomePalette.accent,
                                      foregroundColor: selected
                                          ? BingoPalette.primaryText
                                          : Colors.white,
                                      elevation: 0,
                                      shape: const StadiumBorder(),
                                      side: selected
                                          ? const BorderSide(
                                              color: Color(0xFFEFCBB7))
                                          : BorderSide.none,
                                      minimumSize: Size(0, 38 * s),
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 13 * s, vertical: 8 * s),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          selected
                                              ? Icons.check_circle_rounded
                                              : Icons.add_circle_rounded,
                                          size: 16 * s,
                                        ),
                                        SizedBox(width: 5 * s),
                                        Text(
                                          selected
                                              ? '已添加，再点取消'
                                              : '添加为我的搭子',
                                          style: TextStyle(
                                            fontSize: 12 * s,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10 * s),
                              Wrap(
                                spacing: 7 * s,
                                runSpacing: 5 * s,
                                children:
                                    (intro['tags'] as List? ?? role.traits)
                                        .take(2)
                                        .map((tag) => _trait('$tag', s))
                                        .toList(),
                              ),
                              SizedBox(height: 10 * s),
                              Text(
                                '“${_line(role)}”',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13 * s,
                                  height: 1.5,
                                  fontWeight: FontWeight.w500,
                                  color: HomePalette.heroSubInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _miniSelectedAvatar(RoleOption role, double size) {
    final bg = Color(RoleAvatarStore.backgroundFor(role.name));
    return Semantics(
      label: '移除${role.displayName}',
      button: true,
      child: InkWell(
        onTap:
            _saving ? null : () => setState(() => _selected.remove(role.id)),
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(color: HomePalette.action, width: 1.8),
          ),
          child: Transform.scale(
            scale: 1.12,
            alignment: const Alignment(0, -0.35),
            child: _portrait(role, fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: HomePalette.canvas,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: HomePalette.canvas,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: HomePalette.canvas,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final s = (constraints.maxHeight / 776).clamp(.78, 1.08);
                final pickedRoles =
                    _roles.where((r) => _selected.contains(r.id)).toList();

                return Column(
                  children: [
                    // 1. Editorial Header (left title + compact warm sand counter pill, zero truncation!)
                    Padding(
                      padding: EdgeInsets.fromLTRB(18, 14 * s, 14, 8 * s),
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
                                  child: Text(
                                    '选几位喜欢的搭子',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 22.5 * s,
                                      height: 1.2,
                                      fontWeight: FontWeight.w900,
                                      color: HomePalette.ink,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 3 * s),
                                Text(
                                  '左右滑动，听听 TA 的自我介绍',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12 * s,
                                    color: HomePalette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_roles.isNotEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3 * s, vertical: 2 * s),
                              decoration: BoxDecoration(
                                color: HomePalette.pillIdle,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: '上一位',
                                    onPressed: () => _nudge(-1),
                                    constraints: BoxConstraints.tightFor(
                                        width: 24 * s, height: 26 * s),
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.chevron_left_rounded,
                                      size: 18 * s,
                                      color: HomePalette.heroSubInk,
                                    ),
                                  ),
                                  Text(
                                    '${(_index + 1).toString().padLeft(2, '0')}/${_roles.length.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 11.5 * s,
                                      fontWeight: FontWeight.w700,
                                      color: HomePalette.heroSubInk,
                                      letterSpacing: .2,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: '下一位',
                                    onPressed: () => _nudge(1),
                                    constraints: BoxConstraints.tightFor(
                                        width: 24 * s, height: 26 * s),
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18 * s,
                                      color: HomePalette.heroSubInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                    // 2. Full-bleed Magazine Showcase PageView
                    Expanded(
                      child: _loading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: HomePalette.accent,
                              ),
                            )
                          : _roles.isEmpty
                              ? Center(
                                  child: TextButton(
                                    onPressed: _load,
                                    child: Text(_error ?? '重新加载'),
                                  ),
                                )
                              : PageView.builder(
                                  controller: _pager,
                                  itemCount: _roles.length * 3,
                                  physics: const BouncingScrollPhysics(
                                      parent: PageScrollPhysics()),
                                  onPageChanged: (index) {
                                    final real = index % _roles.length;
                                    setState(() {
                                      _index = real;
                                      _audioError = null;
                                    });
                                    _scheduleVoice();
                                    if (index < _roles.length ||
                                        index >= _roles.length * 2) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        if (mounted && _pager.hasClients) {
                                          _pager
                                              .jumpToPage(_roles.length + real);
                                        }
                                      });
                                    }
                                  },
                                  itemBuilder: (_, index) {
                                    final real = index % _roles.length;
                                    return AnimatedBuilder(
                                      animation: _pager,
                                      builder: (context, child) {
                                        double delta = 1;
                                        if (_pager.hasClients &&
                                            _pager.position.haveDimensions) {
                                          delta = ((_pager.page ?? 0) - index)
                                              .abs()
                                              .clamp(0.0, 1.0);
                                        }
                                        return Transform.scale(
                                          scale: 1 - .06 * delta,
                                          child: Opacity(
                                            opacity: 1 - .42 * delta,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: _card(_roles[real], real, s),
                                    );
                                  },
                                ),
                    ),

                    if (_audioError != null)
                      Padding(
                        padding: EdgeInsets.only(top: 2 * s),
                        child: TextButton(
                          onPressed: _scheduleVoice,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: HomePalette.accent,
                          ),
                          child: Text(_audioError!,
                              style: const TextStyle(fontSize: 11.5)),
                        ),
                      ),

                    if (_error != null && _roles.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.fromLTRB(20, 4 * s, 20, 2 * s),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFD94A4A),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    // 3. Concept 2 Signature Floating Obsidian Bottom Dock Pill
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 8 * s, 16, 14 * s),
                      child: Container(
                        padding: EdgeInsets.fromLTRB(
                            14 * s, 9 * s, 9 * s, 9 * s),
                        decoration: BoxDecoration(
                          color: HomePalette.action,
                          borderRadius: BorderRadius.circular(34),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2E1E1C1A),
                              blurRadius: 18,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            if (pickedRoles.isNotEmpty) ...[
                              SizedBox(
                                height: 34 * s,
                                width:
                                    (34 + (pickedRoles.length.clamp(1, 3) - 1) * 20) *
                                        s,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    for (var i = 0;
                                        i < pickedRoles.length && i < 3;
                                        i++)
                                      Positioned(
                                        left: i * 20.0 * s,
                                        child: _miniSelectedAvatar(
                                            pickedRoles[i], 34 * s),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 9 * s),
                            ],
                            Expanded(
                              child: Semantics(
                                label: '已添加 ${_selected.length} 位',
                                excludeSemantics: true,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      const TextSpan(text: '已添加 '),
                                      TextSpan(
                                        text: '${_selected.length}',
                                        style: const TextStyle(
                                          color: Color(0xFFFF9A7A),
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const TextSpan(text: ' 位'),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5 * s,
                                    fontWeight: FontWeight.w600,
                                    color: HomePalette.canvas,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 8 * s),
                            FilledButton(
                              onPressed: _selected.isEmpty || _saving
                                  ? null
                                  : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: HomePalette.accent,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFF332F2C),
                                disabledForegroundColor:
                                    const Color(0xFF9F958D),
                                elevation: 0,
                                shape: const StadiumBorder(),
                                minimumSize: Size(0, 42 * s),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16 * s, vertical: 10 * s),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                _saving
                                    ? '正在保存…'
                                    : _selected.isEmpty
                                        ? '至少添加一位搭子'
                                        : '选好了，开始聊天',
                                style: TextStyle(
                                  fontSize: 13 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
}
