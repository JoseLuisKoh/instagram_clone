import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instagram_clone/resources/auth_methods.dart';
import 'package:instagram_clone/responsive/mobile_screen_layout.dart';
import 'package:instagram_clone/responsive/responsive_layout_screen.dart';
import 'package:instagram_clone/responsive/web_screen_layout.dart';
import 'package:instagram_clone/screens/signup_screen.dart';
import 'package:instagram_clone/utils/utils.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    super.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
  }

  Future<String> _resolveEmail(String input) async {
    final trimmed = input.trim();
    if (trimmed.contains('@')) return trimmed;

    // Si escribió nombre de usuario, buscar su correo en Firestore
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('username', isEqualTo: trimmed)
        .limit(1)
        .get();

    if (snap.docs.isNotEmpty) {
      return snap.docs.first.data()['email'] as String? ?? trimmed;
    }
    return trimmed;
  }

  void loginUser() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      showSnackBar('Ingresa tu usuario/correo y contraseña', context);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final emailToLogin = await _resolveEmail(identifier);

      String res = await AuthMethods().loginUser(
        email: emailToLogin,
        password: password,
      );

      if (res == 'success') {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const ResponsiveLayout(
                mobileScreenLayout: MobileScreenLayout(),
                webScreenLayout: WebScreenLayout(),
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          showSnackBar(res, context);
        }
      }
    } catch (e) {
      if (mounted) {
        showSnackBar(e.toString(), context);
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _resetPassword() async {
    final identifier = _identifierController.text.trim();
    if (identifier.isEmpty) {
      showSnackBar(
        'Escribe primero tu correo o usuario arriba para recuperar tu contraseña',
        context,
      );
      return;
    }

    try {
      final email = await _resolveEmail(identifier);
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        showSnackBar(
          'Te enviamos un enlace para restablecer tu contraseña a $email',
          context,
        );
      }
    } catch (e) {
      if (mounted) {
        showSnackBar('No se pudo enviar el correo: $e', context);
      }
    }
  }

  void navigateToSignup() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SignupScreen(),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(
        color: Color(0xFF9EA6AE),
        fontSize: 15,
      ),
      floatingLabelStyle: const TextStyle(
        color: Color(0xFF9EA6AE),
        fontSize: 13,
      ),
      filled: true,
      fillColor: const Color(0xFF1C2329),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF3A444D),
          width: 1.2,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF7B8794),
          width: 1.4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14191D),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [


                  const Spacer(flex: 2),

                  // Ícono degradado oficial de Instagram
                  const _InstagramGradientLogo(size: 68),

                  const Spacer(flex: 2),

                  // Campo Usuario / Correo / Celular
                  TextField(
                    controller: _identifierController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                    cursorColor: Colors.white,
                    decoration: _buildInputDecoration(
                      labelText: 'Nombre de usuario, correo o celular',
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Campo Contraseña
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    onSubmitted: (_) => loginUser(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                    cursorColor: Colors.white,
                    decoration: _buildInputDecoration(
                      labelText: 'Contraseña',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: const Color(0xFF9EA6AE),
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Botón píldora azul "Iniciar sesión"
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : loginUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0064E0),
                        disabledBackgroundColor:
                            const Color(0xFF0064E0).withOpacity(0.6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Iniciar sesión',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Enlace "¿Olvidaste tu contraseña?"
                  TextButton(
                    onPressed: _resetPassword,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      '¿Olvidaste tu contraseña?',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Botón inferior "Crear cuenta nueva"
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: navigateToSignup,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4599FF),
                        side: const BorderSide(
                          color: Color(0xFF0064E0),
                          width: 1.3,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Crear cuenta nueva',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Firma inferior "∞ Meta"
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.all_inclusive,
                        color: Color(0xFFD0D5DD),
                        size: 20,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Meta',
                        style: TextStyle(
                          color: Color(0xFFD0D5DD),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InstagramGradientLogo extends StatelessWidget {
  final double size;
  const _InstagramGradientLogo({this.size = 68});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _InstagramLogoPainter(),
    );
  }
}

class _InstagramLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const gradient = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [
        Color(0xFFFEDA75),
        Color(0xFFFA7E1E),
        Color(0xFFD62976),
        Color(0xFF962FBF),
        Color(0xFF4F5BD5),
      ],
    );

    final strokeWidth = size.width * 0.088;
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final inset = strokeWidth / 2;
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(size.width * 0.27),
    );
    canvas.drawRRect(outerRect, paint);

    // Lente central
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.21,
      paint,
    );

    // Punto superior derecho (flash)
    final dotPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.74, size.height * 0.26),
      size.width * 0.055,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}