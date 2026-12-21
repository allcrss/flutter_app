import 'package:flutter/material.dart';

/// Чёрный фон с лёгким цветочным узором (assets/floral_bg.png).
const BoxDecoration floralBg = BoxDecoration(
  color: Color(0xFF000000),
  image: DecorationImage(
    image: AssetImage('assets/floral_bg.png'),
    fit: BoxFit.cover,
    opacity: 0.3,
  ),
);