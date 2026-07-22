import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- Constantes de Estilo Profesional ---
// Paleta: Minimalista y elegante.
const Color _primaryColor = Colors.deepPurple;       // Púrpura profesional
const Color _secondaryColor = Color(0xFF5E35B1);      // Púrpura oscuro para detalles
const Color _backgroundColor = Colors.white;          // Fondo limpio
const Color _inputFillColor = Color(0xFFF5F5F5);     // Fondo suave para inputs

const TextStyle _headerTextStyle = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.w800,
  color: Colors.black87,
);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool isLogin = true;
  String error = "";
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      setState(() {
        error = "⚠️ Ingresa tu correo y contraseña para continuar.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      error = "";
    });

    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Ocurrió un error. Intenta de nuevo.";
      
      // Mapeo de errores profesional
      if (e.code == 'weak-password') {
        errorMessage = 'La contraseña debe tener al menos 6 caracteres.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'Esta cuenta ya está registrada. ¿Quieres iniciar sesión?';
      } else if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        errorMessage = 'Credenciales incorrectas. Verifica tu información.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'El formato del correo es incorrecto.';
      }
      
      setState(() {
        error = errorMessage;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 50.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- 1. Logo/Marca Profesional ---
              Icon(Icons.auto_stories, size: 80, color: _primaryColor),
              const SizedBox(height: 10),
              const Text(
                "M E M O R A",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 40),

              // --- 2. Título de Acción ---
              Text(
                isLogin ? "Acceso al Sistema" : "Crear Nueva Cuenta",
                textAlign: TextAlign.left,
                style: _headerTextStyle,
              ),
              Text(
                isLogin ? "Ingresa tus credenciales para continuar tu estudio." : "Regístrate en segundos para empezar a aprender.",
                textAlign: TextAlign.left,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 30),

              // --- 3. Campos de Entrada (Minimalistas) ---
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: "Correo Electrónico",
                  prefixIcon: const Icon(Icons.person_outline, color: _secondaryColor),
                  filled: true,
                  fillColor: _inputFillColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none, // Borde suave
                  ),
                ),
              ),
              const SizedBox(height: 15),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Contraseña",
                  prefixIcon: const Icon(Icons.lock_outline, color: _secondaryColor),
                  filled: true,
                  fillColor: _inputFillColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 40),

              // --- 4. Botón Principal (Alto Contraste) ---
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 5,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20, 
                        height: 20, 
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                      )
                    : Text(
                        isLogin ? "INICIAR SESIÓN" : "REGISTRARSE",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(height: 20),

              // --- 5. Mensaje de Error ---
              if (error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 15.0),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600),
                  ),
                ),

              // --- 6. Botón de Alternancia (Texto Plano) ---
              TextButton(
                onPressed: _isLoading ? null : () {
                  setState(() {
                    isLogin = !isLogin;
                    error = "";
                  });
                  _passwordController.clear();
                },
                child: Text(
                  isLogin 
                    ? "¿No tienes cuenta? Regístrate aquí." 
                    : "¿Ya estás registrado? Inicia sesión.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _secondaryColor, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}