import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/animated_character.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../auth/google_auth_service.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final GoogleAuthService _googleAuthService = const GoogleAuthService();

  bool _isLoading = false;

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await _googleAuthService.signInWithGoogle();
    } catch (e) {
      debugPrint('GOOGLE LOGIN ERROR: $e');

      if (!mounted) return;

      AppSnackBar.show(
        context,
        title: 'No se pudo iniciar sesión',
        message: 'Inténtalo de nuevo en unos segundos.',
        type: AppSnackBarType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(),

              const AnimatedCharacter(
                asset: 'assets/characters/nova_happy.png',
                size: 150,
              ),

              const SizedBox(height: 28),

              const Text(
                'MITO O REALIDAD',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                'Hoy respondes.\nMañana descubres la verdad.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Pon a prueba tu intuición con 3 preguntas diarias, compara tus respuestas con la comunidad y compite con tus amigos.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.45,
                ),
              ),

              const Spacer(),

              AppButton(
                text: 'CONTINUAR CON GOOGLE',
                icon: Icons.login_rounded,
                isLoading: _isLoading,
                enabled: !_isLoading,
                onTap: _signInWithGoogle,
              ),

              const SizedBox(height: 18),

              const Text(
                'Al continuar aceptas nuestra política de privacidad.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}