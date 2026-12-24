// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:risuumik/app.dart';
import 'package:risuumik/core/shell.dart';
import 'package:risuumik/features/auth/auth_repository.dart';
import 'package:risuumik/features/auth/providers.dart';
import 'package:risuumik/features/profile/profile.dart';
import 'package:risuumik/features/profile/profile_repository.dart';

const profilA = Profile(username: 'risuu', tagCode: '#4177353', level: 1);
const profilB = Profile(username: 'budi', tagCode: '#1234567', level: 2);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? userId}) : _userId = userId;

  String? _userId;
  final _controller = StreamController<String?>.broadcast();

  /// ID yang dipakai setelah signIn/signUp berhasil.
  String userIdOnAuth = 'u1';

  /// Hasil signUp: true = ada sesi.
  bool signUpHasSession = true;

  /// Bila diisi, signIn/signUp/signOut melempar ini.
  Object? error;

  /// Bila diisi, signIn/signUp menunggu sampai selesai.
  Completer<void>? gate;

  final signInCalls = <({String email, String password})>[];
  final signUpCalls =
      <({String username, String email, String password})>[];
  int signOutCalls = 0;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<String?> userIdChanges() => _controller.stream;

  void _set(String? id) {
    _userId = id;
    _controller.add(id);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls.add((email: email, password: password));
    await gate?.future;
    if (error != null) throw error!;
    _set(userIdOnAuth);
  }

  @override
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    signUpCalls.add((username: username, email: email, password: password));
    await gate?.future;
    if (error != null) throw error!;
    if (signUpHasSession) _set(userIdOnAuth);
    return signUpHasSession;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _set(null); // sesi lokal hilang lebih dulu
    if (error != null) throw error!;
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([Map<String, Profile>? profiles])
      : profiles = profiles ?? {'u1': profilA, 'u2': profilB};

  final Map<String, Profile> profiles;
  Object? error;

  @override
  Future<Profile> fetch(String userId) async {
    if (error != null) throw error!;
    return profiles[userId] ?? (throw StateError('profil $userId tidak ada'));
  }
}

Widget buildTestApp(FakeAuthRepository auth, FakeProfileRepository profile) {
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(profile),
    ],
    child: const RisuuMikApp(),
  );
}

Future<void> bukaTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(BottomBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}
