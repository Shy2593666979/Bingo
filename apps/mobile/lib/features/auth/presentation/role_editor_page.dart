import 'package:bingo/features/voices/data/voice_gateway.dart';
import 'package:bingo/features/voices/models/voice_option.dart';
import 'package:bingo/features/voices/presentation/voice_cover.dart';
import 'package:bingo/features/voices/presentation/voice_editor_page.dart';
import 'package:bingo/features/voices/presentation/voice_library_page.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:bingo/features/auth/presentation/role_editor_choices.dart';

import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/widgets/center_toast.dart';
import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/auth/presentation/avatar_crop_page.dart';
import 'package:bingo/features/chat/data/chat_gateway.dart';
import 'package:bingo/features/roles/role_traits.dart';
import 'package:bingo/shared/widgets/assistant_avatar.dart';
import 'package:bingo/shared/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RoleEditorPage extends StatefulWidget {
  const RoleEditorPage(
      {required this.gateway, required this.roles, this.role, super.key});
  final RoleGateway gateway;
  final List<RoleOption> roles;
  final RoleOption? role;

  @override
  State<RoleEditorPage> createState() => _RoleEditorPageState();
}

class _RoleEditorPageState extends State<RoleEditorPage>
    with WidgetsBindingObserver {
  static const _device = MethodChannel('bingo/device_tools');
  final _form = GlobalKey<FormState>();
  final _editorScroll = ScrollController();
  late final TextEditingController _name;
  late final TextEditingController _background;
  late final TextEditingController _speakingStyle;
  late final TextEditingController _roleType;
  bool get _builtin => widget.role != null && !widget.role!.identityEditable;
  static const _personalities = [
    '温柔体贴',
    '理性严谨',
    '幽默风趣',
    '尖酸刻薄',
    '积极活泼',
    '沉稳克制'
  ];
  RoleOption? _role;
  String? _avatarData;
  String? _voiceId;
  String? _error;
  bool _busy = false;
  int _step = 0;
  bool get _wizard => widget.role == null;
  static const _steps = [
    '认识你的新搭子',
    '找到喜欢的聊天语气',
    '让 TA 更有个性',
    '一起补全 TA 的故事',
    '为 TA 选择一个声音'
  ];
  void _changeStep(int step) {
    setState(() {
      _step = step;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editorScroll.hasClients) _editorScroll.jumpTo(0);
    });
  }

  void _advance() {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    if (_step == 2 && (_traits.length < 2 || _traits.length > 3)) {
      showCenterToast(context, '请选择 2～3 个性格标签');
      return;
    }
    if (_step < 4) {
      _changeStep(_step + 1);
    } else {
      _save();
    }
  }

  Widget _stepHeader() => Column(children: [
        Row(children: [
          for (var i = 0; i < 5; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
                child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                        color: i <= _step
                            ? BingoPalette.primary
                            : BingoPalette.line,
                        borderRadius: BorderRadius.circular(3)))),
          ]
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: Text(_steps[_step],
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w500))),
          Text('${_step + 1} / 5',
              style: const TextStyle(fontSize: 12, color: BingoPalette.muted)),
        ]),
        const SizedBox(height: 6),
        Align(
            alignment: Alignment.centerLeft,
            child: Text(
                const [
                  '从一个名字开始，认识你的新搭子。',
                  '选择你喜欢的表达方式，也可以自由描述。',
                  '选出最能代表 TA 的 2～3 个标签。',
                  '写下 TA 的经历、喜好，以及你们的相处方式。',
                  '选一个喜欢的声音，让陪伴更有温度。',
                ][_step],
                style: const TextStyle(
                    fontSize: 13, height: 1.6, color: BingoPalette.muted))),
        const SizedBox(height: 12),
      ]);
  bool _playing = false;
  int _templateGeneration = 0;
  String _progress = '';
  List<VoiceOption> _voices = [];
  int _previewGeneration = 0;
  VoiceGateway? get _voiceGateway =>
      widget.gateway is VoiceGateway ? widget.gateway as VoiceGateway : null;
  late List<String> _traits;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _role = widget.role;
    _traits = List.of(widget.role?.traits ?? ['善于倾听', '陪伴聊天']);
    _name = TextEditingController(text: widget.role?.displayName);
    _roleType =
        TextEditingController(text: widget.role?.relationship ?? '陪伴伙伴');
    _speakingStyle =
        TextEditingController(text: widget.role?.speakingStyle ?? '温柔体贴');
    _background = TextEditingController(text: widget.role?.background);
    _avatarData = widget.role?.avatarData;
    _voiceId = widget.role?.voiceId;
    _loadVoices();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _previewGeneration++;
      unawaited(_device.invokeMethod<void>('stopPreviewAudio'));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_device.invokeMethod<void>('stopPreviewAudio'));
    _previewGeneration++;
    _name.dispose();
    _background.dispose();
    _speakingStyle.dispose();
    _roleType.dispose();
    _editorScroll.dispose();
    super.dispose();
  }

  static const _standeeTemplates = <(String key, String label)>[
    ('girlfriend', '元气女孩'),
    ('boyfriend', '温柔男生'),
    ('bestie', '甜酷闺蜜'),
    ('bro', '阳光兄弟'),
    ('senior_sister', '温柔学姐'),
    ('senior_brother', '清冷学长'),
    ('teacher', '知性导师'),
    ('fitness', '运动搭子'),
    ('confidant', '治愈树洞'),
    ('child', '可爱萌娃'),
  ];
  String? _selectedTemplate;

  Future<void> _selectStandeeTemplate(String key) async {
    final generation = ++_templateGeneration;
    try {
      final data = await rootBundle.load('assets/avatars_square/$key.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
          targetWidth: 512, targetHeight: 512, allowUpscaling: false);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (!mounted || generation != _templateGeneration || png == null) return;
      setState(() {
        _selectedTemplate = key;
        _avatarData = base64Encode(png.buffer.asUint8List());
      });
    } catch (_) {
      if (mounted) showCenterToast(context, '立绘模板读取失败，请重试');
    }
  }

  Future<void> _chooseAvatar() async {
    _templateGeneration++;
    try {
      final picked =
          await _device.invokeMapMethod<String, dynamic>('pickImage');
      if (!mounted || picked == null) return;
      final image = await Navigator.of(context).push<Uint8List>(
          MaterialPageRoute(
              builder: (_) =>
                  AvatarCropPage(image: picked['bytes'] as Uint8List)));
      if (image != null && mounted) {
        _templateGeneration++;
        setState(() {
          _selectedTemplate = null;
          _avatarData = base64Encode(image);
        });
      }
    } on PlatformException catch (error) {
      if (mounted) showCenterToast(context, error.message ?? '无法打开相册，请重试');
    }
  }

  Future<RoleOption> _persist({required bool draft}) async {
    final result = await widget.gateway.saveRole(
      id: _role?.id,
      name: _name.text.trim(),
      prompt: _builtin
          ? (_background.text.trim().isEmpty
              ? '陪伴用户自然交流。'
              : _background.text.trim())
          : _background.text.trim(),
      background: _builtin ? null : _background.text.trim(),
      speakingStyle: _speakingStyle.text.trim(),
      relationship: _roleType.text.trim(),
      personalityTags: _traits,
      roleType: _roleType.text.trim(),
      personality: _personalities.contains(_speakingStyle.text.trim())
          ? _speakingStyle.text.trim()
          : null,
      avatarData: _avatarData,
      voiceId: _voiceId,
      draft: draft,
      traits: _traits,
    );
    _role = result;
    return result;
  }

  Future<void> _loadVoices() async {
    final gateway = _voiceGateway;
    if (gateway == null) return;
    try {
      final voices = await gateway.listVoices();
      if (mounted) {
        setState(() {
          _voices = voices;
          _voiceId ??= voices
              .where((voice) => voice.ready && voice.scope == 'system')
              .firstOrNull
              ?.id;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() =>
            _error = error is ApiException ? error.message : '音色库加载失败，请重试');
      }
    }
  }

  Future<void> _pickVoice() async {
    final gateway = _voiceGateway;
    if (gateway == null) return;
    _previewGeneration++;
    await _device.invokeMethod<void>('stopPreviewAudio');
    if (!mounted) return;
    final voice = await Navigator.of(context).push<VoiceOption>(
        MaterialPageRoute(
            builder: (_) => VoiceLibraryPage(
                gateway: gateway, picking: true, selectedId: _voiceId)));
    if (!mounted) return;
    if (voice != null) {
      setState(() {
        _voiceId = voice.id;
        _playing = false;
      });
    }
    await _loadVoices();
  }

  Future<void> _record() async {
    final gateway = _voiceGateway;
    if (gateway == null) return;
    _previewGeneration++;
    await _device.invokeMethod<void>('stopPreviewAudio');
    if (!mounted) return;
    final voice = await Navigator.of(context).push<VoiceOption>(
        MaterialPageRoute(builder: (_) => VoiceEditorPage(gateway: gateway)));
    if (!mounted) return;
    if (voice?.ready == true) setState(() => _voiceId = voice!.id);
    await _loadVoices();
  }

  Future<void> _preview() async {
    if (_playing) {
      await _device.invokeMethod<void>('stopPreviewAudio');
      return;
    }
    final voiceId = _voiceId;
    if (voiceId == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _progress = '正在生成中文试听…';
    });
    try {
      final generation = ++_previewGeneration;
      final audio = await _voiceGateway!.previewVoice(voiceId);
      if (!mounted || generation != _previewGeneration) return;
      setState(() {
        _busy = false;
        _playing = true;
        _progress = '';
      });
      await _device.invokeMethod<void>('playPreviewAudio', audio);
    } on Exception catch (error) {
      if (mounted) {
        setState(() =>
            _error = error is ApiException ? error.message : '试听失败，请稍后重试');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _playing = false;
          _progress = '';
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_traits.length < 2 || _traits.length > 3) {
      showCenterToast(context, '请选择 2～3 个性格标签');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = '正在保存搭子…';
    });
    try {
      await _device.invokeMethod<void>('stopPreviewAudio');
      final role = await _persist(draft: false);
      if (mounted) Navigator.of(context).pop(role);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _error = error is ApiException ? error.message : '保存失败，请检查网络后重试';
          if (_wizard && error is ApiException && error.fields.isNotEmpty) {
            const steps = {
              'avatar_data': 0,
              'name': 0,
              'character_name': 0,
              'relationship': 0,
              'role_type': 0,
              'speaking_style': 1,
              'personality': 1,
              'personality_tags': 2,
              'traits': 2,
              'background': 3,
              'prompt': 3,
              'voice_id': 4,
              'voice_source_id': 4,
              'description': 4
            };
            _step = steps[error.fields.first.split('.').last] ?? _step;
          }
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _editorScroll.hasClients) _editorScroll.jumpTo(0);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = '';
        });
      }
    }
  }

  Widget _traitPicker() => RoleTraitPicker(
      selected: _traits,
      onToggle: (label) {
        if (!_traits.contains(label) && _traits.length >= 3) {
          showCenterToast(context, '最多选择 3 个性格标签');
          return;
        }
        setState(() {
          _traits.contains(label) ? _traits.remove(label) : _traits.add(label);
        });
      });

  Widget _voicePicker(String voiceLabel) {
    final chosen = _voices.where((v) => v.id == _voiceId).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Material(
          color: BingoPalette.surface,
          borderRadius: BorderRadius.circular(22),
          child: ListTile(
              key: const ValueKey('voice-selector'),
              contentPadding: const EdgeInsets.all(16),
              onTap: _pickVoice,
              leading: chosen == null
                  ? const Icon(Icons.graphic_eq_rounded,
                      color: BingoPalette.primary, size: 32)
                  : VoiceCover(id: chosen.id, size: 48),
              title: Text('当前音色：$voiceLabel',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500, height: 1.4)),
              subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                      chosen?.description.isNotEmpty == true
                          ? chosen!.description
                          : '从音色库中挑选喜欢的声音',
                      style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: BingoPalette.muted))),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: BingoPalette.muted))),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: _voiceId == null ? null : _preview,
            icon: Icon(_playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 19),
            label: Text(_playing ? '停止试听' : '试听')),
        TextButton.icon(
            onPressed: _record,
            icon: const Icon(Icons.add_rounded, size: 19),
            label: const Text('创建新音色')),
      ]),
      if (_voices.isEmpty && _voiceGateway != null)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                onPressed: _loadVoices,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('重新加载音色'))),
    ]);
  }

  Widget _label(String title) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(title,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: BingoPalette.ink)));

  Widget _field(
          {required String keyName,
          required TextEditingController controller,
          required String hint,
          required int limit,
          int lines = 1,
          bool editable = true,
          bool requiredValue = true}) =>
      TextFormField(
          key: ValueKey(keyName),
          controller: controller,
          readOnly: !editable,
          minLines: lines,
          maxLines: lines + (lines > 1 ? 2 : 0),
          maxLength: limit,
          style: const TextStyle(
              fontSize: 15, height: 1.55, color: BingoPalette.ink),
          decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              filled: true,
              fillColor: const Color(0xFFFFFDFA),
              hintStyle: const TextStyle(
                  fontSize: 14, height: 1.55, color: BingoPalette.muted),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: BingoPalette.line)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: BingoPalette.line)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(
                      color: BingoPalette.primary, width: 1.4))),
          validator: requiredValue && editable
              ? (value) => (value?.trim().isEmpty ?? true) ? '请填写此项人物资料' : null
              : null);

  Widget _card(List<Widget> children) => Material(
      color: BingoPalette.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: BingoPalette.line)),
      child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children)));

  Widget _avatarPicker() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Semantics(
              button: !_builtin,
              label: '选择人物头像',
              child: InkWell(
                  onTap: _builtin ? null : _chooseAvatar,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                          color: BingoPalette.blush,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: BingoPalette.line)),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(23),
                          child: _builtin
                              ? AssistantAvatar(
                                  role: widget.role!.name, size: 88)
                              : _avatarData != null
                                  ? UserAvatar(
                                      avatarData: _avatarData, size: 88)
                                  : const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 28,
                                      color: BingoPalette.primary))))),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('人物头像',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 5),
                const Text('选一张喜欢的面孔',
                    style: TextStyle(fontSize: 12, color: BingoPalette.muted)),
                if (!_builtin)
                  TextButton(
                      onPressed: _chooseAvatar,
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      child: Text(_avatarData == null ? '上传头像' : '更换头像')),
              ])),
        ]),
        if (!_builtin) ...[
          const SizedBox(height: 18),
          const Text('也可以从这里选一个',
              style: TextStyle(fontSize: 12, color: BingoPalette.muted)),
          const SizedBox(height: 10),
          SizedBox(
              height: 92,
              child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _standeeTemplates.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (_, index) {
                    final (key, label) = _standeeTemplates[index];
                    final selected = _selectedTemplate == key;
                    return Semantics(
                        key: ValueKey('avatar-template-$key'),
                        button: true,
                        selected: selected,
                        label: '选用$label透明立绘',
                        child: InkWell(
                            onTap: () => _selectStandeeTemplate(key),
                            borderRadius: BorderRadius.circular(17),
                            child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 68,
                                padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                                decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFFFAE6DC)
                                        : const Color(0xFFFFFDFA),
                                    borderRadius: BorderRadius.circular(17),
                                    border: Border.all(
                                        color: selected
                                            ? BingoPalette.primary
                                            : BingoPalette.line,
                                        width: selected ? 1.4 : 1)),
                                child: Column(children: [
                                  Expanded(
                                      child: Image.asset(
                                          'assets/avatars_square/$key.webp',
                                          fit: BoxFit.contain,
                                          cacheWidth: 160)),
                                  const SizedBox(height: 4),
                                  Text(label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: selected
                                              ? BingoPalette.primaryText
                                              : BingoPalette.muted)),
                                ]))));
                  })),
        ],
      ]);

  List<Widget> _identityFields() => [
        const SizedBox(height: 18),
        _avatarPicker(),
        _label('人物名称'),
        _field(
            keyName: 'role-name',
            controller: _name,
            hint: '给 TA 起一个亲切的名字',
            limit: 30,
            editable: !_builtin),
        _label('人物关系'),
        _field(
            keyName: 'role-relationship',
            controller: _roleType,
            hint: '例如：朋友、学姐、一起运动的搭子',
            limit: 30,
            editable: !_builtin),
        if (!_builtin) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 7, runSpacing: 6, children: [
            for (final relation in ['陪伴伙伴', '朋友', '闺蜜', '好兄弟', '学姐', '同事'])
              ChoiceChip(
                  label: Text(relation, style: const TextStyle(fontSize: 12)),
                  selected: _roleType.text == relation,
                  showCheckmark: false,
                  selectedColor: BingoPalette.blush,
                  onSelected: (_) => setState(() => _roleType.text = relation))
          ])
        ],
      ];

  List<Widget> _styleFields() => [
        _label('说话风格'),
        EditorChoiceGrid(children: [
          for (final style in _personalities)
            EditorChoiceCard(
                label: style,
                selected: _speakingStyle.text == style,
                subtitle: const {
                  '温柔体贴': '语气柔和，认真接住你的感受',
                  '理性严谨': '清晰有条理，帮你理顺问题',
                  '幽默风趣': '自然接梗，轻松聊生活',
                  '尖酸刻薄': '犀利直白，带一点吐槽感',
                  '积极活泼': '有活力，愿意分享新鲜事',
                  '沉稳克制': '不急不躁，表达简洁可靠'
                }[style],
                onTap: () => setState(() => _speakingStyle.text = style))
        ]),
        const SizedBox(height: 18),
        const Text('也可以写下你喜欢的表达方式',
            style: TextStyle(fontSize: 12, color: BingoPalette.muted)),
        const SizedBox(height: 10),
        _field(
            keyName: 'role-speaking-style',
            controller: _speakingStyle,
            hint: '例如：口语自然、简洁幽默，先倾听再给建议',
            limit: 1000,
            lines: 3),
        if (_builtin)
          const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('说话风格仅对你生效，共享搭子的其他人物资料保持一致。',
                  style: TextStyle(
                      fontSize: 12, height: 1.5, color: BingoPalette.muted))),
      ];

  List<Widget> _traitFields() => [
        _label('性格标签'),
        if (_builtin)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final label in _traits) TraitBadge(label, outlined: true)
          ])
        else
          _traitPicker()
      ];

  List<Widget> _backgroundFields() => [
        _label('人物背景'),
        const Text('TA 经历过什么，喜欢什么，又会怎样和你相处？',
            style: TextStyle(
                fontSize: 12, height: 1.6, color: BingoPalette.muted)),
        const SizedBox(height: 12),
        _field(
            keyName: 'role-background',
            controller: _background,
            hint: '可以从一件小事开始：\n喜欢的生活、熟悉的领域，或你们认识的故事。',
            limit: 2000,
            lines: 6,
            editable: !_builtin),
      ];

  List<Widget> _voiceFields(String voiceLabel) => [
        _label('人物声音'),
        _voicePicker(voiceLabel),
      ];

  @override
  Widget build(BuildContext context) {
    final voiceLabel =
        _voices.where((v) => v.id == _voiceId).firstOrNull?.name ??
            widget.role?.voiceName ??
            '尚未选择';
    final sections = <List<Widget> Function()>[
      _identityFields,
      _styleFields,
      _traitFields,
      _backgroundFields,
      () => _voiceFields(voiceLabel)
    ];
    return PopScope(
        canPop: !_busy && (!_wizard || _step == 0),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_busy && _wizard && _step > 0) _changeStep(_step - 1);
        },
        child: Scaffold(
          backgroundColor: BingoPalette.ice,
          appBar: AppBar(
              backgroundColor: BingoPalette.ice,
              surfaceTintColor: Colors.transparent,
              centerTitle: true,
              leading: _wizard && _step > 0
                  ? IconButton(
                      tooltip: '上一步',
                      onPressed: _busy ? null : () => _changeStep(_step - 1),
                      icon: const Icon(Icons.arrow_back_rounded))
                  : null,
              title: Text(widget.role == null ? '创建搭子' : '编辑搭子',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w500))),
          body: SafeArea(
              top: false,
              child: AbsorbPointer(
                  absorbing: _busy,
                  child: Form(
                      key: _form,
                      child: ListView(
                          controller: _editorScroll,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          children: [
                            if (_wizard) ...[
                              _stepHeader(),
                              const SizedBox(height: 10)
                            ],
                            if (_error != null)
                              Container(
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFFFCE9E3),
                                      borderRadius: BorderRadius.circular(16)),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.info_outline_rounded,
                                            size: 19,
                                            color: BingoPalette.primaryText),
                                        const SizedBox(width: 9),
                                        Expanded(
                                            child: Text(_error!,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    height: 1.5,
                                                    color: BingoPalette
                                                        .primaryText)))
                                      ])),
                            if (_wizard && _step == 2)
                              ..._traitFields()
                            else if (_wizard)
                              _card(sections[_step]())
                            else
                              Column(children: [
                                for (var i = 0; i < sections.length; i++) ...[
                                  _card(sections[i]()),
                                  const SizedBox(height: 14)
                                ]
                              ]),
                            if (_busy)
                              Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(_progress,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: BingoPalette.muted))),
                          ])))),
          bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                  color: BingoPalette.ice,
                  border: Border(top: BorderSide(color: BingoPalette.line))),
              child: SafeArea(
                  top: false,
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(children: [
                        if (_wizard && _step > 0) ...[
                          OutlinedButton(
                              onPressed:
                                  _busy ? null : () => _changeStep(_step - 1),
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(74, 50),
                                  side: const BorderSide(
                                      color: BingoPalette.accentBorder)),
                              child: const Text('上一步')),
                          const SizedBox(width: 12)
                        ],
                        Expanded(
                            child: FilledButton(
                                onPressed: _busy
                                    ? null
                                    : _wizard
                                        ? _advance
                                        : _save,
                                style: FilledButton.styleFrom(
                                    backgroundColor: BingoPalette.primary,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 50),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(18))),
                                child: Text(
                                    _busy
                                        ? '请稍候…'
                                        : _wizard
                                            ? (_step < 4 ? '下一步' : '创建搭子')
                                            : '保存修改',
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500)))),
                      ])))),
        ));
  }
}
