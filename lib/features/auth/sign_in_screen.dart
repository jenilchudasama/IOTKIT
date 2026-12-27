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

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _createAccount = true;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v, String label) => (v == null || v.trim().isEmpty) ? 'Enter your $label' : null;

  String? _emailRule(String? v) {
    final t = v?.trim() ?? '';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t) ? null : 'Enter a valid email';
  }

  String? _phoneRule(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 ? null : 'Enter a 10 digit mobile number';
  }

  String? _passwordRule(String? v) => (v ?? '').length >= 8 ? null : 'Use at least 8 characters';

  void _go(String path) {
    if (mounted) context.go(path);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = ref.read(accountRepositoryProvider);
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_createAccount) {
        await repo.signUpWithEmail(
          name: _name.text,
          email: email,
          phone: _phone.text.replaceAll(RegExp(r'\D'), ''),
          password: _password.text,
        );
        if (mounted) {
          context.push(Uri(path: '/verify', queryParameters: {'email': email, 'purpose': 'signup'}).toString());
        }
      } else {
        await repo.signInWithEmail(email: email, password: _password.text);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      if (e.message.toLowerCase().contains('not confirmed')) {
        await repo.resendSignUpCode(email);
        _go(Uri(path: '/verify', queryParameters: {'email': email, 'purpose': 'signup'}).toString());
      } else {
        setState(() => _error = e.message);
      }
    } catch (e, s) {
      logError('email auth', e, s);
      if (mounted) setState(() => _error = 'Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(accountRepositoryProvider).signInWithGoogle();
    } catch (e, s) {
      logError('google sign in', e, s);
      if (mounted) setState(() => _error = 'Google sign-in could not start. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (_emailRule(email) != null) {
      setState(() => _error = 'Enter your email above, then tap Forgot password.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(accountRepositoryProvider).sendResetCode(email);
      if (mounted) {
        context.push(Uri(path: '/verify', queryParameters: {'email': email, 'purpose': 'recovery'}).toString());
      }
    } catch (e, s) {
      logError('reset code', e, s);
      if (mounted) setState(() => _error = 'Could not send the code. Try again in a minute.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: DotGrid()),
          SafeArea(
            child: ContentWidth(
              maxWidth: 480,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandMark(size: 64)),
                      const SizedBox(height: 18),
                      const Center(child: Wordmark()),
                      const SizedBox(height: 6),
                      Text('Learn. Build. Innovate.', textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                      const SizedBox(height: 32),
                      _ModeSwitch(
                        createAccount: _createAccount,
                        onChanged: (v) => setState(() {
                          _createAccount = v;
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 22),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_createAccount) ...[
                              _Field(
                                controller: _name,
                                label: 'Full name',
                                icon: Icons.person_outline,
                                validator: (v) => _required(v, 'full name'),
                                textInputAction: TextInputAction.next,
                              ),
                              const SizedBox(height: 12),
                              _Field(
                                controller: _phone,
                                label: 'Mobile number',
                                icon: Icons.phone_iphone,
                                keyboard: TextInputType.phone,
                                validator: _phoneRule,
                                textInputAction: TextInputAction.next,
                              ),
                              const SizedBox(height: 12),
                            ],
                            _Field(
                              controller: _email,
                              label: 'Email',
                              icon: Icons.alternate_email,
                              keyboard: TextInputType.emailAddress,
                              validator: _emailRule,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 12),
                            _Field(
                              controller: _password,
                              label: 'Password',
                              icon: Icons.lock_outline,
                              obscure: _hidePassword,
                              validator: _passwordRule,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              suffix: IconButton(
                                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                                icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_createAccount)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _busy ? null : _forgot,
                            child: const Text('Forgot password?'),
                          ),
                        )
                      else
                        const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _error == null
                            ? const SizedBox(key: ValueKey('none'))
                            : Padding(
                                key: ValueKey(_error),
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                              ),
                      ),
                      _GradientButton(
                        label: _createAccount ? 'Create account' : 'Sign in',
                        busy: _busy,
                        onTap: _busy ? null : _submit,
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(child: Divider(color: theme.dividerColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text('or', style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                          ),
                          Expanded(child: Divider(color: theme.dividerColor)),
                        ],
                      ),
                      const SizedBox(height: 22),
                      PressScale(
                        onTap: () {
                          if (!_busy) _google();
                        },
                        child: Container(
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: theme.dividerColor),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6)),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const GoogleG(size: 20),
                              const SizedBox(width: 12),
                              Text('Continue with Google', style: theme.textTheme.labelLarge),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Center(
                        child: TextButton(
                          onPressed: () => context.push('/policies'),
                          child: const Text('Terms and policies'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.createAccount, required this.onChanged});

  final bool createAccount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget option(String label, bool selected, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
                  color: selected ? Colors.white : theme.colorScheme.onSurface,
                ),
                child: Text(label),
              ),
            ),
          ),
        );

    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: createAccount ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(gradient: AppGradients.sunrise, borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Row(
            children: [
              option('Create account', createAccount, () => onChanged(true)),
              option('Sign in', !createAccount, () => onChanged(false)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboard,
    this.obscure = false,
    this.suffix,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboard;
  final bool obscure;
  final Widget? suffix;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboard,
      obscureText: obscure,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.label, required this.busy, required this.onTap});

  final String label;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap ?? () {},
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: onTap == null ? null : AppGradients.sunrise,
          color: onTap == null ? Theme.of(context).dividerColor : null,
          borderRadius: BorderRadius.circular(18),
          boxShadow: onTap == null
              ? null
              : [BoxShadow(color: AppColors.coral.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
      ),
    );
  }
}
