import 'package:flutter/material.dart';

import 'discover_colors.dart';

/// Converts a Tiptap JSON document (or plain [fallbackText]) into a flat list
/// of [InlineSpan]s suitable for use inside a [RichText] widget.
List<InlineSpan> tiptapSpans(
  Map<String, Object?>? content,
  String fallbackText,
  TextStyle baseStyle,
  DiscoverColors colors,
) {
  if (content == null) {
    return textWithHashtags(fallbackText, baseStyle, colors);
  }

  final blocks = content['content'];
  if (blocks is! List) {
    return textWithHashtags(fallbackText, baseStyle, colors);
  }

  final spans = <InlineSpan>[];
  for (final block in blocks) {
    if (block is! Map) continue;
    if (spans.isNotEmpty) spans.add(const TextSpan(text: '\n'));
    spans.addAll(_blockSpans(block, baseStyle, colors));
  }

  return spans.isEmpty
      ? textWithHashtags(fallbackText, baseStyle, colors)
      : spans;
}

List<InlineSpan> _blockSpans(
  Map block,
  TextStyle baseStyle,
  DiscoverColors colors, {
  int orderedStart = 1,
}) {
  final type = block['type'] as String? ?? 'paragraph';

  if (type == 'bulletList' || type == 'orderedList') {
    final items = block['content'];
    if (items is! List) return const [];

    final spans = <InlineSpan>[];
    var number = orderedStart;
    for (final item in items) {
      if (item is! Map) continue;
      if (spans.isNotEmpty) spans.add(const TextSpan(text: '\n'));
      final prefix = type == 'orderedList' ? '${number++}. ' : '• ';
      spans.add(TextSpan(text: prefix, style: baseStyle));
      spans.addAll(_inlineSpans(item['content'], baseStyle, colors));
    }
    return spans;
  }

  final blockStyle = _blockStyle(type, baseStyle, colors);
  final spans = _inlineSpans(block['content'], blockStyle, colors);

  if (type == 'heading') {
    return [...spans, const TextSpan(text: '\n')];
  }
  return spans;
}

List<InlineSpan> _inlineSpans(
  Object? nodes,
  TextStyle style,
  DiscoverColors colors,
) {
  if (nodes is! List) return const [];

  final spans = <InlineSpan>[];
  for (final node in nodes) {
    if (node is! Map) continue;
    final type = node['type'] as String?;

    if (type == 'hardBreak') {
      spans.add(const TextSpan(text: '\n'));
      continue;
    }

    if (type == 'text') {
      final text = node['text'] as String? ?? '';
      spans.addAll(
        textWithHashtags(text, _markStyle(node, style, colors), colors),
      );
      continue;
    }

    if (type == 'bulletList' || type == 'orderedList') {
      spans.addAll(_blockSpans(node, style, colors));
      continue;
    }

    if (type == 'paragraph' || type == 'listItem') {
      if (spans.isNotEmpty && type == 'paragraph') {
        spans.add(const TextSpan(text: '\n'));
      }
      spans.addAll(_inlineSpans(node['content'], style, colors));
      continue;
    }

    spans.addAll(
      _inlineSpans(
        node['content'],
        _blockStyle(type ?? '', style, colors),
        colors,
      ),
    );
  }

  return spans;
}

TextStyle _blockStyle(String type, TextStyle baseStyle, DiscoverColors colors) {
  switch (type) {
    case 'heading':
      return baseStyle.copyWith(
        color: colors.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: baseStyle.fontSize! + 2,
      );
    case 'blockquote':
      return baseStyle.copyWith(
        color: colors.textMuted,
        fontStyle: FontStyle.italic,
      );
    case 'codeBlock':
      return baseStyle.copyWith(
        fontFamily: 'monospace',
        fontSize: baseStyle.fontSize! - 1,
      );
    default:
      return baseStyle;
  }
}

TextStyle _markStyle(Map node, TextStyle style, DiscoverColors colors) {
  final marks = node['marks'];
  if (marks is! List) return style;

  var nextStyle = style;
  for (final mark in marks) {
    if (mark is! Map) continue;
    switch (mark['type']) {
      case 'bold':
        nextStyle = nextStyle.copyWith(fontWeight: FontWeight.w700);
      case 'italic':
        nextStyle = nextStyle.copyWith(fontStyle: FontStyle.italic);
      case 'strike':
        nextStyle = nextStyle.copyWith(decoration: TextDecoration.lineThrough);
      case 'underline':
        nextStyle = nextStyle.copyWith(decoration: TextDecoration.underline);
      case 'code':
        nextStyle = nextStyle.copyWith(
          fontFamily: 'monospace',
          backgroundColor: colors.border,
        );
      case 'link':
        nextStyle = nextStyle.copyWith(
          color: colors.accent,
          decoration: TextDecoration.underline,
        );
    }
  }

  return nextStyle;
}

/// Renders plain text and highlights `#hashtag` tokens with [DiscoverColors.accent].
List<InlineSpan> textWithHashtags(
  String text,
  TextStyle style,
  DiscoverColors colors,
) {
  final spans = <InlineSpan>[];
  final regex = RegExp(r'#[A-Za-z0-9_]+');
  var cursor = 0;

  for (final match in regex.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(text: text.substring(cursor, match.start), style: style),
      );
    }
    spans.add(
      TextSpan(
        text: match.group(0),
        style: style.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    cursor = match.end;
  }

  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor), style: style));
  }

  return spans;
}
