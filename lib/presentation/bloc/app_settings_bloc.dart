import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class AppSettingsEvent extends Equatable {
  const AppSettingsEvent();

  @override
  List<Object?> get props => [];
}

class ThemeModeChanged extends AppSettingsEvent {
  const ThemeModeChanged(this.themeMode);

  final ThemeMode themeMode;

  @override
  List<Object?> get props => [themeMode];
}

class LocaleChanged extends AppSettingsEvent {
  const LocaleChanged(this.locale);

  final Locale locale;

  @override
  List<Object?> get props => [locale];
}

class SensitivityChanged extends AppSettingsEvent {
  const SensitivityChanged(this.value);

  final double value;

  @override
  List<Object?> get props => [value];
}

class AppSettingsState extends Equatable {
  const AppSettingsState({
    required this.themeMode,
    required this.locale,
    required this.sensitivity,
  });

  const AppSettingsState.initial()
    : themeMode = ThemeMode.dark,
      locale = const Locale('uz', 'UZ'),
      sensitivity = 0.78;

  final ThemeMode themeMode;
  final Locale locale;
  final double sensitivity;

  bool get isDarkMode => themeMode == ThemeMode.dark;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    double? sensitivity,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      sensitivity: sensitivity ?? this.sensitivity,
    );
  }

  @override
  List<Object?> get props => [themeMode, locale, sensitivity];
}

class AppSettingsBloc extends Bloc<AppSettingsEvent, AppSettingsState> {
  AppSettingsBloc() : super(const AppSettingsState.initial()) {
    on<ThemeModeChanged>((event, emit) {
      emit(state.copyWith(themeMode: event.themeMode));
    });
    on<LocaleChanged>((event, emit) {
      emit(state.copyWith(locale: event.locale));
    });
    on<SensitivityChanged>((event, emit) {
      emit(state.copyWith(sensitivity: event.value));
    });
  }
}
