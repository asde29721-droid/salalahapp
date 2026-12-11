part of 'firestore_accounting_service.dart';

extension FirestoreAccountingEntries on FirestoreAccountingService {
  Future<AccountingResult<String>> lockPeriodAndPersist({
    required String companyId,
    required int year,
    required int month,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);
      final periodKey = '$year-${month.toString().padLeft(2, '0')}';

      return await _firestore.runTransaction<AccountingResult<String>>(
        (tx) async {
          final periodRef = _periodsCol(companyId).doc(periodKey);
          final periodSnap = await tx.get(periodRef);
          if (periodSnap.exists) {
            return AccountingResult.failure(
              'الفترة المالية $periodKey مقفلة مسبقاً.',
              errorCode: 'PERIOD_ALREADY_LOCKED',
            );
          }

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.lockPeriod(
            year: year,
            month: month,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return res;
          }

          tx.set(periodRef, {
            'periodKey': periodKey,
            'year': year,
            'month': month,
            'lockedBy': actorName,
            'lockedAt': DateTime.now().toUtc().toIso8601String(),
          });

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(periodKey);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر إقفال الفترة المالية: $e');
    }
  }

  Future<AccountingResult<JournalEntry>> postAndPersistEntry({
    required String companyId,
    required JournalEntry entry,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);

      final docId = entry.id.trim().isNotEmpty
          ? entry.id.trim()
          : _entriesCol(companyId).doc().id;
      final preparedEntry = entry.copyWith(id: docId);
      final periodKey = _engine.formatPeriodKey(preparedEntry.date);

      return await _firestore.runTransaction<AccountingResult<JournalEntry>>(
        (tx) async {
          final entryRef = _entriesCol(companyId).doc(docId);
          final periodRef = _periodsCol(companyId).doc(periodKey);

          final entrySnap = await tx.get(entryRef);
          final periodSnap = await tx.get(periodRef);

          if (periodSnap.exists) {
            return AccountingResult.failure(
              'لا يمكن ترحيل القيد؛ الفترة المالية ($periodKey) مقفلة.',
              errorCode: 'PERIOD_LOCKED',
            );
          }

          final existingData = entrySnap.data();
          if (entrySnap.exists && existingData != null) {
            final existing =
                JournalEntry.fromMap(existingData, docId: entrySnap.id);
            if (existing.status == EntryStatus.posted ||
                existing.status == EntryStatus.locked ||
                existing.status == EntryStatus.reversed) {
              return AccountingResult.failure(
                'هذا القيد مرحّل أو مقفل أو معكوس مسبقاً في النظام.',
                errorCode: 'ENTRY_ALREADY_FINALIZED',
              );
            }
          }

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.postJournalEntry(
            entry: preparedEntry,
            accountsById: accountsById,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return res;
          }

          final posted = res.data!;
          tx.set(entryRef, posted.toMap());

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(posted);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر ترحيل القيد وحفظه: $e');
    }
  }

  Future<AccountingResult<JournalEntry>> reverseAndPersistEntry({
    required String companyId,
    required JournalEntry originalEntry,
    required DateTime reversalDate,
    required String reversalReference,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);
      final revPeriodKey = _engine.formatPeriodKey(reversalDate);

      return await _firestore.runTransaction<AccountingResult<JournalEntry>>(
        (tx) async {
          final origRef = _entriesCol(companyId).doc(originalEntry.id);
          final revPeriodRef = _periodsCol(companyId).doc(revPeriodKey);

          final origSnap = await tx.get(origRef);
          final revPeriodSnap = await tx.get(revPeriodRef);

          if (revPeriodSnap.exists) {
            return AccountingResult.failure(
              'لا يمكن تسجيل القيد العكسي في فترة مالية مقفلة ($revPeriodKey).',
              errorCode: 'PERIOD_LOCKED',
            );
          }

          final origData = origSnap.data();
          if (!origSnap.exists || origData == null) {
            return AccountingResult.failure(
              'القيد الأصلي غير موجود في قاعدة البيانات.',
              errorCode: 'ENTRY_NOT_FOUND',
            );
          }

          final latestOriginal =
              JournalEntry.fromMap(origData, docId: origSnap.id);

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.createReversalEntry(
            originalEntry: latestOriginal,
            reversalDate: reversalDate,
            reversalReference: reversalReference,
            accountsById: accountsById,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return AccountingResult.failure(
              res.errorMessage ?? 'تعذر إنشاء القيد العكسي.',
              errorCode: res.errorCode,
            );
          }

          final (reversalEntry, updatedOriginal) = res.data!;
          tx.set(
            _entriesCol(companyId).doc(reversalEntry.id),
            reversalEntry.toMap(),
          );
          tx.set(origRef, updatedOriginal.toMap());

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(reversalEntry);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر اعتماد القيد العكسي في النظام: $e');
    }
  }
}
