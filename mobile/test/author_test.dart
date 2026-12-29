import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/features/chat/chat_message.dart';
import 'package:risuumik/features/profile/profile_repository.dart';

Map<String, dynamic> _row(Map<String, dynamic>? profiles) => {
      'id': 'm1',
      'user_id': 'u1',
      'content': 'halo',
      'created_at': '2026-12-25T01:00:00+00:00',
      'profiles': profiles,
    };

void main() {
  test('penulis chat/komentar membaca gelar, handle, dan nomor', () {
    final a = ChatMessage.fromMap(_row({
      'username': 'risuu',
      'avatar_url': null,
      'level': 50,
      'is_developer': true,
      'handle': 'risuu.r',
      'tag_code': '#1',
    })).author;
    expect((a.level, a.isDeveloper, a.handle, a.tagCode),
        (50, true, 'risuu.r', '#1'));
  });

  test('profil kosong tidak membuat galat', () {
    final a = ChatMessage.fromMap(_row(null)).author;
    expect((a.username, a.level, a.isDeveloper), ('Pembaca', null, false));
  });

  test('query penulis dan kolom yang boleh ditulis', () {
    expect(kAuthorColumns, contains('level, is_developer, handle, tag_code'));
    expect(kEditableProfileColumns,
        {'username', 'handle', 'avatar_url', 'pet_name'});
  });
}
