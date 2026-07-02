import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/scam_log.dart';
import '../services/log_stream_service.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage>
    with SingleTickerProviderStateMixin {
  // =============================
  // CHANNEL
  // =============================
  static const MethodChannel _channel = MethodChannel('shieldiq/native');

  // =============================
  // CONTROLLERS
  // =============================
  final TextEditingController _searchController = TextEditingController();

  final ValueNotifier<RiskFilter> _riskFilter = ValueNotifier(RiskFilter.all);

  final ValueNotifier<String?> _searchQuery = ValueNotifier(null);

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  bool _isClearing = false;

  // =============================
  // INIT
  // =============================
  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _animationController.forward();

    _searchController.addListener(_onSearchChanged);
  }

  // =============================
  // SEARCH LISTENER
  // =============================
  void _onSearchChanged() {
    final value = _searchController.text.trim();

    _searchQuery.value = value.isEmpty ? null : value;
  }

  // =============================
  // DISPOSE
  // =============================
  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);

    _searchController.dispose();

    _riskFilter.dispose();
    _searchQuery.dispose();

    _animationController.dispose();

    super.dispose();
  }

  // =============================
  // CLEAR LOGS
  // =============================
  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          title: const Text("Clear Detection Logs"),

          content: const Text(
            "This will permanently "
            "delete all detection logs "
            "stored on this device.",
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text("Cancel"),
            ),

            FilledButton.icon(
              icon: const Icon(Icons.delete_forever),

              label: const Text("Clear"),

              style: FilledButton.styleFrom(backgroundColor: Colors.red),

              onPressed: () {
                Navigator.pop(context, true);
              },
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _isClearing = true;
    });

    try {
      await _channel.invokeMethod("clearLogs");

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Detection logs cleared")));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to clear logs: $e")));
    }

    if (!mounted) return;

    setState(() {
      _isClearing = false;
    });
  }

  // =============================
  // FILTER LOGS
  // =============================
  List<ScamLog> _applyFilters(List<ScamLog> logs) {
    return logs.where((log) {
      // Risk filter
      if (_riskFilter.value != RiskFilter.all) {
        final level = _getRiskLevel(log.risk);

        if (_riskFilter.value == RiskFilter.high && level != RiskLevel.high) {
          return false;
        }

        if (_riskFilter.value == RiskFilter.medium &&
            level != RiskLevel.medium) {
          return false;
        }

        if (_riskFilter.value == RiskFilter.low && level != RiskLevel.low) {
          return false;
        }
      }

      // Search
      final query = _searchQuery.value;

      if (query != null && query.isNotEmpty) {
        return log.text.toLowerCase().contains(query.toLowerCase()) ||
            log.source.toLowerCase().contains(query.toLowerCase());
      }

      return true;
    }).toList();
  }

  // =============================
  // RISK LEVEL
  // =============================
  RiskLevel _getRiskLevel(double risk) {
    if (risk >= 0.8) {
      return RiskLevel.high;
    }

    if (risk >= 0.5) {
      return RiskLevel.medium;
    }

    return RiskLevel.low;
  }

  // =============================
  // BUILD
  // =============================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),

      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,

        appBar: _buildAppBar(theme),

        body: Column(
          children: [
            // Filters
            _buildFilterBar(theme),

            // Logs stream
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: LogStreamService.getLogs(),

                builder: (context, snapshot) {
                  // =====================
                  // ERROR
                  // =====================
                  if (snapshot.hasError) {
                    return _buildErrorWidget(snapshot.error);
                  }

                  // =====================
                  // LOADING
                  // =====================
                  if (!snapshot.hasData) {
                    return _buildLoadingWidget();
                  }

                  // =====================
                  // MAP LOGS
                  // =====================
                  final logs =
                      snapshot.data!.map((e) => ScamLog.fromMap(e)).toList();

                  final filteredLogs = _applyFilters(logs);

                  // =====================
                  // EMPTY
                  // =====================
                  if (filteredLogs.isEmpty) {
                    return _buildEmptyWidget(logs.isEmpty);
                  }

                  // =====================
                  // LIST
                  // =====================
                  return FadeTransition(
                    opacity: _fadeAnimation,

                    child: RefreshIndicator(
                      onRefresh: () async {
                        setState(() {});

                        await Future.delayed(const Duration(milliseconds: 500));
                      },

                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),

                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),

                        itemCount: filteredLogs.length,

                        itemBuilder: (context, index) {
                          final log = filteredLogs[index];

                          return _buildLogCard(log, index, theme);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =============================
  // APP BAR
  // =============================
  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    return AppBar(
      elevation: 0,
      centerTitle: false,

      title: const Text(
        "Detection Logs",
        style: TextStyle(fontWeight: FontWeight.w700),
      ),

      actions: [
        IconButton(
          tooltip: "Information",
          icon: const Icon(Icons.info_outline),
          onPressed: _showInfoDialog,
        ),

        const SizedBox(width: 6),
      ],
    );
  }

  // =============================
  // FILTER BAR
  // =============================
  Widget _buildFilterBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: theme.cardColor,

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),

            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Column(
        children: [
          // =====================
          // HEADER ACTIONS
          // =====================
          Row(
            children: [
              Expanded(
                child: Text(
                  "Realtime Detection Records",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              FilledButton.icon(
                onPressed: _isClearing ? null : _clearLogs,

                icon:
                    _isClearing
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.delete_sweep_rounded),

                label: const Text("Clear"),

                style: FilledButton.styleFrom(backgroundColor: Colors.red),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // =====================
          // SEARCH
          // =====================
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,

              borderRadius: BorderRadius.circular(16),
            ),

            child: TextField(
              controller: _searchController,

              decoration: InputDecoration(
                hintText: "Search messages or source",

                border: InputBorder.none,

                prefixIcon: const Icon(Icons.search),

                suffixIcon: ValueListenableBuilder<String?>(
                  valueListenable: _searchQuery,

                  builder: (_, query, __) {
                    if (query == null || query.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    return IconButton(
                      icon: const Icon(Icons.clear),

                      onPressed: () {
                        _searchController.clear();

                        _searchQuery.value = null;
                      },
                    );
                  },
                ),

                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // =====================
          // FILTER CHIPS
          // =====================
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,

            child: Row(
              children:
                  RiskFilter.values.map((filter) {
                    final selected = _riskFilter.value == filter;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),

                      child: FilterChip(
                        selected: selected,

                        showCheckmark: false,

                        label: Text(filter.label),

                        onSelected: (_) {
                          _riskFilter.value = filter;

                          setState(() {});
                        },

                        selectedColor: _riskFilterColor(filter),
                      ),
                    );
                  }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // =============================
  // FILTER COLOR
  // =============================
  Color _riskFilterColor(RiskFilter filter) {
    switch (filter) {
      case RiskFilter.high:
        return Colors.red.shade600;

      case RiskFilter.medium:
        return Colors.orange.shade600;

      case RiskFilter.low:
        return Colors.green.shade600;

      case RiskFilter.all:
        return Theme.of(context).colorScheme.primary;
    }
  }

  // =============================
  // LOG CARD
  // =============================
  Widget _buildLogCard(ScamLog log, int index, ThemeData theme) {
    final riskLevel = _getRiskLevel(log.risk);

    final riskColor = _riskColor(log.risk);

    final riskLabel = _riskLabel(log.risk);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),

      curve: Curves.easeInOut,

      margin: const EdgeInsets.only(bottom: 14),

      child: Material(
        color: Colors.transparent,

        child: InkWell(
          borderRadius: BorderRadius.circular(22),

          onTap: () => _showLogDetails(log),

          child: Container(
            padding: const EdgeInsets.all(18),

            decoration: BoxDecoration(
              color: theme.cardColor,

              borderRadius: BorderRadius.circular(22),

              border: Border.all(color: riskColor.withOpacity(0.15)),

              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // =================
                // HEADER
                // =================
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),

                      decoration: BoxDecoration(
                        color: riskColor.withOpacity(0.10),

                        borderRadius: BorderRadius.circular(100),
                      ),

                      child: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Icon(
                            _riskIcon(riskLevel),
                            size: 16,
                            color: riskColor,
                          ),

                          const SizedBox(width: 6),

                          Text(
                            riskLabel,

                            style: TextStyle(
                              color: riskColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    Text(
                      _formatTime(log.time),

                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // =================
                // MESSAGE
                // =================
                Text(
                  log.text,

                  maxLines: 4,

                  overflow: TextOverflow.ellipsis,

                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,

                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 18),

                // =================
                // FOOTER
                // =================
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),

                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,

                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: Icon(
                        Icons.security_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Text(
                            log.source,

                            maxLines: 1,

                            overflow: TextOverflow.ellipsis,

                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 2),

                          Text(
                            "${(log.risk * 100).toStringAsFixed(1)}% Risk",

                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: Colors.grey.shade500,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =============================
  // LOG DETAILS SHEET
  // =============================
  void _showLogDetails(ScamLog log) {
    final riskColor = _riskColor(log.risk);

    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      backgroundColor: Colors.transparent,

      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(24),

          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,

            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),

          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Center(
                  child: Container(
                    width: 50,
                    height: 5,

                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,

                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  "Detection Details",

                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 24),

                _detailTile("Source", log.source, Icons.source),

                const SizedBox(height: 18),

                _detailTile(
                  "Risk Score",
                  "${(log.risk * 100).toStringAsFixed(1)}%",
                  Icons.warning_amber,
                  color: riskColor,
                ),

                const SizedBox(height: 18),

                Text(
                  "Detected Message",

                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(18),

                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 0, 0, 0),

                    borderRadius: BorderRadius.circular(18),
                  ),

                  child: Text(log.text, style: const TextStyle(height: 1.6)),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  // =============================
  // DETAIL TILE
  // =============================
  Widget _detailTile(
    String title,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),

          decoration: BoxDecoration(
            color: (color ?? Theme.of(context).colorScheme.primary).withOpacity(
              0.10,
            ),

            borderRadius: BorderRadius.circular(16),
          ),

          child: Icon(
            icon,
            color: color ?? Theme.of(context).colorScheme.primary,
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                title,

                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),

              const SizedBox(height: 3),

              Text(
                value,

                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =============================
  // LOADING
  // =============================
  Widget _buildLoadingWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          const SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(),
          ),

          const SizedBox(height: 18),

          Text(
            "Loading detection logs...",
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // =============================
  // ERROR
  // =============================
  Widget _buildErrorWidget(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(Icons.error_outline, size: 80, color: Colors.red.shade400),

            const SizedBox(height: 20),

            const Text(
              "Failed to load logs",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(
              error.toString(),
              textAlign: TextAlign.center,

              style: TextStyle(color: Colors.grey.shade600),
            ),

            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: () {
                setState(() {});
              },

              icon: const Icon(Icons.refresh),

              label: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }

  // =============================
  // EMPTY
  // =============================
  Widget _buildEmptyWidget(bool noData) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(
              noData ? Icons.inbox_outlined : Icons.search_off_rounded,

              size: 90,

              color: Colors.grey.shade400,
            ),

            const SizedBox(height: 18),

            Text(
              noData ? "No detection logs" : "No matching results",

              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(
              noData
                  ? "Detection records will appear here once monitoring starts."
                  : "Try adjusting your search or filters.",

              textAlign: TextAlign.center,

              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  // =============================
  // INFO DIALOG
  // =============================
  void _showInfoDialog() {
    showDialog(
      context: context,

      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),

          title: const Text("Detection Logs"),

          content: const Text(
            "Logs are generated in "
            "real-time from ShieldIQ "
            "threat detection systems. "
            "Each detection is analyzed "
            "using heuristics, machine "
            "learning, conversation "
            "analysis, URL intelligence, "
            "and contextual risk scoring.",
          ),

          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text("Got it"),
            ),
          ],
        );
      },
    );
  }

  // =============================
  // FORMAT TIME
  // =============================
  String _formatTime(String time) {
    try {
      final parsed = DateTime.parse(time);

      final diff = DateTime.now().difference(parsed);

      if (diff.inDays > 0) {
        return "${diff.inDays}d ago";
      }

      if (diff.inHours > 0) {
        return "${diff.inHours}h ago";
      }

      if (diff.inMinutes > 0) {
        return "${diff.inMinutes}m ago";
      }

      return "Just now";
    } catch (_) {
      return time;
    }
  }

  // =============================
  // RISK COLOR
  // =============================
  Color _riskColor(double risk) {
    if (risk >= 0.8) {
      return Colors.red.shade600;
    }

    if (risk >= 0.5) {
      return Colors.orange.shade600;
    }

    return Colors.green.shade600;
  }

  // =============================
  // RISK LABEL
  // =============================
  String _riskLabel(double risk) {
    if (risk >= 0.8) {
      return "HIGH";
    }

    if (risk >= 0.5) {
      return "MEDIUM";
    }

    return "LOW";
  }

  // =============================
  // RISK ICON
  // =============================
  IconData _riskIcon(RiskLevel level) {
    switch (level) {
      case RiskLevel.high:
        return Icons.warning_rounded;

      case RiskLevel.medium:
        return Icons.info_outline_rounded;

      case RiskLevel.low:
        return Icons.verified_rounded;
    }
  }
}

// =============================
// RISK FILTER
// =============================
enum RiskFilter {
  all,
  high,
  medium,
  low;

  String get label {
    switch (this) {
      case RiskFilter.all:
        return "All";

      case RiskFilter.high:
        return "High";

      case RiskFilter.medium:
        return "Medium";

      case RiskFilter.low:
        return "Low";
    }
  }
}

// =============================
// RISK LEVEL
// =============================
enum RiskLevel { high, medium, low }
