import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'profile_screen.dart';

/// Главный экран: список пользователей из Firestore (FutureBuilder + gif
/// при загрузке), форма записи (add) и переход на профиль (Navigator).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();

  /// ЧТЕНИЕ ИЗ FIRESTORE
  Future<List<Map<String, dynamic>>> _fetchUsers() async {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .orderBy('username')
        .get();
    return snap.docs
        .map((d) => {'id': d.id, ...Map<String, dynamic>.from(d.data())})
        .toList();
  }

  /// ЗАПИСЬ В FIRESTORE
  Future<void> _addUser() async {
    final username = _username.text.trim();
    final password = _password.text.trim();
    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполни оба поля')),
      );
      return;
    }
    await FirebaseFirestore.instance
        .collection('users')
        .add({'username': username, 'password': password});
    _username.clear();
    _password.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Добавлено: $username')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Пользователи'),
        actions: [
          // НАВИГАЦИЯ ЧЕРЕЗ NAVIGATOR
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'Профиль',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            // ЧТЕНИЕ ИЗ БД ЧЕРЕЗ FUTUREBUILDER, а пока грузится — gif
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Center(
                    child: Image.asset(
                      'assets/loading.gif',
                      width: 120,
                      height: 120,
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Ошибка: ${snapshot.error}'));
                }
                final rows = snapshot.data ?? [];
                if (rows.isEmpty) {
                  return const Center(child: Text('Пользователей пока нет'));
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: const Icon(Icons.account_circle),
                      title: Text(r['username']?.toString() ?? ''),
                      subtitle: Text('пароль: ${r['password'] ?? ''}'),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _username,
                    decoration: const InputDecoration(labelText: 'Username'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _password,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _addUser, child: const Text('OK')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}