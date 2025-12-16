import 'package:flutter/material.dart';

Future<void> showInputDialog(
    BuildContext context, String title, Function(String) onConfirm,
    {String? initialValue}) async {
  final controller = TextEditingController(text: initialValue);
  await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            content: _DialogTextField(controller: controller),
            actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text("Cancel",
                      style: TextStyle(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600))),
              ElevatedButton(
                  onPressed: () {
                    if (controller.text.trim().isNotEmpty) {
                      onConfirm(controller.text.trim());
                      Navigator.pop(ctx);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B58EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Save",
                      style: TextStyle(fontWeight: FontWeight.bold)))
            ],
          ));
}

class _DialogTextField extends StatefulWidget {
  final TextEditingController controller;
  const _DialogTextField({required this.controller});

  @override
  State<_DialogTextField> createState() => _DialogTextFieldState();
}

class _DialogTextFieldState extends State<_DialogTextField> {
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color:
                  _isFocused ? const Color(0xFF5B58EB) : Colors.grey.shade300,
              width: _isFocused ? 1.5 : 1.0)),
      child: TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          autofocus: true,
          maxLines: 1,
          textAlignVertical: TextAlignVertical.center,
          cursorColor: const Color(0xFF5B58EB),
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: Color(0xFF1A1F36)),
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            focusedBorder: InputBorder.none, // Ensure no inner border
            enabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            hintText: "Enter details...",
            hintStyle: TextStyle(color: Colors.grey.shade400),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          )),
    );
  }
}

