import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bubbleshooter/data/services/hive_service.dart';
import 'package:bubbleshooter/ui/core/theme/app_theme.dart';
import 'package:bubbleshooter/ui/providers.dart';
import 'package:bubbleshooter/ui/features/home/views/home_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hiveService = HiveService();
  await hiveService.init();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  runApp(
    ProviderScope(
      overrides: [
        hiveServiceProvider.overrideWithValue(hiveService),
      ],
      child: const BubbleShooterApp(),
    ),
  );
}

class BubbleShooterApp extends ConsumerWidget {
  const BubbleShooterApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skin = ref.watch(currentSkinProvider);

    return MaterialApp(
      title: 'Bubble Shooter',
      theme: AppTheme.fromSkin(skin),
      home: const HomeView(),
      debugShowCheckedModeBanner: false,
    );
  }
}
