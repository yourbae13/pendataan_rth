import 'package:flutter/material.dart';

enum KondisiTanaman {
  sehat('sehat', 'Sehat', Icons.eco_rounded, Color(0xFF16A34A)),
  perluPerawatan(
    'perlu_perawatan',
    'Perlu Perawatan',
    Icons.healing_rounded,
    Color(0xFFD97706),
  ),
  rawanTumbang(
    'rawan_tumbang',
    'Rawan Tumbang',
    Icons.warning_amber_rounded,
    Color(0xFFDC2626),
  );

  final String code;
  final String label;
  final IconData icon;
  final Color color;
  const KondisiTanaman(this.code, this.label, this.icon, this.color);

  static KondisiTanaman fromCode(String? code) => KondisiTanaman.values
      .firstWhere((k) => k.code == code, orElse: () => KondisiTanaman.sehat);
}

class SurveyItem {
  final String userId;
  final String id;
  final String judul;
  final String isi;
  final KondisiTanaman kondisi;
  final String tanggal;
  final bool deleted;
  final bool dirty;
  final int revision;

  const SurveyItem({
    required this.userId,
    required this.id,
    required this.judul,
    required this.isi,
    required this.kondisi,
    required this.tanggal,
    this.deleted = false,
    this.dirty = false,
    this.revision = 1,
  });

  factory SurveyItem.fromSqlite(Map<String, Object?> map) => SurveyItem(
    userId: map['user_id'] as String,
    id: map['id'] as String,
    judul: map['judul'] as String,
    isi: map['isi'] as String,
    kondisi: KondisiTanaman.fromCode(map['kondisi'] as String?),
    tanggal: map['tanggal'] as String,
    deleted: (map['deleted'] as int) == 1,
    dirty: (map['dirty'] as int) == 1,
    revision: map['revision'] as int,
  );

  Map<String, Object?> toSqlite() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kondisi': kondisi.code,
    'tanggal': tanggal,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
    'revision': revision,
  };

  Map<String, dynamic> toSupabase() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kondisi': kondisi.code,
    'tanggal': tanggal,
    'deleted': deleted,
  };
}
