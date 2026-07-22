import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../screens/quiz_screen.dart';
import '../screens/written_quiz_screen.dart'; // Importamos la nueva pantalla de examen escrito
import '../screens/option_quiz_screen.dart';
import '../widgets/add_word_dialog.dart';

// --- Constantes de Estilo (Ajustadas al tema 'deepPurple' educativo) ---
const Color _primaryColor = Colors.deepPurple; // Color temático principal
const Color _accentColor = Colors.amber; // Color de acento para botones (amarillo/naranja de aprendizaje)
const Color _backgroundColor = Color(0xFFF0F0F5); // Fondo claro y suave
const Color _cardColor = Colors.white;
const TextStyle _appBarTextStyle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.bold,
  color: Colors.white,
);
const BorderRadius _cardBorderRadius = BorderRadius.all(Radius.circular(15)); // Borde más redondeado

// 📚 Nombre de clase original: WordListScreen
class WordListScreen extends StatelessWidget {
  final String listId;
  final String listName;

  const WordListScreen({
    super.key,
    required this.listId,
    required this.listName,
  });

  // 🗑️ NUEVA FUNCIÓN: Lógica de Confirmación de Eliminación de Palabra
  void _showDeleteConfirmationDialog(
    BuildContext context, 
    String docId, 
    String word, 
    CollectionReference wordsRef
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: Text("¿Estás seguro de que quieres eliminar el término **'$word'**? Esta acción no se puede deshacer."),
        actions: <Widget>[
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () {
              Navigator.of(context).pop(); // Cierra el diálogo
            },
          ),
          ElevatedButton(
            // El botón de confirmación será rojo para alertar sobre la acción
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Eliminar", style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () async {
              // 1. Eliminar el documento de la palabra
              await wordsRef.doc(docId).delete();
              
              // 2. Cerrar el diálogo
              Navigator.of(context).pop(); 
              
              // Opcional: Mostrar un Snackbar para confirmar la eliminación
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Término '$word' eliminado con éxito."),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final wordsRef = FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid) 
        .collection("lists")
        .doc(listId)
        .collection("words");

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        // Título más enfocado en el aprendizaje.
        title: Text(
          "Términos del Módulo: ${listName.length > 20 ? listName.substring(0, 17) + '...' : listName}",
          style: _appBarTextStyle.copyWith(fontSize: 18),
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: _primaryColor,
        elevation: 4,
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: wordsRef.snapshots(),
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];
              // La opción de examen requiere al menos 2 palabras (término y respuesta)
              final hasEnoughWords = docs.length >= 2;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: PopupMenuButton<String>(
                  enabled: hasEnoughWords,
                  onSelected: (value) {
                    if (value == "flashcard") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(listId: listId, listName: listName),
                        ),
                      );
                    } else if (value == "option_quizz") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizQuestionScreen(listId: listId, listName: listName),
                        ),
                      );
                    } else if (value == "written") {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WrittenQuizScreen(listId: listId, listName: listName),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: "flashcard",
                      child: Row(
                        children: [
                          Icon(Icons.flash_on, color: _primaryColor),
                          SizedBox(width: 8),
                          Text("Flashcards (Repaso)"),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: "option_quizz",
                      child: Row(
                        children: [
                          Icon(Icons.flash_on, color: _primaryColor),
                          SizedBox(width: 8),
                          Text("Opción múltiple"),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: "written",
                      child: Row(
                        children: [
                          Icon(Icons.edit_note, color: _primaryColor),
                          SizedBox(width: 8),
                          Text("Examen Escrito"),
                        ],
                      ),
                    ),
                  ],
                  icon: Icon(
                    Icons.school, // Ícono principal para estudio
                    color: hasEnoughWords ? _accentColor : Colors.grey.shade400,
                  ),
                  tooltip: hasEnoughWords
                    ? "Selecciona un modo de estudio"
                    : "Necesitas al menos 2 términos para estudiar.",
                ),
              );
            }
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: wordsRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: _primaryColor));
          }
          if (snapshot.hasError) return const Center(child: Text("Error al cargar términos"));

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  "¡Añade tus primeros términos! Presiona '+' para ingresar la palabra y su significado. ✍️",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12.0),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final docId = doc.id; // Obtenemos el ID del documento
              final es = doc["es"] ?? "Término (ES)";
              final en = doc["en"] ?? "Definition (EN)";

              return Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Card(
                  color: _cardColor,
                  elevation: 4, // Mayor elevación para sensación de "tarjeta"
                  shape: const RoundedRectangleBorder(borderRadius: _cardBorderRadius),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    
                    // Ícono de "Flashcard" o "Libro"
                    leading: Icon(Icons.flash_on, color: _accentColor), 
                    
                    // Palabra en negrita (El término a aprender)
                    title: Text(
                      es, 
                      style: const TextStyle(
                        fontWeight: FontWeight.w800, 
                        fontSize: 18, 
                        color: Colors.black87
                      ),
                    ),
                    
                    // Traducción/Definición (El contenido de la tarjeta)
                    subtitle: Text(
                      en, 
                      style: const TextStyle(
                        fontStyle: FontStyle.normal, 
                        fontSize: 16, 
                        color: Colors.grey
                      ),
                    ),
                    
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == "editar") {
                          showDialog(
                            context: context,
                            builder: (context) => AddWordDialog(
                              listId: listId,
                              docId: docId,
                              initialEs: es,
                              initialEn: en,
                            ),
                          );
                        } else if (value == "eliminar") {
                            // ✅ Llama a la función de confirmación
                            _showDeleteConfirmationDialog(
                              context, 
                              docId, 
                              es, 
                              wordsRef
                            );
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                            value: "editar", 
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 20),
                                SizedBox(width: 8),
                                Text("Editar Término")
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: "eliminar", 
                            child: Row(
                              children: [
                                Icon(Icons.delete, size: 20, color: Colors.red),
                                SizedBox(width: 8),
                                Text("Eliminar Término")
                              ],
                            ),
                          ),
                      ],
                      icon: const Icon(Icons.more_vert, color: Colors.grey),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      // Botón flotante para añadir una nueva palabra.
      floatingActionButton: FloatingActionButton(
        heroTag: "addWordBtn",
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AddWordDialog(listId: listId),
          );
        },
        backgroundColor: _accentColor,
        foregroundColor: Colors.black,
        child: const Icon(Icons.add),
      ),
    );
  }
}