import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';

class ChiefApp extends ConsumerWidget {
  const ChiefApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return Sizer(
      builder: (context, orientation, screenType) {
        return MaterialApp.router(
          title: 'Chief',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          routerConfig: router,
        );
      },
    );
  }
}
