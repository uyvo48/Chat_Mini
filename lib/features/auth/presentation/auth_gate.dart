import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/app_user.dart';
import '../domain/usecases/listen_auth_state.dart';
import 'pages/auth_page.dart';
import 'pages/home_page.dart';
import 'pages/splash_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.authStateChanges});

  final Stream<AppUser?>? authStateChanges;

  @override
  Widget build(BuildContext context) {
    final stream = authStateChanges ?? context.read<ListenAuthState>()();

    return StreamBuilder<AppUser?>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashPage();
        }

        final user = snapshot.data;
        if (user == null) {
          return const AuthPage();
        }

        return HomePage(user: user);
      },
    );
  }
}
