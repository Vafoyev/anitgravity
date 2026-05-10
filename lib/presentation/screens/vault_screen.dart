import 'package:flutter/material.dart';
import '../../core/data/behavioral_log_store.dart';
import '../../core/localization/app_localization.dart';
import '../widgets/glass_panel.dart';

class VaultScreen extends StatelessWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF000000), Color(0xFF1A1A2E)],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  context.tr('vault').toUpperCase(),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: 32,
                    letterSpacing: 2,
                    color: Colors.cyanAccent,
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<void>(
                  stream: BehavioralLogStore.instance.watchLogs(),
                  builder: (context, _) {
                    return FutureBuilder<List<LogEntry>>(
                      future: BehavioralLogStore.instance.recent(),
                      builder: (context, snapshot) {
                        final logs = snapshot.data ?? [];
                        if (logs.isEmpty) {
                          return Center(
                            child: Text(
                              context.tr('no_logs'),
                              style: const TextStyle(color: Colors.white54),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: logs.length,
                          itemBuilder: (context, index) {
                            final log = logs[index];
                            return _buildLogCard(context, log);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogCard(BuildContext context, LogEntry log) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: GlassPanel(
        borderRadius: 20,
        glow: log.type == 'Zero-G',
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: log.type == 'Zero-G'
                    ? Colors.cyanAccent.withValues(alpha: 0.2)
                    : Colors.orangeAccent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                log.type == 'Zero-G'
                    ? Icons.waves
                    : Icons.warning_amber_rounded,
                color: log.type == 'Zero-G'
                    ? Colors.cyanAccent
                    : Colors.orangeAccent,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.type,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "${context.tr('confidence')}: ${(log.confidence * 100).toStringAsFixed(1)}%",
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              "${log.createdAt.hour}:${log.createdAt.minute.toString().padLeft(2, '0')}",
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.38),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
