import 'package:bingo/core/theme/app_theme.dart';
import 'package:bingo/core/theme/home_palette.dart';
import 'package:bingo/core/widgets/center_toast.dart';
import 'package:bingo/features/auth/models/auth_models.dart';
import 'package:bingo/features/auth/presentation/password_recovery_page.dart';
import 'package:bingo/features/auth/presentation/user_agreement_page.dart';
import 'package:bingo/features/chat/data/chat_gateway.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _AuthMode { login, register }

class AuthPage extends StatefulWidget {
  const AuthPage({
    required this.gateway,
    required this.onAuthenticated,
    super.key,
  });

  final AuthGateway gateway;
  final ValueChanged<AuthResult> onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  _AuthMode _mode = _AuthMode.login;
  bool _obscurePassword = true;
  bool _agreed = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_agreed) {
      showCenterToast(context, '请先阅读并同意用户协议和隐私政策');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = _mode == _AuthMode.login
          ? await widget.gateway
              .login(_phoneController.text.trim(), _passwordController.text)
          : await widget.gateway
              .register(_phoneController.text.trim(), _passwordController.text);
      if (mounted) widget.onAuthenticated(result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) setState(() => _error = '无法连接服务端，请检查网络后重试');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _pillDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    const radius = BorderRadius.all(Radius.circular(28));
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: HomePalette.muted,
        fontSize: 15,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: const Color(0xFFFFFCF8),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFECE2D6)),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFECE2D6)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: HomePalette.accent, width: 1.4),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFD94A4A)),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0xFFD94A4A), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLogin = _mode == _AuthMode.login;
    final screenH = MediaQuery.sizeOf(context).height;
    final heroHeight = (screenH * 0.34).clamp(210.0, 296.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Concept 2: Warm Peach Cloud Welcome Hero with real 3D 甜甜 & 暖暖
                    _CompanionWelcomeHero(height: heroHeight),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isLogin ? '欢迎回来' : '创建 Bingo 账号',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                                color: HomePalette.ink,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _modeSelector(),
                            const SizedBox(height: 22),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber
                              ],
                              style: const TextStyle(
                                color: HomePalette.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: _pillDecoration(
                                hintText: '请输入手机号',
                                prefixIcon: SizedBox(
                                  width: 74,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(width: 8),
                                      const Text(
                                        '+86',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: HomePalette.ink,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        width: 1,
                                        height: 20,
                                        color: const Color(0xFFE0D4C6),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              validator: (value) {
                                final phone = value?.trim() ?? '';
                                if (!RegExp(r'^\+?[0-9]{6,20}$')
                                    .hasMatch(phone)) {
                                  return '请输入有效手机号';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: isLogin
                                  ? const [AutofillHints.password]
                                  : const [AutofillHints.newPassword],
                              onFieldSubmitted: (_) => _submit(),
                              style: const TextStyle(
                                color: HomePalette.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: _pillDecoration(
                                hintText: '请输入密码',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: HomePalette.muted,
                                    size: 20,
                                  ),
                                ),
                              ),
                              validator: (value) => (value?.length ?? 0) < 8
                                  ? '密码至少需要 8 位'
                                  : null,
                            ),
                            if (isLogin)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    final gateway = widget.gateway;
                                    if (gateway is AccountGateway) {
                                      Navigator.of(context).push<void>(
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  PasswordRecoveryPage(
                                                      gateway: gateway
                                                          as AccountGateway)));
                                    }
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: HomePalette.muted,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 6),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: const Text('忘记密码？'),
                                ),
                              )
                            else
                              const SizedBox(height: 22),
                            if (_error case final error?) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  error,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.error,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: HomePalette.action,
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x281E1C1A),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                  minimumSize: const Size.fromHeight(54),
                                ),
                                onPressed: _submitting ? null : _submit,
                                child: _submitting
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            isLogin ? '登录' : '注册并继续',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 19,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _agreement(),
                          ],
                        ),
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

  Widget _modeSelector() => Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE7DCCF),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            for (final (mode, label) in [
              (_AuthMode.login, '登录'),
              (_AuthMode.register, '注册'),
            ])
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _submitting
                      ? null
                      : () => setState(() {
                            _mode = mode;
                            _error = null;
                          }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _mode == mode
                          ? const Color(0xFFFFFCF8)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: _mode == mode
                          ? const [
                              BoxShadow(
                                color: Color(0x1678563C),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            _mode == mode ? FontWeight.w700 : FontWeight.w500,
                        color: _mode == mode
                            ? HomePalette.ink
                            : HomePalette.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _agreement() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 32,
                child: Checkbox(
                  value: _agreed,
                  activeColor: HomePalette.accent,
                  side: const BorderSide(color: Color(0xFFB6A89C), width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  onChanged: (value) =>
                      setState(() => _agreed = value ?? false),
                ),
              ),
              const Text(
                '我已阅读并同意',
                style: TextStyle(fontSize: 12.5, color: HomePalette.heroSubInk),
              ),
              _agreementLink('《用户协议》'),
              const Text(
                '和',
                style: TextStyle(fontSize: 12.5, color: HomePalette.heroSubInk),
              ),
              _agreementLink('《隐私政策》'),
            ],
          ),
        ),
      );

  Widget _agreementLink(String label) => InkWell(
        onTap: label == '《用户协议》'
            ? () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const UserAgreementPage()))
            : () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const PrivacyPolicyPage())),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: BingoPalette.primaryText,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      );
}

