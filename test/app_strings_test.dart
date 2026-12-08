import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magnifier_mvp/utils/app_strings.dart';
import 'package:magnifier_mvp/utils/color_filters.dart';

void main() {
  tearDown(() {
    AppStrings.localeOverride = null;
  });

  test('returns Japanese strings when locale is ja', () {
    AppStrings.localeOverride = const Locale('ja', 'JP');

    expect(AppStrings.isJapanese, isTrue);
    expect(AppStrings.appTitle, 'ルーペ＆手鏡');
    expect(
      AppStrings.filterFrozenOnlyMessage,
      'フィルターは画面静止時のみ利用できます',
    );
    expect(AppStrings.removeAdsDialogTitle, '広告を非表示にする');
    expect(
      AppStrings.removeAdsPurchaseDescription('¥300'),
      '買い切り ¥300 で、画面上部のバナー広告がすべて非表示になります。',
    );
    expect(AppStrings.iapNothingToRestore, '復元できる購入がありませんでした');
    expect(AppStrings.cameraNotFound, 'カメラが見つかりません');
    expect(ViewFilter.none.label, '通常カラー');
    expect(ViewFilter.highContrastBw.shortLabel, '白黒');
  });

  test('returns English strings for all English and non-Japanese locales', () {
    const nonJapaneseLocales = <Locale>[
      Locale('en'),
      Locale('en', 'US'),
      Locale('en', 'GB'),
      Locale('en', 'IN'),
      Locale('en', 'AU'),
      Locale('en', 'JP'),
      Locale('fr', 'FR'),
      Locale('de', 'DE'),
      Locale('zh', 'CN'),
      Locale('und'),
    ];

    for (final locale in nonJapaneseLocales) {
      AppStrings.localeOverride = locale;
      expect(AppStrings.isJapanese, isFalse, reason: 'locale=$locale');
      expect(AppStrings.appTitle, 'Magnifier - Zoom & Mirror');
      expect(
        AppStrings.filterFrozenOnlyMessage,
        'Filters are only available while the screen is frozen.',
      );
      expect(AppStrings.removeAdsDialogTitle, 'Remove Ads');
      expect(
        AppStrings.removeAdsPurchaseDescription(r'$1.99'),
        r'Remove the top banner ad permanently with a one-time purchase of $1.99.',
      );
      expect(AppStrings.iapNothingToRestore, 'No purchases found to restore.');
      expect(AppStrings.cameraNotFound, 'No camera found.');
      expect(ViewFilter.none.label, 'Normal Color');
      expect(ViewFilter.highContrastBw.shortLabel, 'B&W');
    }
  });

  test('isJapanese re-evaluates dynamically whenever locale changes', () {
    AppStrings.localeOverride = const Locale('ja', 'JP');
    expect(AppStrings.isJapanese, isTrue);
    expect(
      AppStrings.filterFrozenOnlyMessage,
      'フィルターは画面静止時のみ利用できます',
    );

    AppStrings.localeOverride = const Locale('en', 'US');
    expect(AppStrings.isJapanese, isFalse);
    expect(
      AppStrings.filterFrozenOnlyMessage,
      'Filters are only available while the screen is frozen.',
    );

    AppStrings.localeOverride = const Locale('ja');
    expect(AppStrings.isJapanese, isTrue);
  });

  test('resolveSupportedLocale only picks ja when first preferred locale is ja',
      () {
    expect(
      AppStrings.resolveSupportedLocale(const [Locale('ja', 'JP')]),
      const Locale('ja'),
    );
    expect(
      AppStrings.resolveSupportedLocale(
        const [Locale('ja', 'JP'), Locale('en', 'US')],
      ),
      const Locale('ja'),
    );
    expect(
      AppStrings.resolveSupportedLocale(
        const [Locale('en', 'US'), Locale('ja', 'JP')],
      ),
      const Locale('en'),
    );
    expect(
      AppStrings.resolveSupportedLocale(
        const [Locale('en', 'GB'), Locale('ja', 'JP')],
      ),
      const Locale('en'),
    );
    expect(
      AppStrings.resolveSupportedLocale(
        const [Locale('en', 'IN'), Locale('ja', 'JP')],
      ),
      const Locale('en'),
    );
    expect(
      AppStrings.resolveSupportedLocale(
        const [Locale('fr', 'FR'), Locale('ja', 'JP')],
      ),
      const Locale('en'),
    );
    expect(AppStrings.resolveSupportedLocale(const []), const Locale('en'));
    expect(AppStrings.resolveSupportedLocale(null), const Locale('en'));
  });

  testWidgets(
      'PlatformDispatcher.locales first element controls AppStrings without override',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    tester.platformDispatcher.localesTestValue = const [
      Locale('en', 'IN'),
      Locale('ja', 'JP'),
    ];
    expect(AppStrings.isJapanese, isFalse);
    expect(
      AppStrings.filterFrozenOnlyMessage,
      'Filters are only available while the screen is frozen.',
    );

    tester.platformDispatcher.localesTestValue = const [
      Locale('en', 'GB'),
      Locale('ja', 'JP'),
    ];
    expect(AppStrings.isJapanese, isFalse);

    tester.platformDispatcher.localesTestValue = const [
      Locale('fr', 'FR'),
      Locale('ja', 'JP'),
    ];
    expect(AppStrings.isJapanese, isFalse);

    tester.platformDispatcher.localesTestValue = const [
      Locale('ja', 'JP'),
      Locale('en', 'US'),
    ];
    expect(AppStrings.isJapanese, isTrue);
    expect(
      AppStrings.filterFrozenOnlyMessage,
      'フィルターは画面静止時のみ利用できます',
    );
  });

  testWidgets(
      'MaterialApp locale resolution and BuildContext SnackBar switch cleanly',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    Future<void> pumpHost() async {
      await tester.pumpWidget(
        MaterialApp(
          onGenerateTitle: (context) => AppStrings.of(context).appTitle,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: AppStrings.localizationsDelegates,
          localeListResolutionCallback: (locales, supportedLocales) =>
              AppStrings.resolveSupportedLocale(locales),
          home: Builder(
            builder: (context) {
              // MaterialLocalizations が ja でも欠落しないことを検証
              final materialLoc = MaterialLocalizations.of(context);
              expect(materialLoc, isNotNull);
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              AppStrings.of(context).filterFrozenOnlyMessage,
                            ),
                          ),
                        );
                    },
                    child: Text(AppStrings.of(context).appTitle),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    // 1. 英語（en_IN + 2番目に ja_JP）→ 確実に英語
    tester.platformDispatcher.localesTestValue = const [
      Locale('en', 'IN'),
      Locale('ja', 'JP'),
    ];
    await pumpHost();
    expect(find.text('Magnifier - Zoom & Mirror'), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(
      find.text('Filters are only available while the screen is frozen.'),
      findsOneWidget,
    );

    // 2. 非日本語（fr_FR + 2番目に ja_JP）→ 確実に英語
    tester.platformDispatcher.localesTestValue = const [
      Locale('fr', 'FR'),
      Locale('ja', 'JP'),
    ];
    await tester.pump();
    expect(find.text('Magnifier - Zoom & Mirror'), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(
      find.text('Filters are only available while the screen is frozen.'),
      findsOneWidget,
    );

    // 3. 第1優先言語が ja_JP → 日本語
    tester.platformDispatcher.localesTestValue = const [
      Locale('ja', 'JP'),
      Locale('en', 'US'),
    ];
    await tester.pump();
    expect(find.text('ルーペ＆手鏡'), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(
      find.text('フィルターは画面静止時のみ利用できます'),
      findsOneWidget,
    );

    // 4. 実行中に en_GB へ変更 → 即座に英語に戻る
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    await tester.pump();
    expect(find.text('Magnifier - Zoom & Mirror'), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(
      find.text('Filters are only available while the screen is frozen.'),
      findsOneWidget,
    );
  });
}
