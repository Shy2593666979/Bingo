/// Whether a message has speech after skipping media and web addresses.
bool hasSpokenText(String text) {
  final image =
      RegExp(r'!\[[^\]\n]*\]\(https?://[^\s<>]*?\)', caseSensitive: false);
  final link =
      RegExp(r'\[([^\]\n]+)\]\(https?://[^\s<>]*?\)', caseSensitive: false);
  final url = RegExp(r'''(?:https?://|www\.)[^\s<>“”‘’，。！？；、\]\)"']*''',
      caseSensitive: false);
  text = text
      .replaceAll(image, ' ')
      .replaceAllMapped(link, (match) => match[1]!)
      .replaceAll(url, ' ')
      .replaceAll(RegExp(r'[\s，。！？、；：,.!?;:()\[\]<>…“”‘’\-]+'), '');
  return text.isNotEmpty;
}
