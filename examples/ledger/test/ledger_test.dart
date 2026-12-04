import 'package:axis_showcase_ledger/ledger.dart';
import 'package:test/test.dart';

void main() {
  final monday = DateTime.utc(2026, 1, 5);
  final tuesday = DateTime.utc(2026, 1, 6);

  test('income and expense replay to a posted balance', () {
    final ledger = Ledger([
      Entry(
        id: 'in',
        kind: EntryKind.income,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 10000,
        effective: monday,
      ),
      Entry(
        id: 'out',
        kind: EntryKind.expense,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 2500,
        effective: monday,
      ),
    ]);
    expect(ledger.postedBalance('cash'), 7500);
  });

  test('a transfer moves value and a fee leaves the system', () {
    final ledger = Ledger([
      Entry(
        id: 'in',
        kind: EntryKind.income,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 8000,
        effective: monday,
      ),
      Entry(
        id: 'move',
        kind: EntryKind.transfer,
        status: EntryStatus.posted,
        accountId: 'cash',
        counterAccountId: 'bank',
        amountMinor: 3000,
        feeMinor: 100,
        effective: monday,
      ),
    ]);
    expect(ledger.postedBalance('cash'), 4900);
    expect(ledger.postedBalance('bank'), 3000);
    expect(ledger.postedBalance('cash') + ledger.postedBalance('bank'), 7900);
  });

  test('a conversion records both currency sides', () {
    final ledger = Ledger([
      Entry(
        id: 'fx',
        kind: EntryKind.conversion,
        status: EntryStatus.posted,
        accountId: 'pyg',
        toAccountId: 'usd',
        amountMinor: 1,
        fromMinor: 10000,
        toMinor: 9200,
        effective: monday,
      ),
    ]);
    expect(ledger.postedBalance('pyg'), -10000);
    expect(ledger.postedBalance('usd'), 9200);
  });

  test('pending rows stay out of the posted balance', () {
    final ledger = Ledger([
      Entry(
        id: 'posted',
        kind: EntryKind.income,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 4000,
        effective: monday,
      ),
      Entry(
        id: 'pending',
        kind: EntryKind.income,
        status: EntryStatus.pending,
        accountId: 'cash',
        amountMinor: 1000,
        effective: monday,
      ),
    ]);
    expect(ledger.postedBalance('cash'), 4000);
    expect(ledger.pendingInclusive('cash'), 5000);
  });

  test('an as-of balance ignores later entries', () {
    final ledger = Ledger([
      Entry(
        id: 'mon',
        kind: EntryKind.income,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 2000,
        effective: monday,
      ),
      Entry(
        id: 'tue',
        kind: EntryKind.income,
        status: EntryStatus.posted,
        accountId: 'cash',
        amountMinor: 500,
        effective: tuesday,
      ),
    ]);
    expect(ledger.postedBalance('cash', asOf: monday), 2000);
    expect(ledger.postedBalance('cash'), 2500);
  });

  test('invalid transfers and non-positive amounts are rejected', () {
    expect(
      () => Ledger([
        Entry(
          id: 'same',
          kind: EntryKind.transfer,
          status: EntryStatus.posted,
          accountId: 'cash',
          counterAccountId: 'cash',
          amountMinor: 100,
          effective: monday,
        ),
      ]),
      throwsA(isA<LedgerValidation>()),
    );
    expect(
      () => Ledger([
        Entry(
          id: 'zero',
          kind: EntryKind.expense,
          status: EntryStatus.posted,
          accountId: 'cash',
          amountMinor: 0,
          effective: monday,
        ),
      ]),
      throwsA(isA<LedgerValidation>()),
    );
  });
}
