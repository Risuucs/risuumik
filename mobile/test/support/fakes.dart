import 'dart:async';

import 'package:risuumik/core/error_messages.dart';
import 'package:risuumik/features/auth/auth_repository.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:risuumik/features/profile/profile_repository.dart';

const profilContoh = Profile(
  id: 'u1',
  username: 'Risuu',
  tagCode: '#4177353',
  avatarUrl: null,
  exp: 0,
  level: 1,
  likesCount: 0,
  streakDays: 1,
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? userId}) : _userId = userId;

  String? _userId;
  final _controller = StreamController<String?>.broadcast();

  /// Bila diisi, signUp/signIn/signOut melempar ini.
  AppFailure? failure;
  final calls = <String>[];

  @override
  String? get currentUserId => _userId;

  @override
  Stream<String?> userIdChanges() async* {
    yield _userId;
    yield* _controller.stream;
  }

  void _set(String? id) {
    _userId = id;
    _controller.add(id);
  }

  @override
  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    calls.add('signUp:$username:$email');
    if (failure != null) throw failure!;
    _set('u1');
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn:$email');
    if (failure != null) throw failure!;
    _set('u1');
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    if (failure != null) throw failure!;
    _set(null);
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.profile = profilContoh, this.failure});

  Profile profile;
  AppFailure? failure;
  int fetchCount = 0;

  @override
  Future<Profile> fetch(String userId) async {
    fetchCount++;
    if (failure != null) throw failure!;
    return profile;
  }
}
