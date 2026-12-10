import 'package:flutter/material.dart';
import '../data/survey_model.dart';
import '../data/survey_repository.dart';
import '../utils/snackbar_helper.dart';

class SurveyPage extends StatefulWidget {
  final SurveyRepository repo;
  final String userId;
  final List<SurveyItem> items;
  final int pendingCount;
  final bool isSyncing;
  final Future<void> Function() onDataChanged;
  final VoidCallback onSyncPressed;

  const SurveyPage({
    super.key,
    required this.repo,
    required this.userId,
    required this.items,
    required this.pendingCount,
    required this.isSyncing,
    required this.onDataChanged,
    required this.onSyncPressed,
  });

  @override
  State<SurveyPage> createState() => SurveyPageState();
}

class SurveyPageState extends State<SurveyPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  KondisiTanaman? _filterKondisi;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> openForm({SurveyItem? editItem}) async {
    final judulCtrl = TextEditingController(text: editItem?.judul ?? '');
    final isiCtrl = TextEditingController(text: editItem?.isi ?? '');
    var kondisi = editItem?.kondisi ?? KondisiTanaman.sehat;
    var pickedDate = editItem != null
        ? DateTime.tryParse(editItem.tanggal) ?? DateTime.now()
        : DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final dateStr = pickedDate.toIso8601String().substring(0, 10);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  editItem == null ? 'Tambah Data Survei' : 'Edit Data Survei',
                  style: Theme.of(
                    sheetCtx,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: judulCtrl,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nama Taman / Jenis Pohon',
                    hintText: 'cth. Taman Lansia - Pohon Trembesi',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.park_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: isiCtrl,
                  maxLines: 4,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Kondisi & Kebutuhan Perawatan',
                    hintText:
                        'cth. Batang miring ±20°, akar terangkat, '
                        'perlu pemangkasan cabang.',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Status Kondisi',
                  style: Theme.of(sheetCtx).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                SegmentedButton<KondisiTanaman>(
                  showSelectedIcon: false,
                  segments: [
                    for (final k in KondisiTanaman.values)
                      ButtonSegment(
                        value: k,
                        icon: Icon(k.icon, color: k.color, size: 18),
                        label: Text(
                          k.label,
                          style: const TextStyle(fontSize: 11),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                  selected: {kondisi},
                  onSelectionChanged: (s) =>
                      setSheetState(() => kondisi = s.first),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: sheetCtx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d != null) setSheetState(() => pickedDate = d);
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Tanggal Survei: $dateStr'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Simpan Data'),
                  onPressed: () async {
                    if (judulCtrl.text.trim().isEmpty ||
                        isiCtrl.text.trim().isEmpty) {
                      SnackbarHelper.showError(
                        context,
                        'Nama taman/pohon dan kondisi wajib diisi.',
                      );
                      return;
                    }
                    if (editItem == null) {
                      await widget.repo.createItem(
                        userId: widget.userId,
                        judul: judulCtrl.text,
                        isi: isiCtrl.text,
                        kondisi: kondisi,
                        tanggal: dateStr,
                      );
                      if (mounted) {
                        SnackbarHelper.showSuccess(
                          context,
                          'Data survei disimpan ke penyimpanan lokal.',
                        );
                      }
                    } else {
                      await widget.repo.updateItem(
                        editItem,
                        judul: judulCtrl.text,
                        isi: isiCtrl.text,
                        kondisi: kondisi,
                        tanggal: dateStr,
                      );
                      if (mounted) {
                        SnackbarHelper.showInfo(
                          context,
                          'Perubahan data survei disimpan.',
                        );
                      }
                    }
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    await widget.onDataChanged();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteWithUndo(SurveyItem item) async {
    await widget.repo.softDeleteItem(item);
    await widget.onDataChanged();
    if (!mounted) return;
    SnackbarHelper.showUndo(
      context,
      message: '"${item.judul}" dihapus.',
      onUndo: () async {
        await widget.repo.restoreItem(item);
        await widget.onDataChanged();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final q = _query.toLowerCase();
    final filtered = widget.items.where((n) {
      final cocokTeks =
          n.judul.toLowerCase().contains(q) || n.isi.toLowerCase().contains(q);
      final cocokKondisi =
          _filterKondisi == null || n.kondisi == _filterKondisi;
      return cocokTeks && cocokKondisi;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Data Survei (${widget.pendingCount} pending)'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan',
            onPressed: widget.isSyncing ? null : widget.onSyncPressed,
            icon: widget.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Data Baru'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SearchBar(
              controller: _searchCtrl,
              hintText: 'Cari taman, jenis pohon, kondisi...',
              leading: const Icon(Icons.search),
              trailing: [
                if (_query.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  ),
              ],
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: _filterKondisi == null,
                    onSelected: (_) => setState(() => _filterKondisi = null),
                  ),
                ),
                for (final k in KondisiTanaman.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(k.icon, size: 16, color: k.color),
                      label: Text(k.label),
                      selected: _filterKondisi == k,
                      onSelected: (sel) =>
                          setState(() => _filterKondisi = sel ? k : null),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('Tidak ada data survei ditemukan.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: item.kondisi.color.withValues(
                              alpha: 0.15,
                            ),
                            child: Icon(
                              item.kondisi.icon,
                              color: item.kondisi.color,
                            ),
                          ),
                          title: Text(
                            item.judul,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${item.tanggal} • ${item.kondisi.label}'
                            '${item.dirty ? ' • belum sync' : ''}\n${item.isi}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => openForm(editItem: item),
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colors.error,
                                ),
                                onPressed: () => _deleteWithUndo(item),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
