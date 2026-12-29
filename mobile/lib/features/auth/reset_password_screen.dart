import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import 'providers.dart';
import 'reset_repository.dart';
import 'reset_rules.dart';

enum _ResetStep { email, otp, password }

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  // Satu instance selama layar terbuka: di sinilah sesi pemulihan disimpan.
  late final PasswordResetRepository _repo =
      ref.read(passwordResetRepositoryFactoryProvider)();

  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();

  _ResetStep _step = _ResetStep.email;
  String _confirmedEmail = '';
  bool _busy = false;
  bool _obscurePassword = true;
  bool _obscureRepeat = true;
  String? _message;
  bool _isError = false;

  String _lastSentEmail = '';
  DateTime? _resendUntil;
  int _waitSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _repeat.dispose();
    _repo.dispose();
    super.dispose();
  }

  int _remainingSeconds() {
    final until = _resendUntil;
    if (until == null) return 0;
    final diff = until.difference(DateTime.now()).inMilliseconds;
    if (diff <= 0) return 0;
    return (diff / 1000).ceil();
  }

  void _startCooldown() {
    _timer?.cancel();
    _resendUntil =
        DateTime.now().add(const Duration(seconds: kResetResendSeconds));
    setState(() => _waitSeconds = kResetResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final rem = _remainingSeconds();
      setState(() => _waitSeconds = rem);
      if (rem <= 0) timer.cancel();
    });
  }

  void _go(_ResetStep to, {String? message, bool isError = false}) {
    setState(() {
      _step = to;
      _message = message;
      _isError = isError;
      _code.clear();
      if (to != _ResetStep.password) {
        _password.clear();
        _repeat.clear();
      }
    });
  }

  Future<void> _send(String address) async {
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    Object? failure;
    try {
      await _repo.sendOtp(address);
    } catch (e) {
      failure = e;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final error = resetSendError(failure);
    if (error != null) {
      setState(() {
        _message = error;
        _isError = true;
      });
      return;
    }
    _lastSentEmail = address;
    _confirmedEmail = address;
    _startCooldown();
    _go(_ResetStep.otp, message: kResetNeutralMessage);
  }

  void _submitEmail() {
    final address = _email.text.trim();
    if (!isResetEmail(address)) {
      setState(() {
        _message = 'Format email tidak valid.';
        _isError = true;
      });
      return;
    }
    _email.text = address;
    _confirmedEmail = address;
    // Email yang sama dalam jeda: jangan kirim lagi, kode sebelumnya masih berlaku.
    if (address == _lastSentEmail && _remainingSeconds() > 0) {
      _go(_ResetStep.otp, message: kResetNeutralMessage);
      return;
    }
    _send(address);
  }

  Future<void> _submitCode() async {
    final code = cleanOtp(_code.text);
    if (!isOtp(code)) {
      setState(() {
        _message = 'Masukkan kode angka dari email (6 sampai 10 digit).';
        _isError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      await _repo.verifyOtp(email: _confirmedEmail, token: code);
      if (!mounted) return;
      setState(() => _busy = false);
      _go(_ResetStep.password);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = resetVerifyError(e);
        _isError = true;
      });
    }
  }

  Future<void> _submitPassword() async {
    final invalid = resetPasswordError(_password.text, _repeat.text);
    if (invalid != null) {
      setState(() {
        _message = invalid;
        _isError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });
    try {
      await _repo.updatePassword(_password.text);
    } catch (e) {
      if (!mounted) return;
      final res = resetUpdateError(e);
      setState(() => _busy = false);
      if (res.expired) {
        _go(_ResetStep.email, message: res.message, isError: true);
      } else {
        setState(() {
          _message = res.message;
          _isError = true;
        });
      }
      return;
    }
    try {
      await _repo.signOutGlobal();
    } catch (_) {
      // Tetap lanjut ke layar Masuk meskipun pencabutan global gagal.
    }
    if (!mounted) return;
    context.go('/masuk?reset=berhasil');
  }

  String get _stepLabel => switch (_step) {
        _ResetStep.email => 'Langkah 1 dari 3',
        _ResetStep.otp => 'Langkah 2 dari 3',
        _ResetStep.password => 'Langkah 3 dari 3',
      };

  String get _title => switch (_step) {
        _ResetStep.email => 'Lupa kata sandi',
        _ResetStep.otp => 'Masukkan kode',
        _ResetStep.password => 'Kata sandi baru',
      };

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa kata sandi')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(kCardRadius),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _stepLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                switch (_step) {
                  _ResetStep.email => _buildEmailStep(),
                  _ResetStep.otp => _buildOtpStep(),
                  _ResetStep.password => _buildPasswordStep(),
                },
                if (message != null && message.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    message,
                    key: const Key('reset-message'),
                    style: TextStyle(
                      fontSize: 13,
                      color: _isError
                          ? Theme.of(context).colorScheme.error
                          : AppColors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('kembali-masuk'),
                    onPressed: _busy ? null : () => context.go('/masuk'),
                    child: const Text('Kembali ke Masuk'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('reset-email'),
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email terdaftar'),
            onSubmitted: (_) => _submitEmail(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('reset-kirim'),
            onPressed: _busy ? null : _submitEmail,
            child: Text(_busy ? 'Mengirim...' : 'Kirim kode'),
          ),
        ],
      );

  Widget _buildOtpStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _confirmedEmail,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                key: const Key('ganti-email'),
                onPressed: _busy ? null : () => _go(_ResetStep.email),
                child: const Text('Ganti email'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('reset-otp'),
            controller: _code,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 6,
            ),
            inputFormatters: [
              TextInputFormatter.withFunction(
                (_, next) {
                  final cleaned = cleanOtp(next.text);
                  return TextEditingValue(
                    text: cleaned,
                    selection: TextSelection.collapsed(offset: cleaned.length),
                  );
                },
              ),
            ],
            decoration: const InputDecoration(labelText: 'Kode OTP'),
            onSubmitted: (_) => _submitCode(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('reset-verifikasi'),
            onPressed: _busy ? null : _submitCode,
            child: Text(_busy ? 'Memeriksa...' : 'Verifikasi'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('reset-kirim-ulang'),
            onPressed: _busy || _waitSeconds > 0
                ? null
                : () => _send(_confirmedEmail),
            child: Text(
              _waitSeconds > 0
                  ? 'Kirim ulang kode ($_waitSeconds dtk)'
                  : 'Kirim ulang kode',
            ),
          ),
        ],
      );

  Widget _buildPasswordStep() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('reset-password'),
            controller: _password,
            enabled: !_busy,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Kata sandi baru',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('reset-repeat'),
            controller: _repeat,
            enabled: !_busy,
            obscureText: _obscureRepeat,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Ulangi kata sandi baru',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRepeat ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () =>
                    setState(() => _obscureRepeat = !_obscureRepeat),
              ),
            ),
            onSubmitted: (_) => _submitPassword(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('reset-simpan'),
            onPressed: _busy ? null : _submitPassword,
            child: Text(_busy ? 'Menyimpan...' : 'Simpan kata sandi'),
          ),
        ],
      );
}
