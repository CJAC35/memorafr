import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; // Necesitas agregar intl: ^0.18.1 a tu pubspec.yaml

// --- Constantes de Estilo (Consistentes) ---
const Color kPrimaryColor = Colors.deepPurple;
const Color kBackgroundColor = Color(0xFFF0F0F5);
const TextStyle kAppTitleStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white);
const BorderRadius kCardBorderRadius = BorderRadius.all(Radius.circular(15));
const double kCardElevation = 4.0;

class UserProgressScreen extends StatelessWidget {
  const UserProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    // 📊 Referencia a la colección de resultados
    final resultsRef = FirebaseFirestore.instance
        .collection("users").doc(user.uid)
        .collection("results")
        // Ordenamos por fecha descendente para ver los más recientes primero
        .orderBy('timestamp', descending: true);

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text("Mi Historial de Estudio 📈", style: kAppTitleStyle),
        backgroundColor: kPrimaryColor,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: resultsRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: kPrimaryColor));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error al cargar historial: ${snapshot.error}"));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  "Aún no tienes resultados. ¡Completa un examen para ver tu historial!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12.0),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final listName = data['listName'] ?? 'Módulo Desconocido';
              final type = data['type'] == 'written' ? 'Examen Escrito' : 'Flashcards';
              final score = data['scorePercentage']?.toStringAsFixed(1) ?? 'N/A';
              final correct = data['correct'] ?? 0;
              final total = data['total'] ?? 0;
              final timestamp = data['timestamp'] as Timestamp?;
              
              String dateString = 'Fecha desconocida';
              if (timestamp != null) {
                final date = timestamp.toDate();
                dateString = DateFormat('dd MMM yyyy - HH:mm').format(date);
              }

              return Card(
                elevation: kCardElevation,
                margin: const EdgeInsets.only(bottom: 10),
                shape: const RoundedRectangleBorder(borderRadius: kCardBorderRadius),
                child: ListTile(
                  leading: Icon(
                    data['type'] == 'written' ? Icons.edit_note_outlined : Icons.flash_on, 
                    color: kPrimaryColor, 
                    size: 30,
                  ),
                  title: Text(listName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text("$type | $dateString"),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("$score%", style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        fontSize: 18, 
                        color: double.tryParse(score) != null && double.parse(score) >= 70 ? Colors.green.shade700 : Colors.red.shade700
                      )),
                      Text("$correct/$total Correctas", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}