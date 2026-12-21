import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'profile_screen.dart';
import 'garden_screen.dart';

class _HomeData {
  final List<Map<String, dynamic>> rows;
  final bool admin;
  _HomeData(this.rows, this.admin);
}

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
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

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

  /// роль admin: документ в коллекции admins с id = email
  Future<bool> _checkAdmin() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return false;
    final doc = await FirebaseFirestore.instance
        .collection('admins')
        .doc(email)
        .get();
    return doc.exists;
  }

  Future<_HomeData> _load() async {
    final rows = await _fetchUsers();
    final admin = await _checkAdmin();
    return _HomeData(rows, admin);
  }

  /// УДАЛЕНИЕ ЗАПИСИ (только для роли admin)
  Future<void> _deleteUser(String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Удалить запись?'),
        content: Text(name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await FirebaseFirestore.instance.collection('users').doc(id).delete();
    if (mounted) setState(() => _future = _load());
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
          IconButton(
            icon: const Icon(Icons.local_florist),
            tooltip: 'Мой цветочек',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GardenScreen()),
              );
            },
          ),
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
            child: FutureBuilder<_HomeData>(
              future: _future,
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
                final rows = snapshot.data?.rows ?? [];
                final isAdmin = snapshot.data?.admin ?? false;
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
                      trailing: isAdmin
                          ? IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteUser(
                                r['id'].toString(),
                                r['username']?.toString() ?? '',
                              ),
                            )
                          : null,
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
