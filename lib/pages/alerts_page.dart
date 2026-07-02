import 'package:flutter/material.dart';
import '../services/log_stream_service.dart';
import '../models/scam_log.dart';

class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,

      appBar: AppBar(
        elevation: 0,
        title: const Text(
          "Threat Alerts",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.warning_amber_rounded, color: Colors.red),
          ),
        ],
      ),

      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: LogStreamService.getLogs(),

        builder: (context, snapshot) {
          // ==========================
          // LOADING
          // ==========================
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // ==========================
          // ERROR
          // ==========================
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 80,
                      color: Colors.red.shade400,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      "Failed to load alerts",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      snapshot.error.toString(),

                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          // ==========================
          // MAP LOGS
          // ==========================
          final logs =
              snapshot.data!
                  .map((e) => ScamLog.fromMap(e))
                  .where((log) => log.risk >= 0.8)
                  .toList();

          // ==========================
          // EMPTY
          // ==========================
          if (logs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(30),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    Icon(Icons.shield, size: 90, color: Colors.green.shade400),

                    const SizedBox(height: 18),

                    const Text(
                      "No High-Risk Threats",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      "ShieldIQ has not detected "
                      "any critical scam threats yet.",

                      textAlign: TextAlign.center,

                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            );
          }

          // ==========================
          // LIST
          // ==========================
          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 500));
            },

            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(16),

              itemCount: logs.length,

              itemBuilder: (context, index) {
                final log = logs[index];

                return _alertCard(context, log);
              },
            ),
          );
        },
      ),
    );
  }

  // ====================================
  // ALERT CARD
  // ====================================
  Widget _alertCard(BuildContext context, ScamLog log) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),

      onTap: () {
        _showDetails(context, log);
      },

      child: Container(
        margin: const EdgeInsets.only(bottom: 16),

        padding: const EdgeInsets.all(18),

        decoration: BoxDecoration(
          color: Colors.red.shade50,

          borderRadius: BorderRadius.circular(24),

          border: Border.all(color: Colors.red.shade100),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),

                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.15),

                    shape: BoxShape.circle,
                  ),

                  child: const Icon(Icons.warning_rounded, color: Colors.red),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        "HIGH RISK ALERT",
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        log.source,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),

                Text(
                  "${(log.risk * 100).toStringAsFixed(0)}%",
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Text(
              log.text,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(height: 1.5, color: Colors.black87),
            ),

            const SizedBox(height: 14),

            LinearProgressIndicator(
              value: log.risk,
              borderRadius: BorderRadius.circular(10),

              backgroundColor: Colors.red.shade100,

              valueColor: const AlwaysStoppedAnimation(Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  // ====================================
  // DETAILS MODAL
  // ====================================
  void _showDetails(BuildContext context, ScamLog log) {
    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),

      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(24),

          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  "Threat Details",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 20),

                Text("Source: ${log.source}"),

                const SizedBox(height: 10),

                Text(
                  "Risk Score: ${(log.risk * 100).toStringAsFixed(1)}%",
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  "Detected Message",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                Text(log.text, style: const TextStyle(height: 1.6)),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }
}
