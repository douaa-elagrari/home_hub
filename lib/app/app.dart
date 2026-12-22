import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/favorite_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/sync/sync_engine.dart';
import '../features/auth/cubit/session_cubit.dart';
import '../features/catalog/cubit/favorites_cubit.dart';
import '../features/settings/cubit/settings_cubit.dart';
import 'di.dart';
import 'navigation.dart';
import 'router.dart';

class HomeHubApp extends StatelessWidget {
  const HomeHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SettingsCubit(sl<SharedPreferences>())),
        BlocProvider(create: (_) => SessionCubit(sl<AuthRepository>(), sl<ProfileRepository>(), sl<SyncEngine>())),
        BlocProvider(
          create: (context) {
            final session = context.read<SessionCubit>();
            return FavoritesCubit(
              sl<FavoriteRepository>(),
              session.stream.map((s) => s.user?.id),
              session.state.user?.id,
            );
          },
        ),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => MaterialApp(
          title: 'HomeHub',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
  }
}
