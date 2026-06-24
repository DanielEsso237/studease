import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';
import '../config/app_config.dart';
import '../config/app_messages.dart';
import '../services/auth_service.dart';
import '../widgets/email_field.dart';
import '../widgets/password_field.dart';
import '../widgets/login_button.dart';
import '../widgets/google_login_button.dart';
import 'signup_page.dart';
import 'chat_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _entryController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  VideoPlayerController? _videoController;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscurePassword = true;
  bool isLoading = false;
  bool isGoogleLoading = false;

  String? _emailError;
  String? _passwordError;

  static final _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

  String? _validateEmail(String v) {
    if (v.trim().isEmpty) return AppMessages.loginEmailRequired;
    if (!_emailRegex.hasMatch(v.trim())) return AppMessages.loginEmailInvalid;
    return null;
  }

  String? _validatePassword(String v) {
    if (v.isEmpty) return AppMessages.loginPasswordRequired;
    if (v.length < 6) return AppMessages.loginPasswordTooShort;
    return null;
  }

  bool get isFormValid =>
      _validateEmail(emailController.text) == null &&
      _validatePassword(passwordController.text) == null;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
          CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
        );

    _initVideo();

    emailController.addListener(
      () => setState(() => _emailError = _validateEmail(emailController.text)),
    );
    passwordController.addListener(
      () => setState(
        () => _passwordError = _validatePassword(passwordController.text),
      ),
    );
  }

  Future<void> _initVideo() async {
    final ctrl = VideoPlayerController.asset(
      'assets/animations/animated_logo.mp4',
    );
    try {
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(0);
      await ctrl.play();
      if (mounted) {
        setState(() => _videoController = ctrl);
        _entryController.forward();
      }
    } catch (_) {
      if (mounted) _entryController.forward();
    }
  }

  @override
  void dispose() {
    _entryController.dispose();
    _videoController?.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _onLoginPressed() async {
    setState(() {
      _emailError = _validateEmail(emailController.text);
      _passwordError = _validatePassword(passwordController.text);
    });
    if (!isFormValid) return;

    FocusScope.of(context).unfocus();
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(AppConfig.loginUrl),
        headers: await AuthService.baseHeaders(),
        body: jsonEncode({
          'email': emailController.text.trim().toLowerCase(),
          'password': passwordController.text,
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await AuthService.saveSession(
          token: body['token'],
          name: body['user']['name'],
          email: body['user']['email'],
          avatarUrl: body['user']['avatar_url'],
        );
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ChatPage()),
          (_) => false,
        );
      } else if (response.statusCode == 401) {
        setState(() {
          _emailError = AppMessages.loginInvalidCredentials;
          _passwordError = AppMessages.loginInvalidCredentials;
        });
      } else {
        if (!mounted) return;
        _showSnackBar(AppMessages.loginServerError);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(AppMessages.fromException(e));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => isGoogleLoading = true);
    try {
      final result = await AuthService.signInWithGoogle();
      if (result != null && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ChatPage()),
          (_) => false,
        );
      } else if (mounted) {
        _showSnackBar(AppMessages.loginGoogleFailed);
      }
    } catch (e) {
      if (mounted) _showSnackBar(AppMessages.fromException(e));
    } finally {
      if (mounted) setState(() => isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFEDF2FF),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          _BackgroundBlobs(size: size),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: _buildLogo(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: _buildCard(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      "© 2026 StudEase · Université d'Ebolowa",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    final ctrl = _videoController;
    if (ctrl != null && ctrl.value.isInitialized) {
      return ColorFiltered(
        colorFilter: ColorFilter.matrix([
          1,
          0,
          0,
          0,
          -248,
          0,
          1,
          0,
          0,
          -248,
          0,
          0,
          1,
          0,
          -248,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: SizedBox(
          width: 140,
          child: AspectRatio(
            aspectRatio: ctrl.value.aspectRatio,
            child: VideoPlayer(ctrl),
          ),
        ),
      );
    }
    return const SizedBox(height: 90);
  }

  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1a6fff).withOpacity(0.08),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
            child: Column(
              children: [
                const Text(
                  "Bon retour !",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0d1b4b),
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  "Connecte-toi pour accéder à ton assistant",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Divider(color: Colors.grey.shade100, height: 24),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EmailField(
                    controller: emailController,
                    errorText: _emailError,
                  ),
                  const SizedBox(height: 14),
                  PasswordField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    toggleObscure: () =>
                        setState(() => obscurePassword = !obscurePassword),
                    errorText: _passwordError,
                  ),
                  const SizedBox(height: 24),
                  if (isLoading)
                    const SizedBox(
                      height: 50,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF1a6fff),
                          strokeWidth: 2.5,
                        ),
                      ),
                    )
                  else
                    LoginButton(
                      onPressed: isFormValid ? _onLoginPressed : null,
                      label: "Se connecter",
                    ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: Colors.grey.shade200,
                          thickness: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          "OU",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade400,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: Colors.grey.shade200,
                          thickness: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isGoogleLoading)
                    const SizedBox(
                      height: 50,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF1a6fff),
                          strokeWidth: 2.5,
                        ),
                      ),
                    )
                  else
                    GoogleLoginButton(onPressed: _signInWithGoogle),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Pas encore de compte ? ",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SignupPage()),
                        ),
                        child: const Text(
                          "S'inscrire",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1a6fff),
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFF1a6fff),
                          ),
                        ),
                      ),
                    ],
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

class _BackgroundBlobs extends StatelessWidget {
  final Size size;
  const _BackgroundBlobs({required this.size});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -size.height * 0.12,
          left: -size.width * 0.2,
          child: _Blob(
            diameter: size.width * 0.8,
            color: const Color(0xFF1a6fff).withOpacity(0.12),
          ),
        ),
        Positioned(
          bottom: -size.height * 0.1,
          right: -size.width * 0.25,
          child: _Blob(
            diameter: size.width * 0.75,
            color: const Color(0xFF4d8fff).withOpacity(0.09),
          ),
        ),
        Positioned(
          top: size.height * 0.38,
          right: -size.width * 0.1,
          child: _Blob(
            diameter: size.width * 0.35,
            color: const Color(0xFF1a6fff).withOpacity(0.06),
          ),
        ),
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  final double diameter;
  final Color color;

  const _Blob({required this.diameter, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
