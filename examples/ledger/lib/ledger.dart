/// Integer minor-unit ledger used to illustrate replay.
///
/// Axis stores amounts as SQLite REAL and adds them with Dart doubles.
/// This file does not import the application and does not implement that path.
library;

enum EntryKind { income, expense, transfer, conversion }

enum EntryStatus { pending, posted, reconciled }

class LedgerValidation implements Exception {
  LedgerValidation(this.message);
  final String message;
  @override
  String toString() => message;
}

class Entry {
  Entry({
    required this.id,
    required this.kind,
    required this.status,
    required this.accountId,
    required this.amountMinor,
    required this.effective,
    this.counterAccountId,
    this.toAccountId,
    this.fromMinor,
    this.toMinor,
    this.feeMinor = 0,
  });

  final String id;
  final EntryKind kind;
  final EntryStatus status;
  final String accountId;
  final String? counterAccountId;
  final String? toAccountId;
  final int amountMinor;
  final int? fromMinor;
  final int? toMinor;
  final int feeMinor;
  final DateTime effective;
}

class Ledger {
  Ledger(this.entries) {
    for (final entry in entries) {
      _validate(entry);
    }
  }

  final List<Entry> entries;

  int postedBalance(String accountId, {DateTime? asOf}) {
    return _replay(accountId, asOf: asOf, includePending: false);
  }

  int pendingInclusive(String accountId, {DateTime? asOf}) {
    return _replay(accountId, asOf: asOf, includePending: true);
  }

  int _replay(String accountId, {DateTime? asOf, required bool includePending}) {
    var total = 0;
    for (final entry in entries) {
      if (asOf != null && entry.effective.isAfter(asOf)) continue;
      if (!includePending && entry.status == EntryStatus.pending) continue;
      total += _effect(entry, accountId);
    }
    return total;
  }

  int _effect(Entry entry, String accountId) {
    switch (entry.kind) {
      case EntryKind.income:
        return entry.accountId == accountId ? entry.amountMinor : 0;
      case EntryKind.expense:
        return entry.accountId == accountId ? -entry.amountMinor : 0;
      case EntryKind.transfer:
        if (entry.accountId == accountId) {
          return -(entry.amountMinor + entry.feeMinor);
        }
        if (entry.counterAccountId == accountId) return entry.amountMinor;
        return 0;
      case EntryKind.conversion:
        if (entry.accountId == accountId) {
          return -(entry.fromMinor ?? 0) - entry.feeMinor;
        }
        if (entry.toAccountId == accountId) return entry.toMinor ?? 0;
        return 0;
    }
  }

  void _validate(Entry entry) {
    if (entry.kind == EntryKind.conversion) {
      if (entry.fromMinor == null ||
          entry.toMinor == null ||
          entry.fromMinor! <= 0 ||
          entry.toMinor! <= 0 ||
          entry.toAccountId == null ||
          entry.toAccountId == entry.accountId) {
        throw LedgerValidation('Conversion needs two accounts and two positive amounts.');
      }
      return;
    }
    if (entry.amountMinor <= 0) {
      throw LedgerValidation('Amount must be a positive number of minor units.');
    }
    if (entry.kind == EntryKind.transfer &&
        (entry.counterAccountId == null || entry.counterAccountId == entry.accountId)) {
      throw LedgerValidation('A transfer needs two different accounts.');
    }
  }
}
