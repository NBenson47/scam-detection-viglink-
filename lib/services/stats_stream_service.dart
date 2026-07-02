import 'package:flutter/services.dart';

class StatsStreamService {
  static const EventChannel _channel =
      EventChannel('shieldiq/stats');

  static Stream<Map<String, dynamic>> getStats() {
    return _channel
        .receiveBroadcastStream()
        .map<Map<String, dynamic>>((event) {

      if (event == null) {
        return {
          "total": 0,
          "highRisk": 0,
          "avgRisk": 0.0,
        };
      }

      return Map<String, dynamic>.from(event);

    }).handleError((error) {
      print("Stats stream error: $error");
    });
  }
}