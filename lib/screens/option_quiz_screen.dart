import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

// --- Constantes de Estilo (Replicadas de WordListScreen) ---
const Color _primaryColor = Colors.deepPurple;
const Color _accentColor = Colors.amber;
const Color _backgroundColor = Color(0xFFF0F0F5);
const TextStyle _appBarTextStyle = TextStyle(
 fontSize: 20,
fontWeight: FontWeight.bold,
color: Colors.white,
);

// --- Modelos de Datos ---

// Clase para representar cada pregunta del quiz
class QuizQuestion {
  final String wordEs; // El término en español (la pregunta)
  final String correctAnswerEn; // La respuesta correcta en inglés (la definición)
  final List<String> answerOptions; // Lista de opciones (incluyendo la correcta)

  QuizQuestion({
    required this.wordEs,
    required this.correctAnswerEn,
    required this.answerOptions,
  });
}


class QuizQuestionScreen extends StatefulWidget {
  final String listId;
  final String listName;

  const QuizQuestionScreen({
    super.key,
    required this.listId,
    required this.listName,
  });

  @override
  State<QuizQuestionScreen> createState() => _QuizQuestionScreenState();
}

class _QuizQuestionScreenState extends State<QuizQuestionScreen> {
  // Estado del Quiz
  List<QuizQuestion> _quizQuestions = [];
  int _currentQuestionIndex = 0;
  int _score = 0;
  bool _isLoading = true;
  bool _quizCompleted = false;
  String? _selectedAnswer;
  String? _correctAnswer;
  
  // Lista de todas las definiciones para usar como opciones incorrectas (distracciones)
  List<String> _allDefinitions = []; 

  @override
  void initState() {
    super.initState();
    _fetchAndGenerateQuiz();
  }
  
  // 🧠 Lógica clave para generar el quiz de opción múltiple
  Future<void> _fetchAndGenerateQuiz() async {
    setState(() {
      _isLoading = true;
    });

    final user = FirebaseAuth.instance.currentUser!;
    final wordsSnapshot = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .collection("lists")
        .doc(widget.listId)
        .collection("words")
        .get();

    final docs = wordsSnapshot.docs;
    if (docs.length < 2) {
      // Necesitamos al menos 2 palabras para tener una opción correcta y una de distracción
      setState(() {
        _isLoading = false;
      });
      return; 
    }

    // 1. Obtener todas las definiciones (Respuestas)
    _allDefinitions = docs.map((doc) => doc.data()["en"] as String).toList();
    
    // 2. Crear las preguntas del quiz (término ES y su respuesta EN)
    final List<QuizQuestion> generatedQuestions = [];
    final Random random = Random();

    for (var doc in docs) {
      final es = doc.data()["es"] as String;
      final en = doc.data()["en"] as String;

      // 3. Generar 3 opciones incorrectas (distracciones)
      List<String> incorrectOptions = [];
      // Se utiliza un Set para asegurar que todas las opciones sean únicas
      Set<String> uniqueOptions = {}; 

      // Se añaden todas las definiciones que no sean la respuesta correcta actual.
      List<String> potentialDistractors = _allDefinitions
          .where((def) => def != en)
          .toList();

      // Aseguramos que haya al menos 3 distractores disponibles
      final int numDistractors = min(3, potentialDistractors.length);

      // Elegir los distractores al azar
      while (incorrectOptions.length < numDistractors) {
        if (potentialDistractors.isEmpty) break; // Salir si no quedan más opciones
        
        final randomIndex = random.nextInt(potentialDistractors.length);
        final distractor = potentialDistractors[randomIndex];
        
        // Agregar si no está ya en las opciones y no es la respuesta correcta
        if (uniqueOptions.add(distractor)) {
          incorrectOptions.add(distractor);
          // Remover para evitar que se vuelva a seleccionar
          potentialDistractors.removeAt(randomIndex); 
        }
      }
      
      // 4. Combinar y barajar la respuesta correcta y las incorrectas
      List<String> options = [...incorrectOptions, en];
      options.shuffle(random); // Barajar las opciones para que la correcta no esté siempre en la misma posición

      generatedQuestions.add(QuizQuestion(
        wordEs: es,
        correctAnswerEn: en,
        answerOptions: options,
      ));
    }

    // Opcional: Barajar el orden de las preguntas
    generatedQuestions.shuffle(random); 

    setState(() {
      _quizQuestions = generatedQuestions;
      _isLoading = false;
      _currentQuestionIndex = 0;
      _score = 0;
      _quizCompleted = false;
    });
  }

