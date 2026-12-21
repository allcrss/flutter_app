import 'package:flutter/material.dart';

/// Тёмный фон с узором меча (assets/sword-bg.jpg).
const BoxDecoration bgDeco = BoxDecoration(
  color: Color(0xFF0D0B08),
  image: DecorationImage(
    image: AssetImage('assets/sword-bg.jpg'),
    fit: BoxFit.cover,
    opacity: 0.55,
  ),
);