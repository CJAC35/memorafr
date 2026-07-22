import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- Constantes de Estilo (Consistentes) ---
const Color kPrimaryColor = Colors.deepPurple;
const Color kAccentColor = Colors.amber;
const Color kBackgroundColor = Color(0xFFF0F0F5);
const TextStyle kAppTitleStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white);
const BorderRadius kCardBorderRadius = BorderRadius.all(Radius.circular(20));
const double kCardElevation = 8.0;

class WrittenQuizScreen extends StatefulWidget {
  final String listId;
  final String listName;

  const WrittenQuizScreen({
    super.key,
    required this.listId,
    required this.listName,
  });

  @override
  State<WrittenQuizScreen> createState() => _WrittenQuizScreenState();
}

class _WrittenQuizScreenState extends State<WrittenQuizScreen> {
  List<Map<String, dynamic>> words = [];
  int currentIndex = 0;
  bool isLoading = true;
  String? resultMessage; // Mensaje de feedback: Correcto/Incorrecto
  Color resultColor = Colors.grey;
  
  final TextEditingController _answerController = TextEditingController();
  final FocusNode _answerFocusNode = FocusNode();

  // Variables para registrar el progreso
  int correctAnswers = 0;
  int incorrectAnswers = 0;
  bool isFinished = false;

  @override
  void initState() {
    super.initState();
    loadWords();
  }
  
  @override
  void dispose() {
    _answerController.dispose();
    _answerFocusNode.dispose();
    super.dispose();
  }

  Future<void> loadWords() async {
    final user = FirebaseAuth.instance.currentUser!;
    final snapshot = await FirebaseFirestore.instance
        .collection("users").doc(user.uid)
        .collection("lists").doc(widget.listId)
        .collection("words")
        .get();

    setState(() {
      words = snapshot.docs.map((doc) => {"es": doc["es"], "en": doc["en"]}).toList();
      words.shuffle(Random());
      isLoading = false;
    });

    if (words.isNotEmpty) {
      _answerFocusNode.requestFocus();
    }
  }

  void checkAnswer() {
    if (isFinished) return;

    final currentWord = words[currentIndex];
    // La respuesta correcta es el término en español (ES)
    final correctEs = (currentWord["es"] as String).trim().toLowerCase();
    final userAnswer = _answerController.text.trim().toLowerCase();

    // Comprobación simple de respuesta
    if (userAnswer == correctEs) {
      setState(() {
        correctAnswers++;
        resultMessage = "¡Correcto! ✅";
        resultColor = Colors.green.shade700;
      });
      Future.delayed(const Duration(milliseconds: 1000), nextWord);
    } else {
      setState(() {
        incorrectAnswers++;
        resultMessage = "Incorrecto. La respuesta era: ${currentWord["es"]}";
        resultColor = Colors.red.shade700;
      });
      // Permite al usuario ver la respuesta antes de pasar
      Future.delayed(const Duration(milliseconds: 2500), nextWord);
    }
  }

  void nextWord() {
    if (currentIndex < words.length - 1) {
      setState(() {
        currentIndex++;
        resultMessage = null;
        _answerController.clear();
      });
      // Asegurar que el foco vuelve al campo de texto para la siguiente palabra
      _answerFocusNode.requestFocus();
    } else {
      finishQuiz();
    }
  }
  
  // 💾 Función para registrar el progreso en Firebase
  void finishQuiz() async {
    setState(() {
      isFinished = true;
      resultMessage = null;
    });

    final user = FirebaseAuth.instance.currentUser!;
    final totalWords = words.length;

    // Referencia al documento de resultados del usuario
    final resultsRef = FirebaseFirestore.instance
        .collection("users").doc(user.uid)
        .collection("results");

    // Guardar un nuevo registro de resultados
    await resultsRef.add({
      'listId': widget.listId,
      'listName': widget.listName,
      'type': 'written', // Indica el tipo de examen
      'correct': correctAnswers,
      'incorrect': incorrectAnswers,
      'total': totalWords,
      'timestamp': FieldValue.serverTimestamp(),
      'scorePercentage': (correctAnswers / totalWords) * 100,
    });
  }

