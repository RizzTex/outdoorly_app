import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/config/app_colors.dart';
import '../../../../core/widgets/neumorphic_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_widgets.dart';

/// Password reset screen via Firebase Auth email link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final bool ok = await context.read<AuthProvider>().sendPasswordResetEmail(
          email: _emailController.text,
        );
    if (ok && mounted) {
      setState(() => _emailSent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: auth.isLoading
                          ? null
                          : () {
                              auth.clearError();
                              Navigator.of(context).pop();
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  const AuthBrandHeader(
                    title: 'Lupa password?',
                    subtitle: 'Masukkan email yang terdaftar. Kami akan '
                        'mengirimkan tautan untuk mengatur ulang password Anda.',
                  ),
                  const SizedBox(height: 20),
                  NeumorphicCard(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (auth.errorMessage != null) ...<Widget>[
                            AuthFeedbackBanner(message: auth.errorMessage!),
                            const SizedBox(height: 14),
                          ],
                          if (_emailSent) ...<Widget>[
                            AuthFeedbackBanner(
                              isSuccess: true,
                              message:
                                  'Tautan reset password telah dikirim ke '
                                  '${_emailController.text.trim()}. Periksa '
                                  'kotak masuk atau folder spam Anda.',
                            ),
                            const SizedBox(height: 14),
                          ],
                          AuthTextField(
                            controller: _emailController,
                            label: 'Email',
                            hint: 'nama@email.com',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            validator: (String? value) {
                              final String v = value?.trim() ?? '';
                              if (v.isEmpty) return 'Email wajib diisi.';
                              if (!v.contains('@')) {
                                return 'Format email tidak valid.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          PrimaryButton(
                            label: 'Kirim Tautan Reset',
                            icon: Icons.send_rounded,
                            isLoading: auth.isLoading,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: 10),
                          SecondaryButton(
                            label: 'Kembali ke Login',
                            onPressed: auth.isLoading
                                ? null
                                : () {
                                    auth.clearError();
                                    Navigator.of(context).pop();
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
