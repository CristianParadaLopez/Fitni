import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color verde = Color(0xFF4CAF50);
  static const Color amarillo = Color(0xFFFFC107);
  static const Color rojo = Color(0xFFE53935);
  static const Color surface = Color(0xFF1E1E1E);
  static const Color background = Color(0xFF121212);
}

Color stoplightColorHighIsGood(int value) {
  if (value >= 7) return AppColors.verde;
  if (value >= 4) return AppColors.amarillo;
  return AppColors.rojo;
}

Color stoplightColorHighIsBad(num value) {
  if (value >= 7) return AppColors.rojo;
  if (value >= 4) return AppColors.amarillo;
  return AppColors.verde;
}

Color stoplightCargaSemanal(num carga) {
  if (carga >= 4 && carga <= 6) return AppColors.verde;
  if (carga > 8) return AppColors.rojo;
  return AppColors.amarillo;
}
