import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/survey_model.dart';
import '../data/survey_repository.dart';
import '../utils/snackbar_helper.dart';
import 'menu_page.dart';
import 'profile_page.dart';
import 'survey_page.dart';

class MainShell extends StatefulWidget {
  final SurveyRepository repo;
  final User user;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const MainShell({
    super.key,
    required this.repo,
    required this.user,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  List<SurveyItem> _items = [];
  int _pendingCount = 0;
  bool _isSyncing = false;
  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  final _surveyKey = GlobalKey<SurveyPageState>();

  String get _userId => widget.user.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initConnectivity();
    _loadLocalAndSync();
  }

  Future<void> _initConnectivity() async {
    final conn = Connectivity();
    final first = await conn.checkConnectivity();
    if (mounted) {
      setState(() => _isOnline = !first.contains(ConnectivityResult.none));
    }
    _connSub = conn.onConnectivityChanged.listen((results) {
      final online = !results.contains(ConnectivityResult.none);
      final wasOffline = !_isOnline;
      if (mounted) setState(() => _isOnline = online);
      if (online && wasOffline) {
        _syncNow(silent: _pendingCount == 0);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncNow(silent: true);
  }

  Future<void> _loadLocal() async {
    final items = await widget.repo.getLocalItems(_userId);
    final pending = await widget.repo.countPending(_userId);
    if (mounted) {
      setState(() {
        _items = items;
        _pendingCount = pending;
      });
    }
  }

  Future<void> _loadLocalAndSync() async {
    await _loadLocal();
    if (_isOnline) await _syncNow(silent: true);
  }

  Future<void> _syncNow({bool silent = false}) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      await widget.repo.sync(_userId);
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showSuccess(
          context,
          'Sinkronisasi berhasil. Semua data survei sudah di cloud.',
        );
      }
    } catch (_) {
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showError(
          context,
          'Sinkronisasi tertunda. Data tetap aman di perangkat.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _openSurveyTab({bool openForm = false}) {
    setState(() => _selectedIndex = 1);
    if (openForm) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _surveyKey.currentState?.openForm(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.user.userMetadata ?? {};
    final email = widget.user.email ?? '-';
    final nama = (meta['nama'] as String?)?.trim().isNotEmpty == true
        ? meta['nama'] as String
        : email.split('@').first;

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          MenuPage(
            nama: nama,
            items: _items,
            pendingCount: _pendingCount,
            isOnline: _isOnline,
            isSyncing: _isSyncing,
            onSyncPressed: () => _syncNow(),
            onAddPressed: () => _openSurveyTab(openForm: true),
            onOpenSurveyTab: () => _openSurveyTab(),
          ),
          SurveyPage(
            key: _surveyKey,
            repo: widget.repo,
            userId: _userId,
            items: _items,
            pendingCount: _pendingCount,
            isSyncing: _isSyncing,
            onDataChanged: _loadLocalAndSync,
            onSyncPressed: () => _syncNow(),
          ),
          ProfilePage(
            nama: nama,
            email: email,
            items: _items,
            pendingCount: _pendingCount,
            isDark: widget.isDark,
            isSyncing: _isSyncing,
            onThemeChanged: widget.onThemeChanged,
            onSyncPressed: () => _syncNow(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _pendingCount > 0,
              label: Text('$_pendingCount'),
              child: const Icon(Icons.park_outlined),
            ),
            selectedIcon: const Icon(Icons.park_rounded),
            label: 'Data Survei',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
