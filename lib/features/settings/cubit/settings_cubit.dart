import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState extends Equatable {
  const SettingsState({this.themeMode = ThemeMode.system, this.locale, this.onboardingDone = false, this.notificationsEnabled = true});

  final ThemeMode themeMode;
  final Locale? locale; // null = follow device
  final bool onboardingDone;
  final bool notificationsEnabled;

  SettingsState copyWith({ThemeMode? themeMode, Locale? locale, bool clearLocale = false, bool? onboardingDone, bool? notificationsEnabled}) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        locale: clearLocale ? null : (locale ?? this.locale),
        onboardingDone: onboardingDone ?? this.onboardingDone,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      );

  @override
  List<Object?> get props => [themeMode, locale, onboardingDone, notificationsEnabled];
}

/// Non-sensitive preferences (SharedPreferences is fine here).
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._prefs) : super(const SettingsState()) {
    final lang = _prefs.getString(_kLang);
    emit(SettingsState(
      themeMode: ThemeMode.values[_prefs.getInt(_kTheme) ?? 0],
      locale: lang == null ? null : Locale(lang),
      onboardingDone: _prefs.getBool(_kOnboarding) ?? false,
      notificationsEnabled: _prefs.getBool(_kNotif) ?? true,
    ));
  }

  final SharedPreferences _prefs;
  static const _kTheme = 'settings.theme';
  static const _kLang = 'settings.lang';
  static const _kOnboarding = 'settings.onboarding_done';
  static const _kNotif = 'settings.notifications';

  Future<void> setTheme(ThemeMode mode) async {
    await _prefs.setInt(_kTheme, mode.index);
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setLanguage(String? code) async {
    if (code == null) {
      await _prefs.remove(_kLang);
      emit(state.copyWith(clearLocale: true));
    } else {
      await _prefs.setString(_kLang, code);
      emit(state.copyWith(locale: Locale(code)));
    }
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_kOnboarding, true);
    emit(state.copyWith(onboardingDone: true));
  }

  Future<void> setNotifications(bool v) async {
    await _prefs.setBool(_kNotif, v);
    emit(state.copyWith(notificationsEnabled: v));
  }
}
