import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddListDialog extends StatefulWidget {
  final String userId;
  final String? docId;       // Para editar lista existente
  final String? initialName; // Nombre inicial si se va a editar

  const AddListDialog({
    super.key,
    required this.userId,
    this.docId,
    this.initialName,
  });

  @override
  _AddListDialogState createState() => _AddListDialogState();
}

class _AddListDialogState extends State<AddListDialog> {
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.docId == null ? "Nueva lista" : "Editar lista"),
      content: TextField(
        controller: _nameController,
        decoration: const InputDecoration(labelText: "Nombre de la lista"),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_nameController.text.isNotEmpty) {
              final listsRef = FirebaseFirestore.instance
                  .collection("users")
                  .doc(widget.userId)
                  .collection("lists");

              if (widget.docId == null) {
                // Crear nueva lista
                await listsRef.add({"name": _nameController.text});
              } else {
                // Editar lista existente
                await listsRef.doc(widget.docId).set({"name": _nameController.text});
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
