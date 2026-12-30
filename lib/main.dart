import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'routing/app_router.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supabaseUrl.isNotEmpty != _supabasePublishableKey.isNotEmpty) {
    throw StateError(
      'SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY harus diisi bersama-sama.',
    );
  }
  if (_supabaseUrl.isNotEmpty) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
    );
  }

  final client = _supabaseUrl.isEmpty ? null : Supabase.instance.client;
  runApp(MyApp(supabaseClient: client));
}

class MyApp extends StatefulWidget {
  const MyApp({this.supabaseClient, super.key});

  final SupabaseClient? supabaseClient;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    _state = AppState(supabaseClient: widget.supabaseClient);
    unawaited(_state.restoreSession());
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'KlikMeja',
    debugShowCheckedModeBanner: false,
    theme: buildKmTheme(),
    home: AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        final app = AppRouter(state: _state);
        return ColoredBox(
          color: KmColors.wash,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 600) {
                return app;
              }
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: app,
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
