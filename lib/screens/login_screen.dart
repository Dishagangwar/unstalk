import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import '../config/demo_account.dart';
import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/form_widgets.dart';
import '../widgets/unstalk_logo.dart';
import 'home_shell.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _emailMode = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;
    // Phase 4: Firebase Authentication replaces this demo check.
    if (!DemoAccount.matches(_identifier.text, _password.text)) {
      _toast('Wrong email or password. Only the demo account works for now.');
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  void _skipLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  String? _validateIdentifier(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) {
      return _emailMode ? 'Enter your email address' : 'Enter your phone number';
    }
    if (_emailMode) {
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
        return 'That doesn’t look like an email';
      }
    } else if (value.replaceAll(RegExp(r'\D'), '').length < 8) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const UnstalkLogo(size: 84),
                    const SizedBox(height: 10),
                    Text(
                      'Breathe, pause, protect your peace.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.ink.withValues(alpha: .8),
                          ),
                    ),
                    const SizedBox(height: 26),
                    _ModeToggle(
                      emailMode: _emailMode,
                      onChanged: (v) => setState(() {
                        _emailMode = v;
                        _identifier.clear();
                      }),
                    ),
                    const SizedBox(height: 16),
                    UnstalkField(
                      key: ValueKey(_emailMode),
                      controller: _identifier,
                      hint: _emailMode
                          ? 'Enter your email address'
                          : 'Enter your phone number',
                      icon: _emailMode
                          ? Icons.mail_outline_rounded
                          : Icons.phone_outlined,
                      keyboardType: _emailMode
                          ? TextInputType.emailAddress
                          : TextInputType.phone,
                      validator: _validateIdentifier,
                    ),
                    const SizedBox(height: 14),
                    UnstalkField(
                      controller: _password,
                      hint: 'Enter your password',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      validator: (v) =>
                          (v ?? '').isEmpty ? 'Enter your password' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _toast(
                          'Password reset arrives with Firebase sign-in.',
                        ),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    PrimaryButton(label: 'Log In', onPressed: _login),
                    const SizedBox(height: 18),
                    const _OrDivider(),
                    const SizedBox(height: 18),
                    _GoogleButton(
                      onTap: () => _toast(
                        'Google sign-in arrives with Firebase (Phase 4).',
                      ),
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(height: 10),
                      // Dev shortcut: compiled out of release builds.
                      TextButton.icon(
                        onPressed: _skipLogin,
                        icon: const Icon(Icons.bug_report_outlined, size: 18),
                        label: const Text('Skip login (debug only)'),
                      ),
                    ],
                    const SizedBox(height: 26),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Don’t have an account? ',
                          style: TextStyle(color: AppColors.ink, fontSize: 14),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SignUpScreen(),
                            ),
                          ),
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  final bool emailMode;
  final ValueChanged<bool> onChanged;
  const _ModeToggle({required this.emailMode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: emailMode ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: .5,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
          Row(
            children: [
              _tab(Icons.mail_outline_rounded, 'Email', true),
              _tab(Icons.smartphone_rounded, 'Phone', false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tab(IconData icon, String label, bool forEmail) {
    final selected = emailMode == forEmail;
    final color = selected ? Colors.white : AppColors.ink;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(forEmail),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 1, color: AppColors.border),
    );
    return Row(
      children: [
        line,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: TextStyle(color: AppColors.muted)),
        ),
        line,
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  final VoidCallback onTap;
  const _GoogleButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .75),
      borderRadius: BorderRadius.circular(27),
      child: InkWell(
        borderRadius: BorderRadius.circular(27),
        onTap: onTap,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(27),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (r) => const SweepGradient(
                  colors: [
                    Color(0xFF4285F4),
                    Color(0xFF34A853),
                    Color(0xFFFBBC05),
                    Color(0xFFEA4335),
                    Color(0xFF4285F4),
                  ],
                ).createShader(r),
                child: const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Continue with Google',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
