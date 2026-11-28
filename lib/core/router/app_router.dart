import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/voice/presentation/screens/voice_assistant_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'voice-assistant',
      pageBuilder: (context, state) => const MaterialPage(
        child: VoiceAssistantScreen(),
      ),
    ),
  ],
);

