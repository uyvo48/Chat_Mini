import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_user.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../chat/presentation/pages/chat_rooms_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) {
        return previous.status != current.status && current.hasFailure;
      },
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.errorMessage ?? 'Khong the dang xuat.'),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chat Mini'),
          actions: [
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                return IconButton(
                  tooltip: 'Dang xuat',
                  onPressed: state.isSubmitting
                      ? null
                      : () {
                          context
                              .read<AuthBloc>()
                              .add(const AuthSignOutRequested());
                        },
                  icon: const Icon(Icons.logout),
                );
              },
            ),
          ],
        ),
        body: ChatRoomsPage(currentUser: user),
      ),
    );
  }
}
