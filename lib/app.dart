import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'state/reminders_provider.dart';
import 'ui/home_page.dart';

class RemindMeApp extends ConsumerStatefulWidget {
  const RemindMeApp({super.key});

  @override
  ConsumerState<RemindMeApp> createState() => _RemindMeAppState();
}

class _RemindMeAppState extends ConsumerState<RemindMeApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appStateProvider.notifier).init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final seed = const Color(0xFF4F8CFF);
    return MaterialApp(
      title: '提醒助手',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomePage(),
    );
  }
}
