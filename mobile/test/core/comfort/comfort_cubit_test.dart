import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryComfortStorage storage;

  setUp(() {
    storage = InMemoryComfortStorage();
  });

  blocTest<ComfortCubit, ComfortState>(
    'load restores saved comfort preferences',
    build: () {
      storage = InMemoryComfortStorage(
        const ComfortState(largerText: true, darkMode: true),
      );
      return ComfortCubit(storage);
    },
    act: (cubit) => cubit.load(),
    expect: () => const [ComfortState(largerText: true, darkMode: true)],
  );

  blocTest<ComfortCubit, ComfortState>(
    'setters update state and persist to storage',
    build: () => ComfortCubit(storage),
    act: (cubit) async {
      await cubit.setLargerText(true);
      await cubit.setHighContrast(true);
      await cubit.setReadAloud(true);
      await cubit.setReduceMotion(true);
      await cubit.setDarkMode(true);
    },
    expect: () => const [
      ComfortState(largerText: true),
      ComfortState(largerText: true, highContrast: true),
      ComfortState(largerText: true, highContrast: true, readAloud: true),
      ComfortState(
        largerText: true,
        highContrast: true,
        readAloud: true,
        reduceMotion: true,
      ),
      ComfortState(
        largerText: true,
        highContrast: true,
        readAloud: true,
        reduceMotion: true,
        darkMode: true,
      ),
    ],
    verify: (_) async {
      final persisted = await storage.read();
      expect(persisted.themeMode, ThemeMode.dark);
      expect(persisted.textScaleFactor, 1.2);
      expect(persisted.highContrast, isTrue);
      expect(persisted.readAloud, isTrue);
      expect(persisted.reduceMotion, isTrue);
    },
  );

  blocTest<ComfortCubit, ComfortState>(
    'setLanguage updates state and persists the choice',
    build: () => ComfortCubit(storage),
    act: (cubit) => cubit.setLanguage(AppLanguage.french),
    expect: () => const [ComfortState(language: AppLanguage.french)],
    verify: (_) async {
      expect((await storage.read()).language, AppLanguage.french);
    },
  );
}
