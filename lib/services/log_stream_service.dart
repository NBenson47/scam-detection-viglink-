import 'package:flutter/services.dart';

class LogStreamService {

  static const EventChannel _channel =
      EventChannel(
    'shieldiq/log_stream',
  );

  // ===================================
  // SINGLE SHARED STREAM
  // ===================================
  static final Stream<
      List<Map<String, dynamic>>> _logsStream =
      _channel
          .receiveBroadcastStream()
          .map((event) {

    final list =
        List<dynamic>.from(event);

    return list
        .map<Map<String, dynamic>>(
          (item) =>
              Map<String, dynamic>.from(
            item,
          ),
        )
        .toList();
  }).asBroadcastStream();

  // ===================================
  // GET STREAM
  // ===================================
  static Stream<
      List<Map<String, dynamic>>>
      getLogs() {

    return _logsStream;
  }
}