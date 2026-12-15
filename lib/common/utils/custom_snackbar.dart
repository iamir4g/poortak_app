import 'package:material_ui/material_ui.dart';

class CustomSnackBar {
  static showSnack(context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        message,
        style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontFamily: "Vazir"),
      ),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
    ));
  }
}
