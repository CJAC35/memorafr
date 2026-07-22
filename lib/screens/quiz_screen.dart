import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- Constantes de Estilo (Consistentes con las pantallas anteriores) ---
const Color _primaryColor = Colors.deepPurple; // Color temático principal
const Color _accentColor = Colors.amber; // Color de acento para botones
const Color _backgroundColor = Color(0xFFF0F0F5); // Fondo claro y suave
const TextStyle _appBarTextStyle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.bold,
  color: Colors.white,
);

// 📚 Nombre de clase original: QuizScreen
class QuizScreen extends StatefulWidget {
  final String listId;
  final String listName;

  const QuizScreen({
    super.key,
    required this.listId,
    required this.listName,
  });

  @override
  // Nombre de estado original: _QuizScreenState
  State<QuizScreen> createState() => _QuizScreenState();
}

// Nombre de estado original: _QuizScreenState
class _QuizScreenState extends State<QuizScreen> {
  List<Map<String, dynamic>> words = [];
  int currentIndex = 0;
  bool showAnswer = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadWords();
  }

  Future<void> loadWords() async {
    final user = FirebaseAuth.instance.currentUser!;
    final snapshot = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .collection("lists")
        .doc(widget.listId)
        .collection("words")
        .get();

    setState(() {
      words = snapshot.docs.map((doc) {
        return {
          "es": doc["es"],
          "en": doc["en"],
        };
      }).toList();

      words.shuffle(Random());
      isLoading = false;
    });
  }

  void nextWord() {
    setState(() {
      // Manejo de fin del módulo
      if (currentIndex == words.length - 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("¡Módulo completado! Reiniciando el estudio."),
            action: SnackBarAction(
              label: 'Reiniciar', 
              onPressed: () {
                setState(() {
                  words.shuffle(Random());
                  currentIndex = 0;
                });
              },
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        currentIndex = 0; // Reinicia para continuar el estudio cíclico
      } else {
        currentIndex++;
      }
      showAnswer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Título consistente
    final appBarTitle = "Flashcards: ${widget.listName}";

    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(appBarTitle, style: _appBarTextStyle),
          backgroundColor: _primaryColor,
        ),
        body: Center(child: CircularProgressIndicator(color: _primaryColor)),
      );
    }

    if (words.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(appBarTitle, style: _appBarTextStyle),
          backgroundColor: _primaryColor,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              "Tu módulo está vacío. Agrega términos para comenzar a estudiar. 📘",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    final currentWord = words[currentIndex];
    // Indicador de progreso (ej. 5/15)
    final progressText = "${currentIndex + 1} de ${words.length}";

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text(appBarTitle, style: _appBarTextStyle.copyWith(fontSize: 18)),
        backgroundColor: _primaryColor,
        elevation: 4,
        centerTitle: false,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Text(
                progressText,
                style: _appBarTextStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w400),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // --- Tarjeta de Estudio (Flashcard) ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 250),
                  padding: const EdgeInsets.all(40.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        // Lado de la pregunta
                        showAnswer ? "Traducción (ES):" : "Término (EN):",
                        style: TextStyle(
                          fontSize: 18, 
                          color: _primaryColor.withOpacity(0.7), 
                          fontWeight: FontWeight.w500
                        ),
                      ),
                      const SizedBox(height: 15),
                      // La palabra o respuesta grande
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (Widget child, Animation<double> animation) {
                          return ScaleTransition(scale: animation, child: child);
                        },
                        child: Text(
                          // La palabra clave se mantiene en español/inglés dependiendo de si la respuesta está mostrada
                          key: ValueKey<String>(showAnswer ? currentWord["es"] : currentWord["en"]),
                          showAnswer ? currentWord["es"] : currentWord["en"],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 34, 
                            fontWeight: FontWeight.bold,
                            color: showAnswer ? _primaryColor : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // --- Botones de Interacción ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 20.0),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          showAnswer = true;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentColor,
                        foregroundColor: Colors.black87,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 5,
                      ),
                      icon: const Icon(Icons.visibility),
                      label: const Text(
                        "REVELAR SIGNIFICADO",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: showAnswer ? nextWord : null, // Solo se puede avanzar si la respuesta se mostró
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 5,
                      ).copyWith(
                        // Desactivar el botón si la respuesta no ha sido revelada
                        backgroundColor: MaterialStateProperty.resolveWith<Color>(
                          (Set<MaterialState> states) {
                            if (states.contains(MaterialState.disabled)) {
                              return _primaryColor.withOpacity(0.5);
                            }
                            return _primaryColor;
                          },
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(
                        currentIndex == words.length - 1 ? "FINALIZAR MÓDULO" : "CONTINUAR AL SIGUIENTE",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}