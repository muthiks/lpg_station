import 'dart:developer';
import 'dart:io';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lpg_station/services/api_config.dart';
import 'package:lpg_station/services/auth_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:lpg_station/widget/night_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  InputDecoration _field({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 16),
      prefixIcon: Icon(icon, color: AppColors.textMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      disabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.accent, 1.5),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.5),
      errorStyle: const TextStyle(color: AppColors.dangerText),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.textSoft,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  /// Debug-only box: shows Development / Production and the address; tap to change.
  Widget _serverSwitch() {
    final dev = ApiConfig.isDevelopment;
    return Material(
      color: dev ? AppColors.warnBg : AppColors.successBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: dev ? AppColors.warnBorder : AppColors.successBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _loading ? null : _openServerSheet,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(
                dev ? Icons.computer : Icons.public,
                size: 20,
                color: dev ? AppColors.warnText : AppColors.successText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dev ? 'Development server' : 'Production server',
                      style: TextStyle(
                        color: dev ? AppColors.warnText : AppColors.successText,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      ApiConfig.server,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                'Change',
                style: TextStyle(
                  color: dev ? AppColors.warnText : AppColors.successText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openServerSheet() async {
    var env = ApiConfig.environment;
    final urlCtrl = TextEditingController(text: ApiConfig.savedDevelopmentUrl);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SheetFrame(
            title: 'Server',
            subtitle: 'Debug builds only. Release builds always use production.',
            footer: AccentButton(
              label: 'Use this server',
              expand: true,
              height: 52,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              children: [
                SegmentedTabs(
                  labels: const ['Development', 'Production'],
                  selected: env == AppEnvironment.development ? 0 : 1,
                  background: AppColors.background,
                  onChanged: (i) => setSheet(() {
                    env = i == 0 ? AppEnvironment.development : AppEnvironment.production;
                  }),
                ),
                const SizedBox(height: 16),
                if (env == AppEnvironment.development) ...[
                  _label('Development address'),
                  TextField(
                    controller: urlCtrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    style: const TextStyle(color: AppColors.text, fontSize: 15),
                    cursorColor: AppColors.accent,
                    decoration: _field(
                      hint: 'Automatic (${_autoDevHint()})',
                      icon: Icons.computer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Leave empty for the emulator or simulator. On a real phone, type your PC\'s Wi-Fi '
                    'address with the port, e.g. https://192.168.1.20:7179. The PC and phone must be '
                    'on the same Wi-Fi.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.45),
                  ),
                ] else
                  const Text(
                    'https://lqadmin.com: live data. Sales and deliveries you record are real.',
                    style: TextStyle(color: AppColors.textSoft, fontSize: 13, height: 1.45),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true) {
      await ApiConfig.set(env, devUrl: urlCtrl.text);
      if (mounted) setState(() {});
    }
    urlCtrl.dispose();
  }

  String _autoDevHint() {
    final s = ApiConfig.savedDevelopmentUrl.trim().isEmpty
        ? ApiConfig.developmentServer
        : 'https://10.0.2.2:7179';
    return s.replaceFirst('https://', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// LOGO
              Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 24),
              const Text(
                'Welcome back',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in to Luqman Gas station operations.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 15),
              ),
              // Debug builds: which server, and a tap to switch it.
              if (!kReleaseMode) ...[
                const SizedBox(height: 14),
                _serverSwitch(),
              ],
              const SizedBox(height: 32),

              /// FORM
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Username'),
                    TextFormField(
                      controller: _usernameCtrl,
                      enabled: !_loading,
                      style: const TextStyle(color: AppColors.text, fontSize: 16),
                      cursorColor: AppColors.accent,
                      textInputAction: TextInputAction.next,
                      decoration: _field(
                        hint: 'Enter your username',
                        icon: Icons.person_outline,
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    _label('Password'),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscure,
                      enabled: !_loading,
                      style: const TextStyle(color: AppColors.text, fontSize: 16),
                      cursorColor: AppColors.accent,
                      onFieldSubmitted: (_) => _loading ? null : _login(),
                      decoration: _field(
                        hint: 'Enter your password',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          tooltip: _obscure ? 'Show password' : 'Hide password',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textMuted,
                          ),
                          onPressed: _loading
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _loading ? null : () {},
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.accentText,
                        ),
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                    /// SIGN IN BUTTON
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.onAccent,
                          disabledBackgroundColor: AppColors.accent.withValues(
                            alpha: 0.55,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: AppColors.onAccent,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sign in',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 20),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.card(radius: 16),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.verified_user_outlined, color: AppColors.success, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'You stay signed in on this phone. You only see the stations you are assigned to.',
                        style: TextStyle(
                          color: AppColors.textSoft,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      // Add timeout to prevent infinite spinning
      final response = await AuthService.instance
          .login(_usernameCtrl.text.trim(), _passwordCtrl.text.trim())
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw TimeoutException(
                'Connection timeout. Please check your internet connection.',
              );
            },
          );

      if (AuthService.instance.isAuth) {
        if (!mounted) return;

        // ✅ Navigate to MainLayout and clear login screen
        // Navigator.of(context).pushAndRemoveUntil(
        //   MaterialPageRoute(builder: (_) => const MainLayout()),
        //   (_) => false,
        // );
        Navigator.of(context).pushReplacementNamed('/home');
      } else {
        // The API explains why in LoginError (wrong password, locked out, ...).
        _showError(
          (response['LoginError'] ??
                  response['loginError'] ??
                  response['message'] ??
                  response['Message'] ??
                  'Invalid username or password')
              .toString(),
        );
      }
    } on SocketException catch (_) {
      // No internet connection
      _showError('No internet connection. Please check your network settings.');
    } on TimeoutException catch (e) {
      // Connection timeout
      _showError(e.message ?? 'Connection timeout');
    } on FormatException catch (_) {
      // Server returned invalid response
      _showError('Unable to reach server. Please try again later.');
    } catch (e) {
      // Generic error handling
      String errorMessage = e.toString().replaceAll('Exception:', '').trim();

      // Check for common network-related errors in the message
      final lower = errorMessage.toLowerCase();
      if (lower.contains('failed host lookup') ||
          lower.contains('connection refused') ||
          lower.contains('connection closed') ||
          lower.contains('network is unreachable') ||
          lower.contains('handshake')) {
        // Name the server so a wrong or offline address is obvious.
        _showError(ApiConfig.isDevelopment
            ? 'Cannot reach your development API at ${ApiConfig.server}. '
                  'Is luqman-app.Server running? On a real phone, set your PC\'s Wi-Fi address under Server.'
            : 'Cannot reach the server at ${ApiConfig.server}. Check your internet connection.');
        log('Login failed: $errorMessage');
      } else if (errorMessage.isEmpty) {
        _showError('An error occurred. Please try again.');
      } else {
        _showError(errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      appSnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