  // 📝 Lógica al seleccionar una respuesta
  void _answerQuestion(String selectedAnswer) {
    if (_quizCompleted) return; // Evitar doble respuesta

    setState(() {
      _selectedAnswer = selectedAnswer;
      _correctAnswer = _quizQuestions[_currentQuestionIndex].correctAnswerEn;

      if (selectedAnswer == _correctAnswer) {
        _score++;
      }
    });

    // Esperar un momento y pasar a la siguiente pregunta
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _nextQuestion();
      }
    });
  }

  // ➡️ Lógica para avanzar a la siguiente pregunta
  void _nextQuestion() {
    setState(() {
      _selectedAnswer = null; // Reiniciar la selección
      _correctAnswer = null;
      if (_currentQuestionIndex < _quizQuestions.length - 1) {
        _currentQuestionIndex++;
      } else {
        _quizCompleted = true; // Fin del quiz
      }
    });
  }
  
  // 🔄 Reiniciar el quiz
  void _resetQuiz() {
    _fetchAndGenerateQuiz();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text("Cuestionario: ${widget.listName}", style: _appBarTextStyle),
        backgroundColor: _primaryColor,
        elevation: 4,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : _quizQuestions.isEmpty
              ? _buildEmptyState()
              : _quizCompleted
                  ? _buildResultScreen()
                  : _buildQuizContent(),
    );
  }

  // 🚫 Widget para estado vacío o pocas palabras
  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Text(
          "¡Necesitas al menos 2 términos con definiciones para iniciar un quiz de opción múltiple!",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, color: Colors.grey),
        ),
      ),
    );
  }

  // 🏆 Widget para la pantalla de resultados
  Widget _buildResultScreen() {
    final totalQuestions = _quizQuestions.length;
    final isPassing = _score / totalQuestions >= 0.7; // Definimos un 70% como pasar
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              isPassing ? Icons.check_circle_outline : Icons.sentiment_dissatisfied,
              size: 100,
              color: isPassing ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 20),
            Text(
              isPassing ? "¡Felicidades, Módulo Dominado!" : "¡Sigue Practicando!",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isPassing ? Colors.green.shade700 : Colors.red.shade700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              "Tu puntuación: $_score de $totalQuestions",
              style: const TextStyle(fontSize: 20, color: Colors.black87),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _resetQuiz,
              icon: const Icon(Icons.refresh),
              label: const Text("Repetir Quiz", style: TextStyle(fontSize: 18)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 5,
              ),
            ),
            const SizedBox(height: 15),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Volver a Términos", style: TextStyle(color: _primaryColor, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // 📝 Widget principal del quiz
  Widget _buildQuizContent() {
    final currentQuestion = _quizQuestions[_currentQuestionIndex];
    final totalQuestions = _quizQuestions.length;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Indicador de Progreso
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              "Pregunta ${_currentQuestionIndex + 1} de $totalQuestions",
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
          
          // Tarjeta de Pregunta
          Card(
            color: _cardColor, // Asumiendo _cardColor = Colors.white
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const Text(
                    "¿Cuál es el significado o traducción de...?",
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    currentQuestion.wordEs,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.deepPurple.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Opciones de Respuesta
          Expanded(
            child: ListView.builder(
              itemCount: currentQuestion.answerOptions.length,
              itemBuilder: (context, index) {
                final optionText = currentQuestion.answerOptions[index];
                final bool isSelected = optionText == _selectedAnswer;
                
                // Determinar el color y el icono
                Color color;
                IconData? icon;
                if (_selectedAnswer != null) {
                  if (optionText == _correctAnswer) {
                    color = Colors.green;
                    icon = Icons.check_circle;
                  } else if (isSelected) {
                    color = Colors.red;
                    icon = Icons.cancel;
                  } else {
                    color = Colors.grey.shade300; // Deshabilitar opciones no seleccionadas
                  }
                } else {
                  color = Colors.white; // Opción normal sin seleccionar
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: AnswerButton(
                    text: optionText,
                    color: color,
                    icon: icon,
                    onTap: _selectedAnswer == null 
                        ? () => _answerQuestion(optionText) 
                        : null, // Deshabilitar si ya se respondió
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// 📦 Widget de botón de respuesta personalizado
class AnswerButton extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  const AnswerButton({
    required this.text,
    required this.color,
    this.icon,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: color == Colors.white ? Colors.grey.shade300 : color, width: 2),
        ),
        color: onTap == null && color != Colors.white ? color.withOpacity(0.1) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: onTap == null && color != Colors.white ? color : Colors.black87,
                  ),
                ),
              ),
              if (icon != null)
                Icon(icon, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

// Nota: Asumiendo que _cardColor es Colors.white o similar para la funcionalidad del botón.
const Color _cardColor = Colors.white;