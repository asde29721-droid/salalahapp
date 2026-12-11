import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:salalahapp/models/accounting_models.dart';

class OfflineOutboxItem {
  final String queueId;
  final String companyId;
  final JournalEntry entry;
  final DateTime queuedAt;
  final int retryCount;
  final String? lastError;

  const OfflineOutboxItem({
    required this.queueId,
    required this.companyId,
    required this.entry,
    required this.queuedAt,
    this.retryCount = 0,
    this.lastError,
  });

  OfflineOutboxItem copyWith({
    int? retryCount,
    String? lastError,
    bool clearError = false,
  }) {
    return OfflineOutboxItem(
      queueId: queueId,
      companyId: companyId,
      entry: entry,
      queuedAt: queuedAt,
      retryCount: retryCount ?? this.retryCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toMap() => {
        'queueId': queueId,
        'companyId': companyId,
        'entry': entry.toMap(),
        'queuedAt': queuedAt.toIso8601String(),
        'retryCount': retryCount,
        'lastError': lastError,
      };

  factory OfflineOutboxItem.fromMap(Map<String, dynamic> map) {
    final rawEntry = map['entry'] is Map
        ? Map<String, dynamic>.from(map['entry'] as Map)
        : <String, dynamic>{};

    return OfflineOutboxItem(
      queueId: (map['queueId'] ?? '').toString(),
      companyId: (map['companyId'] ?? '').toString(),
      entry: JournalEntry.fromMap(rawEntry),
      queuedAt: DateTime.tryParse((map['queuedAt'] ?? '').toString()) ??
          DateTime.now(),
      retryCount: (map['retryCount'] is int)
          ? map['retryCount'] as int
          : int.tryParse((map['retryCount'] ?? '0').toString()) ?? 0,
      lastError: map['lastError']?.toString(),
    );
  }
}

typedef CloudEntrySyncHandler = Future<void> Function(
  String companyId,
  JournalEntry entry,
);

class OfflineOutboxService {
  static const String _storageKey = 'salalah_encrypted_accounting_outbox_v1';

  final FlutterSecureStorage _secureStorage;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  CloudEntrySyncHandler? _syncHandler;
  bool _isSyncing = false;

  final ValueNotifier<int> pendingCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<bool> isOnlineNotifier = ValueNotifier<bool>(true);

  OfflineOutboxService({
    FlutterSecureStorage? secureStorage,
    Connectivity? connectivity,
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _connectivity = connectivity ?? Connectivity();

  Future<void> initialize({CloudEntrySyncHandler? onSyncEntry}) async {
    _syncHandler = onSyncEntry;
    final items = await getAllItems();
    pendingCountNotifier.value = items.length;

    final currentStatus = await _connectivity.checkConnectivity();
    isOnlineNotifier.value = _hasNetwork(currentStatus);

    await _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final online = _hasNetwork(results);
      isOnlineNotifier.value = online;
      if (online) {
        unawaited(syncPendingEntries());
      }
    });

    if (isOnlineNotifier.value && items.isNotEmpty) {
      unawaited(syncPendingEntries());
    }
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<bool> checkIsOnline() async {
    final results = await _connectivity.checkConnectivity();
    final online = _hasNetwork(results);
    isOnlineNotifier.value = online;
    return online;
  }

  Future<List<OfflineOutboxItem>> getAllItems() async {
    final raw = await _secureStorage.read(key: _storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return <OfflineOutboxItem>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <OfflineOutboxItem>[];
      final items = <OfflineOutboxItem>[];
      for (final item in decoded) {
        if (item is Map) {
          items.add(
            OfflineOutboxItem.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
      items.sort((a, b) => a.queuedAt.compareTo(b.queuedAt));
      return items;
    } catch (_) {
      return <OfflineOutboxItem>[];
    }
  }

  Future<void> _saveAllItems(List<OfflineOutboxItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await _secureStorage.write(key: _storageKey, value: encoded);
    pendingCountNotifier.value = items.length;
  }

  Future<OfflineOutboxItem> enqueueEntry({
    required String companyId,
    required JournalEntry entry,
  }) async {
    final items = await getAllItems();
    final queueId =
        'outbox_${DateTime.now().microsecondsSinceEpoch}_${entry.id}';
    final draftEntry = entry.copyWith(status: EntryStatus.draft);

    final newItem = OfflineOutboxItem(
      queueId: queueId,
      companyId: companyId,
      entry: draftEntry,
      queuedAt: DateTime.now(),
    );

    items.add(newItem);
    await _saveAllItems(items);
    return newItem;
  }

  Future<void> removeItem(String queueId) async {
    final items = await getAllItems();
    items.removeWhere((item) => item.queueId == queueId);
    await _saveAllItems(items);
  }

  Future<int> syncPendingEntries() async {
    if (_isSyncing || _syncHandler == null) return 0;
    final online = await checkIsOnline();
    if (!online) return 0;

    _isSyncing = true;
    var syncedCount = 0;

    try {
      final items = await getAllItems();
      if (items.isEmpty) return 0;

      final remaining = <OfflineOutboxItem>[];

      for (final item in items) {
        try {
          await _syncHandler!(item.companyId, item.entry);
          syncedCount++;
        } catch (error) {
          remaining.add(
            item.copyWith(
              retryCount: item.retryCount + 1,
              lastError: error.toString(),
            ),
          );
        }
      }

      await _saveAllItems(remaining);
      return syncedCount;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    pendingCountNotifier.dispose();
    isOnlineNotifier.dispose();
  }
}
