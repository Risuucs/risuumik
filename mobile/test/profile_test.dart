import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/profile/profile.dart';

void main() {
  final map = {
    'id': 'u1',
    'username': 'risuu',
    'tag_code': '#4177353',
    'avatar_url': null,
    'exp': 120,
    'level': 1,
    'likes_count': 0,
    'streak_days': 3,
  };

  test('fromMap membaca kolom profiles', () {
    final p = Profile.fromMap(map);
    expect(p.tagCode, '#4177353');
    expect(p.streakDays, 3);
    expect(p.avatarUrl, isNull);
  });

  test('initial huruf besar, aman untuk nama kosong', () {
    expect(Profile.fromMap(map).initial, 'R');
    expect(Profile.fromMap({...map, 'username': '  '}).initial, '?');
  });
}
