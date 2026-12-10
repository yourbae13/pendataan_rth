import 'package:flutter/material.dart';
import '../data/survey_model.dart';

class MenuPage extends StatelessWidget {
  final String nama;
  final List<SurveyItem> items;
  final int pendingCount;
  final bool isOnline;
  final bool isSyncing;
  final VoidCallback onSyncPressed;
  final VoidCallback onAddPressed;
  final VoidCallback onOpenSurveyTab;

  const MenuPage({
    super.key,
    required this.nama,
    required this.items,
    required this.pendingCount,
    required this.isOnline,
    required this.isSyncing,
    required this.onSyncPressed,
    required this.onAddPressed,
    required this.onOpenSurveyTab,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final recent = items.take(3).toList();
    final rawan = items
        .where((e) => e.kondisi == KondisiTanaman.rawanTumbang)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendataan RTH'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(
                isOnline ? Icons.cloud_done : Icons.cloud_off,
                size: 16,
                color: isOnline ? colors.primary : colors.error,
              ),
              label: Text(
                isSyncing
                    ? 'Menyinkronkan...'
                    : (isOnline ? 'Online' : 'Offline'),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Halo, $nama!',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            isOnline
                ? 'Siap mendata ruang terbuka hijau hari ini.'
                : 'Mode lapangan: data disimpan di perangkat dulu.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Pohon/RTH Terdata',
                  value: '${items.length}',
                  icon: Icons.park_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Antrean Pending',
                  value: '$pendingCount',
                  icon: Icons.sync_rounded,
                  highlight: pendingCount > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            color: rawan > 0
                ? colors.errorContainer
                : colors.surfaceContainerLow,
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_rounded,
                color: rawan > 0 ? colors.error : colors.primary,
              ),
              title: Text('$rawan pohon rawan tumbang'),
              subtitle: const Text('Prioritaskan untuk pemangkasan/penopang'),
              onTap: onOpenSurveyTab,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAddPressed,
                  icon: const Icon(Icons.add),
                  label: const Text('Data Baru'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isSyncing ? null : onSyncPressed,
                  icon: const Icon(Icons.sync),
                  label: const Text('Sinkronkan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Survei Terbaru',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Belum ada data. Mulai catat taman atau pohon pertama Anda.',
                ),
              ),
            )
          else
            ...recent.map(
              (n) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(n.kondisi.icon, color: n.kondisi.color),
                  title: Text(
                    n.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${n.tanggal} • ${n.kondisi.label}',
                    maxLines: 1,
                  ),
                  trailing: Icon(
                    n.dirty ? Icons.schedule : Icons.cloud_done,
                    color: n.dirty ? Colors.orange : colors.primary,
                    size: 20,
                  ),
                  onTap: onOpenSurveyTab,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: highlight ? colors.tertiaryContainer : colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
