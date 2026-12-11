import 'dart:math' as math;
import 'package:flutter/material.dart';

class ReplyPart {
  const ReplyPart(this.value, {this.isImage = false});
  final String value;
  final bool isImage;
}

String replyImageDisplayUrl(String url) {
  final uri = Uri.tryParse(url);
  // This publisher's old image host rejects requests, while its current public
  // CDN serves the same path. Keep stored/model text intact; normalize display only.
  if (uri != null &&
      uri.userInfo.isEmpty &&
      uri.host == 'img95.699pic.com' &&
      uri.path.startsWith('/photo/')) {
    return uri
        .replace(
            scheme: 'https',
            host: 'assets.699pic.com',
            port: 443,
            path: '/public/img95${uri.path}')
        .toString();
  }
  return url;
}

/// Only image links become media. Ordinary web links remain unchanged.
List<ReplyPart> splitReplyImages(String content) {
  final pattern = RegExp(
    r'!\[[^\]\n]*\]\((https?://[^\s<>]+?)\)|https?://[^\s<>“”「」，。！？；、]+',
    caseSensitive: false,
  );
  final parts = <ReplyPart>[];
  var start = 0;
  for (final match in pattern.allMatches(content)) {
    final markdown = match.group(1);
    var url = markdown ?? match.group(0)!;
    url = url.replaceFirst(RegExp(r'[，。！？；、）)\]}>.,!;]+$'), '');
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || uri.userInfo.isNotEmpty) continue;
    final imagePath =
        RegExp(r'\.(?:png|jpe?g|webp|gif|avif|bmp)$', caseSensitive: false)
            .hasMatch(uri.path);
    final bingThumbnail = (uri.host == 'bing.com' ||
            uri.host.endsWith('.bing.com') ||
            uri.host == 'bing.net' ||
            uri.host.endsWith('.bing.net')) &&
        uri.path == '/th' &&
        uri.queryParameters.containsKey('id');
    final baiduThumbnail = RegExp(r'^img\d+\.baidu\.com$').hasMatch(uri.host) &&
        ((uri.path == '/it' && uri.queryParameters.containsKey('u')) ||
            RegExp(r'^/it/u=\d+,\d+(?:&|$)').hasMatch(uri.path));
    if (markdown == null && !imagePath && !bingThumbnail && !baiduThumbnail) {
      continue;
    }
    final before = content.substring(start, match.start).trim();
    if (before.isNotEmpty) parts.add(ReplyPart(before));
    parts.add(ReplyPart(url, isImage: true));
    start = markdown != null ? match.end : match.start + url.length;
  }
  if (start == 0) return [ReplyPart(content)];
  final tail = content.substring(start).trim();
  if (tail.isNotEmpty) parts.add(ReplyPart(tail));
  return parts;
}

class ReplyImages extends StatelessWidget {
  const ReplyImages(
      {required this.parts, required this.textBuilder, super.key});
  final List<ReplyPart> parts;
  final Widget Function(String) textBuilder;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            if (parts[i].isImage)
              ChatPhoto(
                key: ValueKey('$i:${parts[i].value}'),
                cacheKey: replyImageDisplayUrl(parts[i].value),
                imageProvider:
                    NetworkImage(replyImageDisplayUrl(parts[i].value)),
              )
            else
              textBuilder(parts[i].value),
          ],
        ],
      );
}

/// The shared B-style photo: natural dimensions, stable retry frame and no bubble.
class ChatPhoto extends StatefulWidget {
  const ChatPhoto(
      {required this.imageProvider, required this.cacheKey, super.key});
  final ImageProvider imageProvider;
  final String cacheKey;
  @override
  State<ChatPhoto> createState() => _ChatPhotoState();
}