/// Concept 2 upper welcome banner: sunlit organic peach cloud + real 3D 甜甜 & 暖暖
/// + scalloped cream bottom wave + coral "Bingo" speech-bubble brand badge.
class _CompanionWelcomeHero extends StatelessWidget {
  const _CompanionWelcomeHero({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final standeeH = (h * 0.82).clamp(160.0, 246.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Organic multi-puff sunlit peach cloud
              Positioned.fill(
                child: CustomPaint(painter: _WelcomeCloudPainter()),
              ),
              // Real 3D 暖暖 (right)
              Positioned(
                right: w * 0.01,
                bottom: h * 0.06,
                height: standeeH * 1.02,
                width: w * 0.56,
                child: IgnorePointer(
                  child: Image.asset(
                    'assets/avatars_square/boyfriend.webp',
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    cacheWidth: 520,
                  ),
                ),
              ),
              // Real 3D 甜甜 + little orange cat (left-front, lifted so kitten face shows cleanly!)
              Positioned(
                left: 0,
                bottom: h * 0.06,
                height: standeeH,
                width: w * 0.58,
                child: IgnorePointer(
                  child: Image.asset(
                    'assets/avatars_square/girlfriend.webp',
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    cacheWidth: 520,
                  ),
                ),
              ),
              // Scalloped warm cream wave covering bottom edge smoothly
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                height: h * 0.18,
                child: const IgnorePointer(
                  child: CustomPaint(painter: _BottomCreamWavePainter()),
                ),
              ),
              // Top-left coral speech-bubble "Bingo" badge + 3 sparks
              Positioned(
                left: 20,
                top: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomPaint(
                      painter: _SpeechBadgePainter(),
                      child: const Padding(
                        padding: EdgeInsets.fromLTRB(16, 7, 16, 12),
                        child: Text(
                          'Bingo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Transform.translate(
                      offset: const Offset(0, -4),
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: CustomPaint(painter: _AuthSparksPainter()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WelcomeCloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cloud = Path()
      ..addOval(Rect.fromLTWH(-w * 0.08, h * 0.24, w * 0.56, h * 0.72))
      ..addOval(Rect.fromLTWH(w * 0.18, h * 0.09, w * 0.64, h * 0.84))
      ..addOval(Rect.fromLTWH(w * 0.52, h * 0.19, w * 0.56, h * 0.76))
      ..addRect(Rect.fromLTWH(0, h * 0.52, w, h * 0.48));
    canvas.drawPath(
      cloud,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFEE7D7), Color(0xFFFAD2B7), Color(0xFFF5C1A0)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _WelcomeCloudPainter oldDelegate) => false;
}

class _BottomCreamWavePainter extends CustomPainter {
  const _BottomCreamWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h * 0.46)
      ..quadraticBezierTo(w * 0.25, h * 0.02, w * 0.50, h * 0.42)
      ..quadraticBezierTo(w * 0.76, h * 0.00, w, h * 0.44)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, Paint()..color = HomePalette.canvas);
  }

  @override
  bool shouldRepaint(covariant _BottomCreamWavePainter oldDelegate) => false;
}

class _SpeechBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bodyH = size.height - 6;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, bodyH),
      Radius.circular(bodyH / 2),
    );
    final paint = Paint()..color = HomePalette.accent;
    canvas.drawRRect(rrect, paint);
    final tail = Path()
      ..moveTo(size.width - 24, bodyH - 2)
      ..lineTo(size.width - 11, size.height)
      ..lineTo(size.width - 12, bodyH - 7)
      ..close();
    canvas.drawPath(tail, paint);
  }

  @override
  bool shouldRepaint(covariant _SpeechBadgePainter oldDelegate) => false;
}

class _AuthSparksPainter extends CustomPainter {
  const _AuthSparksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = HomePalette.accent
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(2, 9), const Offset(5.5, 1.5), paint);
    canvas.drawLine(const Offset(7.5, 12.5), const Offset(16, 6.5), paint);
    canvas.drawLine(const Offset(9.5, 18), const Offset(18, 17), paint);
  }

  @override
  bool shouldRepaint(covariant _AuthSparksPainter oldDelegate) => false;
}
