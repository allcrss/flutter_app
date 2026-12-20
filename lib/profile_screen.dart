import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Экран профиля — цель навигации Navigator из HomeScreen.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person, size: 64),
            const SizedBox(height: 8),
            Text(user?.email ?? '—'),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
              },
              child: const Text('Выйти'),
            ),
          ],
        ),
      ),
    );
  }
}