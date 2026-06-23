import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/desktop_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DesktopService.instance.setupWindow();
  runApp(const ProviderScope(child: RemindMeApp()));
}
