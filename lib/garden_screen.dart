import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'floral.dart';

/// Цветы, которые могут «вырасти» у пользователя.
const List<String> _flowers = ['🌷', '🌹', '🌻', '🪻', '🌼'];

/// Стадии роста: семечко → росток → трава → куст → bud → цветок.
const List<String> _stages = ['🫘', '🌱', '🌿', '🪴', '🌾', '🌸'];

/// Советы по уходу за цветами.
const List<String> _tips = [
  'Поливайте цветы по утрам — к вечеру вода успеет впитаться.',
  'Не переливайте: земля должна быть влажной, а не болотом.',
  'Ставьте цветы на рассеянный свет: прямые лучи обжигают листья.',
  'Протирайте листья влажной салфеткой — они красиво заблестят.',
  'Раз в месяц пересаживайте цветок в свежий грунт.',
  'Опрыскивайте листья водой — тропические цветы это обожают.',
  'Зимой поливайте реже: цветку нужен отдых, а не ливень.',
];

/// «Мой цветочек»: виртуальный цветок, который растёт, когда его поливают
/// (раз в день). Состояние хранится в Firestore в коллекции garden,
/// документ id = email пользователя.
class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key});

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  late final String _email;
  late int _tipIndex;
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _email = FirebaseAuth.instance.currentUser?.email ?? 'anon';
    _tipIndex = Random().nextInt(_tips.length);
    _load();
  }

  Future<void> _load() async {
    final doc =
        await FirebaseFirestore.instance.collection('garden').doc(_email).get();
    if (mounted) {
      setState(() {
        _data = doc.data();
        _loading = false;
      });
    }
  }

  Future<void> _water() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final data = _data ?? {};
    final last = (data['lastWatered'] as Timestamp?)?.toDate();
    if (last != null &&
        DateTime(last.year, last.month, last.day) == today) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Цветок уже полит сегодня 💧 Загляни завтра!')),
      );
      return;
    }
    final stage = min((data['stage'] as num? ?? -1).toInt() + 1, _stages.length - 1);
    final flower = data['flower'] ?? _flowers[Random().nextInt(_flowers.length)];
    await FirebaseFirestore.instance
        .collection('garden')
        .doc(_email)
        .set({
      'stage': stage,
      'flower': flower,
      'lastWatered': Timestamp.fromDate(today),
    });
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(stage >= _stages.length - 1
            ? 'Цветок расцвёл! $flower 🎉'
            : 'Спасибо! Цветок растёт: стадия $stage 🌱')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = (_data?['stage'] as num?)?.toInt() ?? -1;
    final flower = _data?['flower'] as String?;
    final grown = stage >= _stages.length - 1 && flower != null;
    final emoji = stage < 0
        ? '🕳️'
        : grown
            ? flower
            : _stages[stage];

    return Scaffold(
      appBar: AppBar(title: const Text('Мой цветочек 🌷')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              decoration: floralBg,
              child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // сам цветок с анимацией смены стадии
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text(
                      emoji,
                      key: ValueKey('$stage$flower'),
                      style: const TextStyle(fontSize: 96),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    stage < 0
                        ? 'Тут пока пусто — полей семечко!'
                        : grown
                            ? 'Полностью расцвёл! Красота! ✨'
                            : 'Растёт... стадия ${stage + 1} из ${_stages.length}',
                    style: const TextStyle(color: Color(0xFF8FA896)),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: stage < 0 ? 0 : (stage + 1) / _stages.length,
                      minHeight: 8,
                      backgroundColor: const Color(0xFF1A1A1A),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF22C55E)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF22C55E),
                      foregroundColor: const Color(0xFF041008),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                    ),
                    onPressed: _water,
                    icon: const Icon(Icons.local_drink),
                    label: const Text('Полить цветок 💧'),
                  ),
                  const SizedBox(height: 28),
                  // советы по уходу
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C110D),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1D2B20)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Как ухаживать за цветами',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4ADE80),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _tips[_tipIndex],
                          style: const TextStyle(color: Color(0xFFE8F5E9)),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => setState(() {
                              _tipIndex = (_tipIndex + 1) % _tips.length;
                            }),
                            icon: const Icon(
                              Icons.refresh,
                              color: Color(0xFF4ADE80),
                            ),
                            label: const Text(
                              'Ещё совет',
                              style: TextStyle(color: Color(0xFF4ADE80)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),
    );
  }
}
