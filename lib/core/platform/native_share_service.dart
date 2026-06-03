import 'package:flutter/services.dart';

class NativeShareService {
  const NativeShareService();

  static const MethodChannel _channel = MethodChannel('tierloom/share');

  Future<void> shareText({required String text, String? subject}) async {
    await _channel.invokeMethod<void>('shareText', {
      'text': text,
      if (subject != null && subject.trim().isNotEmpty)
        'subject': subject.trim(),
    });
  }
}
