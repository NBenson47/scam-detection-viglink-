import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/log_stream_service.dart';
import '../models/scam_log.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const MethodChannel _channel = MethodChannel('shieldiq/native');

  static const EventChannel _statsChannel = EventChannel('shieldiq/stats');

  bool isMonitoring = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  // ============================
  // LOAD STATE
  // ============================
  Future<void> _loadState() async {
    final state = await _channel.invokeMethod('getMonitoringState');

    if (!mounted) return;

    setState(() {
      isMonitoring = state;
    });
  }

  // ============================
  // START
  // ============================
  Future<void> start() async {
    await _channel.invokeMethod('startMonitoring');

    if (!mounted) return;

    setState(() {
      isMonitoring = true;
    });
  }

  // ============================
  // STOP
  // ============================
  Future<void> stop() async {
    await _channel.invokeMethod('stopMonitoring');

    if (!mounted) return;

    setState(() {
      isMonitoring = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,

      appBar: AppBar(
        centerTitle: false,
        elevation: 0,
        title: const Text(
          "ShieldIQ Dashboard",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: () async {
          await _loadState();
        },

        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            // ===================
            // STATUS
            // ===================
            _statusCard(),

            const SizedBox(height: 18),

            // ===================
            // CONTROLS
            // ===================
            _controlButtons(),

            const SizedBox(height: 28),

            // ===================
            // STATS
            // ===================
            _statsSection(),

            const SizedBox(height: 30),

            // ===================
            // LIVE LOGS
            // ===================
            Text(
              "Live Detection Feed",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            _liveLogs(),
          ],
        ),
      ),
    );
  }

  // ===================================
  // STATUS CARD
  // ===================================
  Widget _statusCard() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),

        gradient: LinearGradient(
          colors:
              isMonitoring
                  ? [Colors.green.shade700, Colors.green.shade400]
                  : [Colors.grey.shade800, Colors.grey.shade600],
        ),
      ),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),

              shape: BoxShape.circle,
            ),

            child: Icon(
              isMonitoring ? Icons.shield : Icons.shield_outlined,

              size: 34,
              color: Colors.white,
            ),
          ),

          const SizedBox(width: 18),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  isMonitoring ? "Protection Active" : "Protection Disabled",

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  isMonitoring
                      ? "Real-time scam protection is running"
                      : "Start ShieldIQ monitoring",

                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===================================
  // CONTROLS
  // ===================================
  Widget _controlButtons() {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: isMonitoring ? null : start,

            icon: const Icon(Icons.play_arrow),

            label: const Text("Start"),

            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: FilledButton.icon(
            onPressed: isMonitoring ? stop : null,

            icon: const Icon(Icons.stop),

            label: const Text("Stop"),

            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,

              minimumSize: const Size(double.infinity, 54),
            ),
          ),
        ),
      ],
    );
  }

  // ===================================
  // STATS
  // ===================================
  Widget _statsSection() {
    return StreamBuilder(
      stream: _statsChannel.receiveBroadcastStream(),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = Map<String, dynamic>.from(snapshot.data);

        final total = data["total"] ?? 0;

        final highRisk = data["highRisk"] ?? 0;

        final avgRisk = ((data["avgRisk"] ?? 0.0) * 100).toDouble();

        return Row(
          children: [
            _statCard("Scans", total.toString(), Colors.blue),

            const SizedBox(width: 12),

            _statCard("Threats", highRisk.toString(), Colors.red),

            const SizedBox(width: 12),

            _statCard(
              "Avg Risk",
              "${avgRisk.toStringAsFixed(0)}%",
              Colors.orange,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),

        decoration: BoxDecoration(
          color: color.withOpacity(0.08),

          borderRadius: BorderRadius.circular(22),
        ),

        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 8),

            Text(title),
          ],
        ),
      ),
    );
  }

  // ===================================
  // LIVE LOGS
  // ===================================
  Widget _liveLogs() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: LogStreamService.getLogs(),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final logs =
            snapshot.data!.map((e) => ScamLog.fromMap(e)).take(10).toList();

        if (logs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text("No detections yet")),
          );
        }

        return Column(
          children:
              logs.map((log) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),

                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _riskColor(log.risk),

                      child: Icon(Icons.security, color: Colors.white),
                    ),

                    title: Text(
                      log.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    subtitle: Text(log.source),

                    trailing: Text(
                      "${(log.risk * 100).toStringAsFixed(0)}%",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,

                        color: _riskColor(log.risk),
                      ),
                    ),
                  ),
                );
              }).toList(),
        );
      },
    );
  }

  Color _riskColor(double risk) {
    if (risk >= 0.8) {
      return Colors.red;
    }

    if (risk >= 0.5) {
      return Colors.orange;
    }

    return Colors.green;
  }
}
