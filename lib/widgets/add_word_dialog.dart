import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddWordDialog extends StatefulWidget {
  final String listId;
  final String? docId; // Para editar palabra existente
  final String? initialEs;
  final String? initialEn;

  const AddWordDialog({
    super.key,
    required this.listId,
    this.docId,
    this.initialEs,
    this.initialEn,
  });

  @override
  _AddWordDialogState createState() => _AddWordDialogState();
}

class _AddWordDialogState extends State<AddWordDialog> {
  late TextEditingController _esController;
  late TextEditingController _enController;

  @override
  void initState() {
    super.initState();
    _esController = TextEditingController(text: widget.initialEs ?? "");
    _enController = TextEditingController(text: widget.initialEn ?? "");
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return AlertDialog(
      title: Text(widget.docId == null ? "Nueva palabra" : "Editar palabra"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _esController,
            decoration: const InputDecoration(labelText: "Español"),
          ),
          TextField(
            controller: _enController,
            decoration: const InputDecoration(labelText: "Inglés"),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_esController.text.isNotEmpty && _enController.text.isNotEmpty) {
              final wordsRef = FirebaseFirestore.instance
                  .collection("users")
                  .doc(user.uid)
                  .collection("lists")
                  .doc(widget.listId)
                  .collection("words");

              if (widget.docId == null) {
                // Crear nueva palabra
                await wordsRef.add({
                  "es": _esController.text,
                  "en": _enController.text,
                });
              } else {
                // Editar palabra existente
                await wordsRef.doc(widget.docId).set({
                  "es": _esController.text,
                  "en": _enController.text,
                });
              }
              Navigator.pop(context);
            }
          },
          child: const Text("Guardar"),
        ),
      ],
    );
  }
}
