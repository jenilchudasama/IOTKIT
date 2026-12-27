import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/layout/responsive.dart';
import '../../core/logging/log.dart';
import '../../core/motion/press_scale.dart';
import '../../core/theme/app_colors.dart';
import '../../data/providers.dart';
import '../../shared/widgets/brand.dart';

/// Enter the 6-digit code from the email. Sign-up confirms the account and
/// opens the app. Password reset then asks for the new password.
class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key, required this.email, required this.purpose});

  final String email;
  final String purpose;

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _codeAccepted = false;
  String? _error;
  String? _notice;
  int _cooldown = 90;
  Timer? _timer;

  bool get _isRecovery => widget.purpose == 'recovery';

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 90);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _verify() async {
    // Spaces are stripped so "0392 0614" works. Supabase may send 6 or 8 digits.
    final code = _code.text.replaceAll(' ', '').trim();
    if (!RegExp(r'^\d{4,10}$').hasMatch(code)) {
      setState(() => _error = 'Enter the code from the email.');
      return;
    }
    final repo = ref.read(accountRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isRecovery) {
        await repo.verifyRecoveryCode(email: widget.email, code: code);
        if (mounted) setState(() => _codeAccepted = true);
      } else {
        await repo.verifySignUpCode(email: widget.email, code: code);
        if (mounted) context.go('/');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e, s) {
      logError('verify code', e, s);
      if (mounted) setState(() => _error = 'Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setPassword() async {
    if (_password.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(accountRepositoryProvider).setNewPassword(_password.text);
      if (mounted) context.go('/');
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final repo = ref.read(accountRepositoryProvider);
    try {
      if (_isRecovery) {
        await repo.sendResetCode(widget.email);
      } else {
        await repo.resendSignUpCode(widget.email);
      }
      if (mounted) setState(() => _notice = 'A new code is on its way.');
      _startCooldown();
    } catch (e, s) {
      logError('resend code', e, s);
      if (mounted) setState(() => _error = 'Could not resend. Wait a minute and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final title = _codeAccepted
        ? 'Choose a new password'
        : _isRecovery
            ? 'Reset your password'
            : 'Confirm your email';

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: DotGrid()),
          SafeArea(
            child: ContentWidth(
              maxWidth: 480,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => context.go('/sign-in'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(child: BrandMark(size: 56)),
                  const SizedBox(height: 24),
                  Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 10),
                  Text(
                    _codeAccepted
                        ? 'Use at least 8 characters.'
                        : 'We sent a code to\n${widget.email}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 32),
                  if (!_codeAccepted) ...[
                    TextField(
                      controller: _code,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      maxLength: 10,
                      style: theme.textTheme.headlineMedium?.copyWith(letterSpacing: 8),
                      onSubmitted: (_) => _verify(),
                      decoration: const InputDecoration(counterText: '', hintText: 'Code from email'),
                    ),
                  ] else ...[
                    TextField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: const InputDecoration(labelText: 'New password', prefixIcon: Icon(Icons.lock_outline)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                    ),
                  if (_notice != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_notice!, textAlign: TextAlign.center, style: TextStyle(color: AppColors.teal)),
                    ),
                  PressScale(
                    onTap: _busy ? () {} : (_codeAccepted ? _setPassword : _verify),
                    child: Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: AppGradients.sunrise,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(color: AppColors.coral.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8)),
                        ],
                      ),
                      child: _busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                          : Text(
                              _codeAccepted ? 'Save password' : (_isRecovery ? 'Continue' : 'Confirm and open app'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!_codeAccepted)
                    Center(
                      child: TextButton(
                        onPressed: _cooldown == 0 ? _resend : null,
                        child: Text(_cooldown == 0 ? 'Send a new code' : 'Send a new code in ${_cooldown}s'),
                      ),
                    ),
                  if (!_codeAccepted && !_isRecovery)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'No email? Check spam, then send a new code.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
