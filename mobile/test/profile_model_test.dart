import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/profile/profile.dart';

Map<String, dynamic> _map({int exp = 0, int petExp = 0}) => {
      'username': 'risuu',
      'tag_code': '#4177353',
      'avatar_url': null,
      'exp': exp,
      'level': 1,
      'streak_days': 3,
      'pet_name': 'Risuu',
      'pet_level': 1,
      'pet_exp': petExp,
      'created_at': '2026-12-24T17:30:00+00:00',
    };

void main() {
  test('fromMap membaca handle dan is_developer, aman bila kosong', () {
    final p = Profile.fromMap(
        {..._map(), 'handle': 'risuu.r', 'is_developer': true});
    expect(p.handle, 'risuu.r');
    expect(p.isDeveloper, isTrue);
    expect(p.copyWith(username: 'x').handle, 'risuu.r');
    expect(p.copyWith(username: 'x').isDeveloper, isTrue);

    final kosong = Profile.fromMap(_map());
    expect(kosong.handle, '');
    expect(kosong.isDeveloper, isFalse);
  });

  test('fromMap membaca semua kolom', () {
    final p = Profile.fromMap(_map(exp: 120, petExp: 40));
    expect(p.username, 'risuu');
    expect(p.tagCode, '#4177353');
    expect(p.avatarUrl, isNull);
    expect(p.exp, 120);
    expect(p.streakDays, 3);
    expect(p.petName, 'Risuu');
    expect(p.petExp, 40);
    expect(p.createdAt, DateTime.utc(2026, 12, 24, 17, 30));
  });

  test('expInLevel dan petExpInLevel', () {
    for (final (exp, sisa, sisaPet) in [
      (0, 0, 0),
      (99, 99, 99),
      (500, 0, 0),
      (1463, 63, 463),
    ]) {
      final p = Profile.fromMap(_map(exp: exp, petExp: exp));
      expect(p.expInLevel, sisa, reason: 'exp $exp');
      expect(p.petExpInLevel, sisaPet, reason: 'petExp $exp');
    }
  });

  test('copyWith hanya mengubah field yang diberi', () {
    final p = Profile.fromMap(_map());
    final q = p.copyWith(petName: 'Mochi');
    expect(q.petName, 'Mochi');
    expect(q.username, 'risuu');
    expect(q.createdAt, p.createdAt);
    expect(p.copyWith(avatarUrl: 'https://x/y.jpg').avatarUrl, 'https://x/y.jpg');
  });

  test('initial kapital dan aman untuk nama kosong', () {
    expect(Profile.fromMap(_map()).initial, 'R');
    expect(Profile.fromMap({..._map(), 'username': '  '}).initial, '?');
  });
}
