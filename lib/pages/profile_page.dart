import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/survey_model.dart';
import '../utils/snackbar_helper.dart';

class ProfilePage extends StatelessWidget {
  final String nama;
  final String email;
  final List<SurveyItem> items;
  final int pendingCount;
  final bool isDark;
  final bool isSyncing;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onSyncPressed;

  const ProfilePage({
    super.key,
    required this.nama,
    required this.email,
    required this.items,
    required this.pendingCount,
    required this.isDark,
    required this.isSyncing,
    required this.onThemeChanged,
    required this.onSyncPressed,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: Text(
          pendingCount > 0
              ? 'Masih ada $pendingCount data survei belum tersinkron. '
                    'Data tetap tersimpan lokal hingga Anda masuk lagi.'
              : 'Anda perlu koneksi internet untuk masuk kembali nanti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Supabase.instance.client.auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    int hitung(KondisiTanaman k) => items.where((e) => e.kondisi == k).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Tim Survei')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(Icons.forest, size: 40, color: colors.primary),
                ),
                const SizedBox(height: 12),
                Text(
                  nama,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(email, style: TextStyle(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Statistik Survei Lokal (SQLite)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Total pohon/RTH terdata: ${items.length}'),
                  for (final k in KondisiTanaman.values)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Icon(k.icon, size: 16, color: k.color),
                          const SizedBox(width: 6),
                          Text('${k.label}: ${hitung(k)}'),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text('Perubahan menunggu unggah: $pendingCount'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Mode Gelap'),
              subtitle: const Text('Hemat baterai saat survei lapangan'),
              value: isDark,
              onChanged: (val) {
                onThemeChanged(val);
                SnackbarHelper.showInfo(
                  context,
                  val ? 'Mode gelap diaktifkan.' : 'Mode terang diaktifkan.',
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: isSyncing ? null : onSyncPressed,
            icon: const Icon(Icons.sync),
            label: Text(isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Data'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              side: BorderSide(color: colors.error),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
