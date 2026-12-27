import 'package:al_mraay/core/utils/superseded_refusals.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _r(
  String id,
  String status, {
  String number = '82/1/235/261226',
  String campaign = 'ev',
  String branch = 'fathalla_235',
  String date = '2026-12-26',
}) => {
  'id': id,
  'status': status,
  'is_valid': status == 'accepted',
  'receipt_number': number,
  'campaignId': campaign,
  'branch_id': branch,
  'receipt_date': date,
};

List<String> _ids(List<Map<String, dynamic>> rows) => [
  for (final r in withoutSupersededRefusals(rows)) r['id'] as String,
];

void main() {
  test('refused attempts of an accepted paper leave the list', () {
    expect(
      _ids([
        _r('r1', 'rejected'),
        _r('ok', 'accepted'),
        // The refused photo was read with another date; the number holds it.
        _r('r2', 'rejected', number: ' 82/1/235/261226 ', date: ''),
      ]),
      ['ok'],
    );
  });

  test('a refused paper that was never accepted stays', () {
    expect(_ids([_r('r1', 'rejected'), _r('r2', 'rejected')]), ['r1', 'r2']);
  });

  test('another campaign, branch or day is another paper', () {
    expect(
      _ids([
        _r('ok', 'accepted'),
        _r('campaign', 'rejected', campaign: 'other'),
        _r('branch', 'rejected', branch: 'fathalla_236'),
        _r('day', 'rejected', number: '82/1/235/251226'),
        _r('noBranch', 'rejected', branch: ''),
      ]),
      ['ok', 'campaign', 'branch', 'day', 'noBranch'],
    );
  });

  test('a short number needs the same date', () {
    expect(
      _ids([
        _r('ok', 'accepted', number: '71'),
        _r('same', 'rejected', number: '71'),
        _r('otherDay', 'rejected', number: '71', date: '2026-12-25'),
        _r('noDate', 'rejected', number: '71', date: ''),
      ]),
      ['ok', 'otherDay', 'noDate'],
    );
  });

  // TAG-213: two receipts accepted in one photo are saved as «a + b».
  test('a refused paper accepted together with another one leaves the list', () {
    const both = '191/5/247/261226 + 26/7/247/261226';
    expect(
      _ids([
        _r('ok', 'accepted', number: both),
        _r('first', 'rejected', number: '191/5/247/261226'),
        _r('second', 'rejected', number: '26/7/247/261226'),
        _r('both', 'rejected', number: both),
        _r('other', 'rejected', number: '19/5/247/261226'),
        _r('branch', 'rejected', number: '26/7/247/261226', branch: 'x'),
      ]),
      ['ok', 'other', 'branch'],
    );
  });

  test('a refused pair stays when only one of its papers was accepted', () {
    expect(
      _ids([
        _r('ok', 'accepted'),
        _r('pair', 'rejected', number: '82/1/235/261226 + 5/1/235/261226'),
      ]),
      ['ok', 'pair'],
    );
  });
}
