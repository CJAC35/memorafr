// ** ESTILOS GLOBALES - Simula un archivo 'theme_config.dart' **
import 'package:flutter/material.dart';

// Paleta de colores educativos y profesionales
const Color kPrimaryColor = Colors.deepPurple;
const Color kAccentColor = Colors.amber;
const Color kBackgroundColor = Color(0xFFF0F0F5);
const Color kCardColor = Colors.white;

// Estilos de texto
const TextStyle kAppTitleStyle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.bold,
  color: Colors.white,
);
const TextStyle kListTitleStyle = TextStyle(
  fontWeight: FontWeight.bold,
  fontSize: 18,
  color: Colors.black87,
);
const TextStyle kSubtitleStyle = TextStyle(
  color: Colors.grey,
  fontStyle: FontStyle.italic,
  fontSize: 15,
);

// Formas y Elevación
const BorderRadius kCardBorderRadius = BorderRadius.all(Radius.circular(15));
const double kCardElevation = 4.0;