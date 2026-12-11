import 'package:bingo/features/chat/presentation/widgets/reply_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui' as ui;
import 'package:bingo/features/chat/models/chat_message.dart';
import 'package:bingo/features/chat/presentation/widgets/message_bubble.dart';
import 'package:bingo/shared/widgets/assistant_avatar.dart';
import 'package:bingo/core/appearance/chat_appearance.dart';

class _PhotoCompleter extends ImageStreamCompleter {
  void fail() =>
      reportError(exception: StateError('image unavailable'), silent: true);
  void succeed(ui.Image image) => setImage(ImageInfo(image: image));
}

class _PhotoProvider extends ImageProvider<_PhotoProvider> {
  final loads = <_PhotoCompleter>[];
  @override
  Future<_PhotoProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(
      _PhotoProvider key, ImageDecoderCallback decode) {
    final completer = _PhotoCompleter();
    loads.add(completer);
    return completer;
  }
}

void main() {
  test('known legacy image CDN resolves without changing reply text', () {
    const original = 'https://img95.699pic.com/photo/50071/3462.jpg_wh860.jpg';
    expect(replyImageDisplayUrl(original),
        'https://assets.699pic.com/public/img95/photo/50071/3462.jpg_wh860.jpg');
    expect(splitReplyImages(original).single.value, original);
    const unrelated = 'https://example.com/photo/a.jpg';
    expect(replyImageDisplayUrl(unrelated), unrelated);
    const spoof = 'https://img95.699pic.com.example.com/photo/a.jpg';
    expect(replyImageDisplayUrl(spoof), spoof);
  });
  test('image links split in order, ordinary web links remain text', () {
    final parts = splitReplyImages(
        '先去故宫。https://images.example.com/palace.jpg?size=large\n'
        '再去天坛。![天坛](https://images.example.com/photo?id=2)\n'
        '预约看 https://example.com/tickets。');
    expect(parts.map((p) => p.isImage), [false, true, false, true, false]);
    expect(parts[1].value, 'https://images.example.com/palace.jpg?size=large');
    expect(parts[3].value, 'https://images.example.com/photo?id=2');
    expect(parts.last.value, contains('https://example.com/tickets'));
    expect(parts.any((p) => p.value.contains('![天坛]')), isFalse);
  });

  test('thumbnail query and punctuation are preserved correctly', () {
    expect(
        splitReplyImages('https://img1.baidu.com/it/u=1,2&fm=253')
            .single
            .isImage,
        isTrue);
    expect(
        splitReplyImages('https://img1.baidu.com/it?u=1,2&fm=253')
            .single
            .isImage,
        isTrue);
    final parts =
        splitReplyImages('https://tse1.mm.bing.net/th?id=OIP.abc&pid=Api');
    // Bing thumbnails can also be served by bing.net.
    expect(parts.single.isImage, isTrue);
    final punctuation = splitReplyImages('看这张 https://a.test/a.webp。继续聊');
    expect(punctuation[1].value, 'https://a.test/a.webp');
    expect(punctuation.last.value, '。继续聊');
  });

  test('web pages, incomplete links and credentials never become images', () {
    for (final text in [
      'https://example.com/guide',
      'https://example.com/a.jp',
      'https://user:secret@example.com/a.jpg',
    ]) {
      expect(splitReplyImages(text).single.isImage, isFalse);
    }
  });

  testWidgets('image has no caption, follows text, and uses no app credentials',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 230,
                child: ReplyImages(
                    parts: splitReplyImages(
                        '第一天 https://example.com/palace.jpg 第二天'),
                    textBuilder: (text) => Text(text))))));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).headers, isNull);
    expect(find.text('第一天'), findsOneWidget);
    expect(find.text('第二天'), findsOneWidget);
    expect(find.textContaining('DDGS'), findsNothing);
    expect(tester.getTopLeft(find.text('第一天')).dy,
        lessThan(tester.getTopLeft(find.byType(Image)).dy));
    await tester.pumpAndSettle();
    expect(find.text('https://example.com/palace.jpg'), findsNothing);
    expect(find.text('轻点重新加载'), findsOneWidget);
    await tester.tap(find.byTooltip('重新加载图片'));
    await tester.pumpAndSettle();
    expect(find.text('轻点重新加载'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'B photo retry preserves portrait size and switches loading to the complete photo',
      (tester) async {
    final provider = _PhotoProvider();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Align(
                alignment: Alignment.topLeft,
                child: ChatPhoto(
                    imageProvider: provider,
                    cacheKey:
                        'https://test.local/portrait.jpg?w=300&h=400')))));
    final frame = find.byKey(const ValueKey('chat-photo-frame'));
    final before = tester.getSize(frame);
    expect(before.width, closeTo(219, .1));
    expect(before.height, closeTo(292, .1));
    provider.loads.single.fail();
    await tester.pumpAndSettle();
    expect(find.byTooltip('重新加载图片'), findsOneWidget);
    await tester.tap(find.byTooltip('重新加载图片'));
    await tester.pump();
    expect(find.text('正在重新加载…'), findsOneWidget);
    expect(tester.getSize(frame), before);
    expect(provider.loads.length, 2);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
        const Rect.fromLTWH(0, 0, 300, 400), Paint()..color = Colors.orange);
    final picture = recorder.endRecording();
    final image = await tester.runAsync(() => picture.toImage(300, 400));
    picture.dispose();
    provider.loads.last.succeed(image!);
    await tester.pumpAndSettle();
    expect(find.text('轻点重新加载'), findsNothing);
    expect(find.text('正在重新加载…'), findsNothing);
    expect(tester.getSize(frame), before);
    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await provider.evict();
  });

  testWidgets(
      'B mixed reply gives each text/photo an avatar and fourteen pixel gaps',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
      child: MessageBubble(
          message: ChatMessage(
              id: 'mixed',
              role: ChatRole.assistant,
              content: '先看看 https://example.com/photo.jpg 然后聊聊'),
          assistantRole: '女朋友'),
    ))));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantAvatar), findsNWidgets(3));
    final frame = find.byKey(const ValueKey('chat-photo-frame'));
    expect(
        tester.getTopLeft(frame).dy -
            tester.getBottomLeft(find.byType(BubbleSurface).first).dy,
        closeTo(14, .1));
    expect(
        tester.getTopLeft(find.byType(BubbleSurface).last).dy -
            tester.getBottomLeft(frame).dy,
        closeTo(14, .1));
    expect(tester.takeException(), isNull);
  });
  testWidgets('private image keeps authorization and the B retry UI',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MessageBubble(
                message: const ChatMessage(
                    id: 'private-image',
                    role: ChatRole.user,
                    content: '[图片]',
                    imageId: 'photo'),
                assistantRole: '女朋友',
                imageUrlBuilder: (id) => 'https://api.example.test/images/$id',
                imageAccessToken: 'test-token'))));
    final provider =
        tester.widget<Image>(find.byType(Image)).image as NetworkImage;
    expect(provider.headers, {'Authorization': 'Bearer test-token'});
    await tester.pumpAndSettle();
    expect(find.text('[图片]'), findsNothing);
    expect(find.byTooltip('重新加载图片'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
