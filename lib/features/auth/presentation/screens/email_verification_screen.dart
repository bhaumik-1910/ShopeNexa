import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  Timer? _checkTimer;
  bool _isResending = false;
  bool _resendSuccess = false;
  int _resendCountdown = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    // Poll every 3 seconds to check if email is verified
    _checkTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final isVerified = await ref
          .read(authNotifierProvider.notifier)
          .checkVerified();
      if (isVerified && mounted) {
        _checkTimer?.cancel();
        // Navigate based on role
        final user = ref.read(currentUserProvider).valueOrNull;
        if (user?.isAdmin == true) {
          context.go(RouteNames.adminDashboard);
        } else {
          context.go(RouteNames.home);
        }
      }
    });
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _resendVerification() async {
    if (_resendCountdown > 0) return;
    setState(() { _isResending = true; _resendSuccess = false; });
    try {
      await ref.read(authNotifierProvider.notifier).sendVerification();
      setState(() { _isResending = false; _resendSuccess = true; _resendCountdown = 60; });
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() {
          _resendCountdown--;
          if (_resendCountdown <= 0) {
            _resendCountdown = 0;
            t.cancel();
          }
        });
      });
    } catch (e) {
      setState(() { _isResending = false; });
    }
  }

  Future<void> _logout() async {
    await ref.read(authNotifierProvider.notifier).logout();
    if (mounted) context.go(RouteNames.login);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider).valueOrNull;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  color: AppColors.infoLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mark_email_unread_outlined,
                    color: AppColors.info, size: 52),
              ),
              const SizedBox(height: 28),
              Text(
                'Verify Your Email',
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(
                'We sent a verification email to\n${user?.email ?? ''}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.grey600),
              ),
              const SizedBox(height: 8),
              Text(
                'Click the link in the email to verify your account. This page will refresh automatically.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.grey400),
              ),
              const SizedBox(height: 12),
              // Auto-checking indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: AppColors.primary.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Checking verification status...',
                      style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.grey400)),
                ],
              ),
              const SizedBox(height: 40),

              if (_resendSuccess)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '✓ Verification email resent!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600),
                  ),
                ),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isResending || _resendCountdown > 0
                      ? null
                      : _resendVerification,
                  child: _isResending
                      ? const SizedBox(
                          width: 22, height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _resendCountdown > 0
                              ? 'Resend in ${_resendCountdown}s'
                              : 'Resend Verification Email',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _logout,
                child: const Text('Use a different account',
                    style: TextStyle(color: AppColors.grey500)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
