import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/word_list_screen.dart';
import '../widgets/add_list_dialog.dart';

// --- Constantes de Estilo Profesional (Adaptadas) ---
const Color kPrimaryColor = Colors.deepPurple;
const Color kSecondaryColor = Color(0xFF5E35B1);
const Color kBackgroundColor = Colors.white;
const TextStyle kAppTitleStyle = TextStyle(
  fontSize: 20, 
  fontWeight: FontWeight.w600,
  color: Colors.white
);
const TextStyle kListTitleStyle = TextStyle(
  fontWeight: FontWeight.w700, 
  fontSize: 17, 
  color: Colors.black87
);
const BorderRadius kCardBorderRadius = BorderRadius.all(Radius.circular(10));
const double kCardElevation = 2.0; 


class VocabularyListScreen extends StatelessWidget {
  const VocabularyListScreen({super.key});

  // 🗑️ LÓGICA DE CONFIRMACIÓN DE ELIMINACIÓN
  void _showDeleteConfirmationDialog(
    BuildContext context, 
    String listId, 
    String listName, 
    CollectionReference listsRef
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: Text("¿Estás seguro de que quieres eliminar el módulo '$listName' y todos sus términos? Esta acción no se puede deshacer."),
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
            child: const Text("Eliminar"),
            onPressed: () async {
              // 1. Eliminar el documento de la lista
              await listsRef.doc(listId).delete();
              
              // 2. Cerrar el diálogo
              Navigator.of(context).pop(); 
              
              // Opcional: Mostrar un Snackbar para confirmar la eliminación
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Módulo '$listName' eliminado con éxito."),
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
    
    final listsRef = FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .collection("lists");

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text("Tus Módulos de Estudio", style: kAppTitleStyle),
        backgroundColor: kPrimaryColor,
        elevation: 0,
        actions: [
          Tooltip(
            message: "Cerrar sesión",
            child: IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: listsRef.snapshots(), 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: kPrimaryColor));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error al cargar módulos: ${snapshot.error}"));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  "¡Es hora de crear tu primer Módulo! Presiona el botón 'Nuevo Módulo' para empezar a aprender. ✍️",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final listName = doc["name"] ?? "Módulo sin título";
              final listId = doc.id;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0), 
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WordListScreen(
                          listId: doc.id,
                          listName: listName,
                        ),
                      ),
                    );
                  },
                  child: Card(
                    elevation: kCardElevation,
                    shape: RoundedRectangleBorder(
                      borderRadius: kCardBorderRadius,
                      side: BorderSide(color: Colors.grey.shade200, width: 1), 
                    ),
                    
                    child: StreamBuilder<QuerySnapshot>(
                      stream: listsRef.doc(listId).collection("words").snapshots(),
                      builder: (context, countSnapshot) {
                        final wordCount = countSnapshot.data?.docs.length; 
                        
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: kPrimaryColor.withOpacity(0.1),
                              borderRadius: kCardBorderRadius,
                            ),
                            child: Icon(
                              Icons.book_outlined,
                              color: kPrimaryColor, 
                              size: 28,
                            ),
                          ),
                          
                          title: Text(
                            listName,
                            style: kListTitleStyle,
                          ),
                          
                          subtitle: Text(
                            wordCount == null 
                              ? "Cargando términos..." 
                              : "$wordCount ${wordCount == 1 ? 'término' : 'términos'} para estudiar",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.normal,
                              fontSize: 14,
                            ),
                          ),
                          
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == "editar") {
                                showDialog(
                                  context: context,
                                  builder: (context) => AddListDialog(
                                    userId: user.uid,
                                    docId: doc.id,
                                    initialName: listName,
                                  ),
                                );
                              } else if (value == "eliminar") {
                                // ✅ Llama a la función de confirmación en lugar de eliminar directamente
                                _showDeleteConfirmationDialog(
                                  context,
                                  listId,
                                  listName,
                                  listsRef,
                                );
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: "editar", 
                                child: Row(children: [
                                  Icon(Icons.edit, size: 20, color: kSecondaryColor), 
                                  const SizedBox(width: 8), 
                                  const Text("Renombrar Módulo")
                                ])
                              ),
                              PopupMenuItem(
                                value: "eliminar", 
                                child: Row(children: [
                                  Icon(Icons.delete, size: 20, color: Colors.red), 
                                  const SizedBox(width: 8), 
                                  const Text("Eliminar Módulo")
                                ])
                              ),
                            ],
                            icon: const Icon(Icons.more_vert, color: Colors.grey),
                          ),
                        );
                      }
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: "addListBtn",
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AddListDialog(userId: user.uid),
          );
        },
        label: const Text("Nuevo Módulo", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        icon: const Icon(Icons.add),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
    );
  }
}