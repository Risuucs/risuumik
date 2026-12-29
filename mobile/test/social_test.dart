// Meniru `web/tests/social.test.mts`.
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/social/social.dart';

void main() {
  test('label tombol relasi', () {
    expect(followState(false, false), (label: 'Ikuti', primary: true));
    expect(followState(false, true), (label: 'Ikuti Balik', primary: true));
    expect(followState(true, false), (label: 'Mengikuti', primary: false));
    expect(followState(true, true), (label: 'Teman', primary: false));
  });

  test('nomor profil: positif tanpa nol depan', () {
    expect(tagNumber('1'), 1);
    expect(tagNumber('4177353'), 4177353);
    for (final text in [
      '',
      '0',
      '01',
      '-1',
      '1.5',
      'abc',
      ' 1',
      '1\n',
      '1234567890',
    ]) {
      expect(tagNumber(text), isNull, reason: '"$text"');
    }
  });

  test('alamat profil dari tag_code', () {
    expect(profileHref('#7'), '/u/7');
    for (final tag in [null, '', '7', '#0', '#abc']) {
      expect(profileHref(tag), isNull, reason: '$tag');
    }
  });

  test('galat mengikuti', () {
    expect(followError('23505', 'duplicate key'), isNull);
    expect(followError('P0001', 'ikuti_terlalu_sering'),
        contains('Terlalu sering'));
    expect(followError(null, 'x'), 'Gagal. Coba lagi.');
  });
}
