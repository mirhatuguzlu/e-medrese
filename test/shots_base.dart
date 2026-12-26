import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/medrese/medrese_page.dart';
import 'package:e_medrese/presentation/features/shell/main_shell.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

void main() {
  testWidgets('temel', (tester) async {
    final o = [
      ...pushOverrides(),
      sessionProvider.overrideWith((ref) => Stream.value(testSession)),
      medreseRepositoryProvider.overrideWithValue(FakeMedreseRepository()),
      myMedresesProvider.overrideWith((ref) => const Ok([testMedrese])),
    ];
    for (final dark in [false, true]) {
      final d = dark ? '_koyu' : '';
      await shot(
        tester,
        'medrese$d',
        const MedresePage(medrese: testMedrese),
        overrides: o,
        dark: dark,
      );
      await shot(
        tester,
        'kesfet$d',
        const MainShell(),
        overrides: o,
        dark: dark,
        before: () => tester.tap(find.byTooltip('Keşfet')),
      );
    }
    await shot(
      tester,
      'gok',
      Scaffold(
        body: ListView(
          children: [
            for (final v in Vakit.values)
              SkyScene(
                vakit: v,
                lights: const [true, true, true, false, true, false, false],
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Text(
                    v.label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Kandil(lit: true, size: 52),
                  Kandil(lit: true, size: 52),
                  Kandil(lit: false, size: 52),
                  ColoredBox(
                    color: Cini.yesil,
                    child: Kandil(lit: false, size: 52, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      size: const Size(392, 1150),
    );
  });
}
