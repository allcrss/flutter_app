import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'bg.dart';

/// Экран авторизации: email/password + вход через Google и GitHub.
///
/// Google на Android — через google_sign_in (нужен SHA-1 в консоли Firebase),
/// Google/GitHub на вебе — через провайдеры Firebase (signInWithProvider).
/// GitHub на Android требует отдельной настройки OAuth-приложения,
/// поэтому там пока заглушка (см. README).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = false;
  bool _busy = false;
  String? _message;

  final _email = TextEditingController();
  final _password = TextEditingController();

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final auth = FirebaseAuth.instance;
    try {
      if (_isSignUp) {
        await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        // событие для пуша админу
        await FirebaseFirestore.instance.collection('signup_events').add({
          'email': _email.text.trim(),
          'source': 'android',
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          setState(() => _message = 'Регистрация прошла!');
        }
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (e) {
      if (mounted) setState(() => _message = 'Ошибка: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
      } else {
        final account = await GoogleSignIn().signIn();
        if (account != null) {
          final auth = await account.authentication;
          final credential = GoogleAuthProvider.credential(
            idToken: auth.idToken,
            accessToken: auth.accessToken,
          );
          await FirebaseAuth.instance.signInWithCredential(credential);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _message = 'Ошибка Google: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGithub() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithProvider(GithubAuthProvider());
      } else {
        setState(() => _message =
            'GitHub OAuth на Android требует настройки OAuth-приложения '
            '(client id + redirect). На веб-версии работает через провайдер Firebase.');
      }
    } catch (e) {
      if (mounted) setState(() => _message = 'Ошибка GitHub: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Авторизация')),
      body: Container(
        decoration: bgDeco,
        child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isSignUp ? 'Регистрация' : 'Вход',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Пароль'),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: Text(_isSignUp ? 'Зарегистрироваться' : 'Войти'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _isSignUp = !_isSignUp;
                          _message = null;
                        }),
                child: Text(_isSignUp
                    ? 'Уже есть аккаунт? Войти'
                    : 'Нет аккаунта? Зарегистрироваться'),
              ),
              if (_message != null) ...[
                const SizedBox(height: 8),
                Text(
                  _message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 24),
              const Text('или войдите через:'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _signInWithGithub,
                    icon: const Icon(Icons.code),
                    label: const Text('GitHub'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _signInWithGoogle,
                    icon: const Icon(Icons.g_mobiledata),
                    label: const Text('Google'),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
