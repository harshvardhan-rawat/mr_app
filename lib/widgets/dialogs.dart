import 'package:flutter/material.dart';

Future<void> showInputDialog(
    BuildContext context, String title, Function(String) onConfirm,
    {String? initialValue}) async {
  final controller = TextEditingController(text: initialValue);
  await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
            title: Text(title),
            content: TextField(
                controller: controller,
                autofocus: true,
                decoration:
                    const InputDecoration(border: OutlineInputBorder())),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("Cancel")),
              ElevatedButton(
                  onPressed: () {
                    if (controller.text.trim().isNotEmpty) {
                      onConfirm(controller.text.trim());
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text("Save"))
            ],
          ));
}
