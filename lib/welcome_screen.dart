import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'garden_screen.dart';
import 'profile_screen.dart';

/// Экран-приветствие после входа: аватар-инициал, роль, живой счётчик
/// записей в базе и кнопки перехода. Анимация появления — easeOutBack.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  /// роль admin: документ в коллекции admins с id = email
  Future<bool> _adminCheck() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return false;
    final doc = await FirebaseFirestore.instance
        .collection('admins')
        .doc(email)
        .get();
    return doc.exists;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ??
        (user?.email ?? 'гость').split('@').first;
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.8),
            radius: 1.3,
            colors: [Color(0xFF0A2E1A), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                builder: (context, v, child) => Opacity(
                  opacity: v.clamp(0.0, 1.0),
                  child: Transform.scale(scale: 0.8 + 0.2 * v, child: child),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // аватар с инициалом и зелёным свечением
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF16A34A), Color(0xFF4ADE80)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF22C55E).withValues(alpha: 0.45),
                            blurRadius: 32,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF041008),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Привет, $name! 👋',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFEAFFF3),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<bool>(
                      future: _adminCheck(),
                      builder: (context, snap) {
                        final admin = snap.data ?? false;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: admin
                                ? const Color(0xFF0D2417)
                                : const Color(0xFF1A1A1A),
                            border: Border.all(
                              color: admin
                                  ? const Color(0xFF22C55E).withValues(alpha: 0.35)
                                  : const Color(0xFF333333),
                            ),
                          ),
                          child: Text(
                            admin ? 'роль: admin ⚡' : 'роль: user',
                            style: TextStyle(
                              color: admin
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF9CA3AF),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    // живой счётчик записей в базе
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .snapshots(),
                      builder: (context, snap) {
                        final n = snap.data?.docs.length;
                        return Text(
                          n == null ? '...' : 'В базе сейчас: $n',
                          style: const TextStyle(
                            color: Color(0xFF8FA896),
                            fontSize: 15,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        foregroundColor: const Color(0xFF041008),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const HomeScreen()),
                        );
                      },
                      icon: const Icon(Icons.groups),
                      label: const Text('Открыть список пользователей'),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ProfileScreen()),
                        );
                      },
                      icon: const Icon(
                        Icons.person,
                        color: Color(0xFF4ADE80),
                      ),
                      label: const Text(
                        'Профиль',
                        style: TextStyle(color: Color(0xFF4ADE80)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const GardenScreen()),
                        );
                      },
                      icon: const Icon(
                        Icons.local_florist,
                        color: Color(0xFF4ADE80),
                      ),
                      label: const Text(
                        'Мой цветочек 🌷',
                        style: TextStyle(color: Color(0xFF4ADE80)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