  @override
  Widget build(BuildContext context) {
    // ... Lógica de carga y lista vacía ...
    if (isLoading) {
      return Scaffold(appBar: AppBar(title: const Text("Examen Escrito"), backgroundColor: kPrimaryColor), body: Center(child: CircularProgressIndicator(color: kPrimaryColor)));
    }
    if (words.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text("Examen Escrito"), backgroundColor: kPrimaryColor), body: const Center(child: Text("¡No hay términos para este examen!")));
    }

    final currentWord = words[currentIndex];
    final progressText = "${currentIndex + 1} de ${words.length}";

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: Text("Examen Escrito: ${widget.listName}", style: kAppTitleStyle.copyWith(fontSize: 18)),
        backgroundColor: kPrimaryColor,
        elevation: 4,
        actions: [
          Center(child: Padding(padding: const EdgeInsets.only(right: 16.0), child: Text(progressText, style: kAppTitleStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w400)))),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: isFinished ? buildResultsView() : buildQuizView(currentWord),
        ),
      ),
    );
  }

  Widget buildQuizView(Map<String, dynamic> currentWord) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Indicador de la palabra a adivinar (inglés en este caso)
        const Text(
          "Traduce al español:",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, color: Colors.grey),
        ),
        const SizedBox(height: 10),
        Text(
          currentWord["en"],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        
        const SizedBox(height: 50),

        // Campo de texto para la respuesta
        TextField(
          controller: _answerController,
          focusNode: _answerFocusNode,
          autocorrect: false,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: "Tu respuesta",
            hintText: "Escribe aquí la traducción...",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPrimaryColor, width: 2)),
          ),
          onSubmitted: (_) => checkAnswer(), // Permite presionar Enter/Done
        ),
        
        const SizedBox(height: 20),
        
        // Botón de Comprobar
        ElevatedButton.icon(
          onPressed: _answerController.text.trim().isEmpty ? null : checkAnswer,
          icon: const Icon(Icons.check),
          label: const Text("Comprobar Respuesta", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
        
        const SizedBox(height: 30),
        
        // Mensaje de feedback
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: resultMessage != null
              ? Text(
                  resultMessage!,
                  key: ValueKey<String>(resultMessage!),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: resultColor),
                )
              : const SizedBox(height: 28), // Espacio de reserva
        ),
        
        // Indicador de avance (Opcional, se puede quitar si no se quiere mostrar)
        const SizedBox(height: 10),
        Text(
          "Aciertos: $correctAnswers | Errores: $incorrectAnswers",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget buildResultsView() {
    final scorePercentage = (correctAnswers / words.length) * 100;
    final String feedback;
    if (scorePercentage >= 90) {
      feedback = "¡Excelente trabajo! 🌟";
    } else if (scorePercentage >= 70) {
      feedback = "¡Buen progreso! Sigue así. 👍";
    } else {
      feedback = "Necesitas repasar. ¡No te rindas! 💪";
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.assessment, size: 80, color: kPrimaryColor),
        const SizedBox(height: 20),
        Text(feedback, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kPrimaryColor)),
        const SizedBox(height: 30),
        
        // Puntuación
        Text("Puntuación Final: ${scorePercentage.toStringAsFixed(1)}%", textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        
        // Estadísticas
        Text("Total de Términos: ${words.length}", textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
        Text("Respuestas Correctas: $correctAnswers", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.green.shade700)),
        Text("Respuestas Incorrectas: $incorrectAnswers", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.red.shade700)),
        
        const SizedBox(height: 50),
        
        // Botón de finalización
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.home),
          label: const Text("Volver a la lista", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: kAccentColor,
            foregroundColor: Colors.black87,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ],
    );
  }
}