class _ChatPhotoState extends State<ChatPhoto>
    with SingleTickerProviderStateMixin {
  static final _sizes = <String, Size>{};
  late final AnimationController _rotation = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1150));
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Size? _naturalSize;
  bool _loaded = false, _failed = false;
  int _generation = 0, _attempt = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream == null) _listen();
  }

  @override
  void didUpdateWidget(covariant ChatPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cacheKey != widget.cacheKey ||
        oldWidget.imageProvider != widget.imageProvider) {
      _naturalSize = null;
      _attempt = 0;
      _listen();
    }
  }

  void _detach() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  void _listen() {
    _detach();
    final generation = ++_generation;
    _naturalSize ??= _sizes[widget.cacheKey];
    final uri = Uri.tryParse(widget.cacheKey);
    final width = double.tryParse(uri?.queryParameters['w'] ?? '');
    final height = double.tryParse(uri?.queryParameters['h'] ?? '');
    if (_naturalSize == null &&
        width != null &&
        height != null &&
        width > 0 &&
        height > 0 &&
        width.isFinite &&
        height.isFinite) {
      _naturalSize = Size(width, height);
    }
    _loaded = false;
    _failed = false;
    _rotation.repeat();
    _stream =
        widget.imageProvider.resolve(createLocalImageConfiguration(context));
    _listener = ImageStreamListener((info, synchronous) {
      final size =
          Size(info.image.width.toDouble(), info.image.height.toDouble());
      info.dispose();
      if (!mounted || generation != _generation) return;
      void update() {
        _naturalSize = size;
        if (_sizes.length >= 100) _sizes.remove(_sizes.keys.first);
        _sizes[widget.cacheKey] = size;
        _loaded = true;
        _failed = false;
      }

      _rotation.stop();
      if (synchronous) {
        update();
      } else {
        setState(update);
      }
    }, onError: (Object error, StackTrace? stack) {
      if (!mounted || generation != _generation) return;
      _rotation.reset();
      setState(() {
        _loaded = false;
        _failed = true;
      });
    });
    _stream!.addListener(_listener!);
  }

  Future<void> _retry() async {
    if (!_failed) return;
    final generation = ++_generation;
    _detach();
    setState(() {
      _failed = false;
      _loaded = false;
      _attempt++;
    });
    _rotation.repeat();
    await widget.imageProvider.evict();
    if (!mounted || generation != _generation) return;
    setState(_listen);
  }

  @override
  void dispose() {
    _generation++;
    _detach();
    _rotation.dispose();
    super.dispose();
  }

  void _open() => showDialog<void>(
      context: context,
      builder: (_) => Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(18),
            child: InteractiveViewer(
                child: Image(
                    image: widget.imageProvider,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_outlined,
                            color: Colors.white70)))),
          ));

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final natural = _naturalSize ?? const Size(4, 3);
        final ratio = natural.width / natural.height;
        final maxWidth = math.min(246.0, constraints.maxWidth);
        final width = math.min(maxWidth, 292 * ratio);
        final height = width / ratio;
        return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              key: const ValueKey('chat-photo-frame'),
              width: width,
              height: height,
              child: Stack(fit: StackFit.expand, children: [
                GestureDetector(
                    onTap: _loaded ? _open : null,
                    child: Image(
                      key: ValueKey('${widget.cacheKey}:$_attempt'),
                      image: widget.imageProvider,
                      fit: BoxFit.contain,
                      gaplessPlayback: false,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    )),
                if (!_loaded) ...[
                  const CustomPaint(painter: _PhotoPlaceholderPainter()),
                  Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Tooltip(
                        message: _failed ? '重新加载图片' : '图片加载中',
                        child: Semantics(
                          button: _failed,
                          label: _failed ? '重新加载图片' : '图片加载中',
                          child: DecoratedBox(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xF2FFFCF5),
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(0x107C5B33),
                                      blurRadius: 9,
                                      offset: Offset(0, 2))
                                ],
                              ),
                              child: Material(
                                  type: MaterialType.transparency,
                                  child: InkResponse(
                                    onTap: _failed ? _retry : null,
                                    customBorder: const CircleBorder(),
                                    containedInkWell: true,
                                    child: SizedBox.square(
                                      dimension: 51,
                                      child: Center(
                                          child: RotationTransition(
                                        turns: _rotation,
                                        child: CustomPaint(
                                            size: const Size(24, 24),
                                            painter: _RefreshPainter(
                                                loading: !_failed)),
                                      )),
                                    ),
                                  ))),
                        )),
                    const SizedBox(height: 12),
                    Text(
                        _failed
                            ? '轻点重新加载'
                            : _attempt > 0
                                ? '正在重新加载…'
                                : '图片加载中…',
                        style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFFA18C75),
                            height: 1.4,
                            letterSpacing: .4)),
                  ])),
                ],
              ]),
            ));
      });
}

class _RefreshPainter extends CustomPainter {
  const _RefreshPainter({required this.loading});
  final bool loading;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = Color(loading ? 0xFFB18B65 : 0xFF9E6F4A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (loading) {
      canvas.drawArc(const Rect.fromLTWH(4, 4, 16, 16), -math.pi / 2,
          math.pi * 1.5, false, paint);
    } else {
      canvas.drawPath(
          Path()
            ..moveTo(20, 4.2)
            ..lineTo(20, 9.2)
            ..lineTo(15, 9.2),
          paint);
      canvas.drawPath(
          Path()
            ..moveTo(19.25, 14)
            ..arcToPoint(const Offset(17.15, 6.35),
                radius: const Radius.circular(8), largeArc: true)
            ..lineTo(20, 9.2),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RefreshPainter oldDelegate) =>
      loading != oldDelegate.loading;
}

class _PhotoPlaceholderPainter extends CustomPainter {
  const _PhotoPlaceholderPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
        bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF3EBDF), Color(0xFFE7DDCF)],
          ).createShader(bounds));
    final line = Paint()
      ..color = const Color(0x47C6B5A0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(Offset(size.width * .73, size.height * .24),
        math.min(size.width, size.height) * .086, line);
    Offset point(double x, double y) =>
        Offset(x / 246 * size.width, y / 185 * size.height);
    for (final points in [
      [
        point(-18, 164),
        point(63, 80),
        point(118, 137),
        point(158, 98),
        point(269, 201)
      ],
      [point(13, 185), point(96, 100), point(183, 189)],
      [point(151, 185), point(200, 132), point(270, 192)],
    ]) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoPlaceholderPainter oldDelegate) => false;
}
