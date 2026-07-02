class ScamLog {
  final String text;
  final String source;
  final String time;
  final double risk;

  ScamLog({
    required this.text,
    required this.source,
    required this.time,
    required this.risk,
  });

  factory ScamLog.fromMap(Map<dynamic, dynamic> map) {
    return ScamLog(
      text: map['text'] ?? '',
      source: map['source'] ?? '',
      time: map['time'] ?? '',
      risk: (map['riskScore'] ?? 0).toDouble(),
    );
  }
}