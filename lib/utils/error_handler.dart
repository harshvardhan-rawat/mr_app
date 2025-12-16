import 'package:flutter/material.dart';

class ErrorHandler {
  static void showError(BuildContext context, String message,
      {String title = "Error"}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(color: Colors.red)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  static void showSnackBar(BuildContext context, String message,
      {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  static String getReadableError(dynamic error) {
    if (error.toString().contains("network")) {
      return "Please check your internet connection.";
    }
    if (error.toString().contains("permission")) {
      return "You don't have permission to perform this action.";
    }
    // Add more specific error parsing here
    return error.toString().replaceAll("Exception: ", "");
  }
}

