import 'dart:async';

import 'package:flutter/services.dart';

class AppLinkService {
  const AppLinkService();

  static const MethodChannel _methodChannel = MethodChannel(
    'tierloom/app_links',
  );
  static const EventChannel _eventChannel = EventChannel(
    'tierloom/app_links/events',
  );

  Future<Uri?> initialUri() async {
    final raw = await _methodChannel.invokeMethod<String>('getInitialLink');
    return _parse(raw);
  }

  Stream<Uri> get uriStream => _eventChannel
      .receiveBroadcastStream()
      .where((event) => event is String)
      .map((event) => _parse(event as String))
      .where((uri) => uri != null)
      .cast<Uri>();

  Uri? _parse(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return Uri.tryParse(value.trim());
  }
}
