import 'dart:convert';

import 'package:ai_compansion/domain/models/memory_entry.dart';

class ExtractedMemoryDraft {
  const ExtractedMemoryDraft({
    required this.kind,
    required this.content,
    required this.importance,
  });

  final MemoryKind kind;
  final String content;
  final double importance;
}

/// Parses model output into memory drafts. Accepts raw JSON array or fenced block.
List<ExtractedMemoryDraft> parseExtractionJson(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];

  final jsonText = _extractJsonPayload(trimmed);
  if (jsonText.isEmpty) return const [];

  final dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } catch (_) {
    return const [];
  }
  if (decoded is! List) return const [];

  final results = <ExtractedMemoryDraft>[];
  for (final item in decoded) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final kindRaw = map['kind'];
    final content = map['content'];
    final importanceRaw = map['importance'];
    if (kindRaw is! String || content is! String) continue;

    final kind = _parseKind(kindRaw);
    if (kind == null) continue;

    final contentTrimmed = content.trim();
    if (contentTrimmed.isEmpty) continue;

    final importance = switch (importanceRaw) {
      final num n => n.toDouble().clamp(0.0, 1.0),
      _ => 0.5,
    };

    results.add(
      ExtractedMemoryDraft(
        kind: kind,
        content: contentTrimmed,
        importance: importance,
      ),
    );
  }
  return results;
}

String _extractJsonPayload(String text) {
  if (text.startsWith('[')) return text;

  final fenceStart = text.indexOf('```');
  if (fenceStart == -1) return text;

  var body = text.substring(fenceStart + 3);
  if (body.startsWith('json')) {
    body = body.substring(4);
  }
  final fenceEnd = body.indexOf('```');
  if (fenceEnd != -1) {
    body = body.substring(0, fenceEnd);
  }
  return body.trim();
}

MemoryKind? _parseKind(String raw) {
  try {
    return MemoryKindCodec.fromWire(raw);
  } catch (_) {
    return null;
  }
}
