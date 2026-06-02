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
    final type = block['type'] as String? ?? 'paragraph';
    final blockStyle = _blockStyle(type, baseStyle, colors);
    final prefix = type == 'bulletList' ? '• ' : '';

    if (spans.isNotEmpty) spans.add(const TextSpan(text: '\n'));
    if (prefix.isNotEmpty) spans.add(TextSpan(text: prefix, style: blockStyle));
    spans.addAll(_inlineSpans(block['content'], blockStyle, colors));

    if (type == 'heading') spans.add(const TextSpan(text: '\n'));
  }

  return spans.isEmpty
      ? textWithHashtags(fallbackText, baseStyle, colors)
      : spans;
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

    spans.addAll(_inlineSpans(node['content'], style, colors));
  }

  return spans;
}

TextStyle _blockStyle(
  String type,
  TextStyle baseStyle,
  DiscoverColors colors,
) {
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
