import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/cupertino.dart'
    show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart'
    show DefaultMaterialLocalizations, MaterialLocalizations;
import 'package:flutter/widgets.dart'
    show BuildContext, Localizations, LocalizationsDelegate, WidgetsBinding;

/// 端末の言語設定（Locale）に応じて日本語（`ja`）と英語を切り替えるUI文言定義。
class AppStrings {
  AppStrings._();

  /// アプリでサポートするロケール一覧（先頭がフォールバック先の英語）。
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// `flutter_localizations` を追加せずに `Locale('ja')` 解決時でも
  /// `MaterialLocalizations` / `CupertinoLocalizations` を安全に供給するデリゲート一覧。
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    _FallbackMaterialLocalizationsDelegate(),
    _FallbackCupertinoLocalizationsDelegate(),
  ];

  /// テスト用ロケール上書き（通常時は null で端末のロケールを使用）。
  @visibleForTesting
  static Locale? localeOverride;

  /// 指定されたロケールの言語コードが日本語（`ja`）かどうか。
  static bool isJapaneseLocale(Locale? locale) {
    if (locale == null) return false;
    return locale.languageCode.trim().toLowerCase() == 'ja';
  }

  static bool _hasValidLanguageCode(Locale locale) {
    final code = locale.languageCode.trim().toLowerCase();
    return code.isNotEmpty && code != 'und';
  }

  /// 端末の優先言語リスト（先頭＝第1優先言語）から、アプリの解決済みロケールを返す。
  ///
  /// 端末の第1優先言語が `ja` のときだけ `Locale('ja')` を返し、
  /// `en`（`en_US`, `en_GB`, `en_IN` 等すべて）やその他の言語・空リスト時は
  /// 確実に `Locale('en')` を返す。
  static Locale resolveSupportedLocale(List<Locale>? preferredLocales) {
    final override = localeOverride;
    if (override != null) {
      return isJapaneseLocale(override)
          ? const Locale('ja')
          : const Locale('en');
    }
    if (preferredLocales != null && preferredLocales.isNotEmpty) {
      final primary = preferredLocales.first;
      if (_hasValidLanguageCode(primary)) {
        return isJapaneseLocale(primary)
            ? const Locale('ja')
            : const Locale('en');
      }
    }
    return const Locale('en');
  }

  static PlatformDispatcher _platformDispatcher() {
    try {
      return WidgetsBinding.instance.platformDispatcher;
    } catch (_) {
      return PlatformDispatcher.instance;
    }
  }

  /// 現在有効なロケールを毎回動的に解決する。
  ///
  /// 優先順位:
  /// 1. テスト用上書き [localeOverride]
  /// 2. [context] の `Localizations.maybeLocaleOf(context)`
  /// 3. `PlatformDispatcher.instance.locales` の先頭要素（第1優先言語）
  /// 4. `PlatformDispatcher.instance.locale`
  static Locale resolveLocale({BuildContext? context}) {
    final override = localeOverride;
    if (override != null) {
      return override;
    }
    if (context != null) {
      final contextLocale = Localizations.maybeLocaleOf(context);
      if (contextLocale != null && _hasValidLanguageCode(contextLocale)) {
        return contextLocale;
      }
    }
    final dispatcher = _platformDispatcher();
    final platformLocales = dispatcher.locales;
    if (platformLocales.isNotEmpty) {
      final primary = platformLocales.first;
      if (_hasValidLanguageCode(primary)) {
        return primary;
      }
    }
    return dispatcher.locale;
  }

  /// 現在の端末ロケールが日本語（`ja`）かどうか（毎回動的に評価する）。
  static bool get isJapanese => isJapaneseOf(null);

  /// [context]（あれば `Localizations.maybeLocaleOf(context)`）と端末の
  /// 第1優先言語を考慮し、日本語（`ja`）のときだけ `true` を返す。
  static bool isJapaneseOf(BuildContext? context) {
    return isJapaneseLocale(resolveLocale(context: context));
  }

  /// ロケールが日本語なら [ja]、それ以外なら [en] を返す。
  static String pick({
    required String ja,
    required String en,
    BuildContext? context,
  }) {
    return isJapaneseOf(context) ? ja : en;
  }

  /// [context] のロケールに紐づく文言アクセサを毎回生成して返す。
  static LocalizedAppStrings of(BuildContext? context) {
    return LocalizedAppStrings._(isJapanese: isJapaneseOf(context));
  }

  // ---------------- アプリ共通 ----------------
  static String get appTitle => of(null).appTitle;

  // ---------------- メイン画面・操作UI ----------------
  static String get filterFrozenOnlyMessage => of(null).filterFrozenOnlyMessage;

  static String cameraStartFailed(String detail) =>
      of(null).cameraStartFailed(detail);

  static String get retry => of(null).retry;

  static String get tooltipFlashlight => of(null).tooltipFlashlight;

  static String get tooltipRemoveAds => of(null).tooltipRemoveAds;

  static String get tooltipZoomIn => of(null).tooltipZoomIn;

  static String get tooltipZoomOut => of(null).tooltipZoomOut;

  static String get tooltipSwitchCamera => of(null).tooltipSwitchCamera;

  static String tooltipFilterActive(String filterLabel) =>
      of(null).tooltipFilterActive(filterLabel);

  static String lensLabel(int current, int total) =>
      of(null).lensLabel(current, total);

  static String switchBackLensSemantics(int current, int total) =>
      of(null).switchBackLensSemantics(current, total);

  static String switchBackLensTooltip(int current, int total) =>
      of(null).switchBackLensTooltip(current, total);

  static String zoomPresetSemantics(String label) =>
      of(null).zoomPresetSemantics(label);

  static String get tooltipUnfreezeScreen => of(null).tooltipUnfreezeScreen;

  static String get tooltipFreezeScreen => of(null).tooltipFreezeScreen;

  // ---------------- カメラ権限画面 ----------------
  static String get cameraPermissionTitle => of(null).cameraPermissionTitle;

  static String get cameraPermissionPrivacyNote =>
      of(null).cameraPermissionPrivacyNote;

  static String get openSettings => of(null).openSettings;

  static String get allowPermission => of(null).allowPermission;

  // ---------------- 広告非表示ダイアログ ----------------
  static String get removeAdsDialogTitle => of(null).removeAdsDialogTitle;

  static String get removeAdsAlreadyRemoved => of(null).removeAdsAlreadyRemoved;

  static String removeAdsPurchaseDescription(String price) =>
      of(null).removeAdsPurchaseDescription(price);

  static String get removeAdsStoreUnavailable =>
      of(null).removeAdsStoreUnavailable;

  static String get restorePurchase => of(null).restorePurchase;

  static String get processing => of(null).processing;

  static String get purchase => of(null).purchase;

  static String get close => of(null).close;

  // ---------------- カメラサービスエラー ----------------
  static String get cameraListTimeout => of(null).cameraListTimeout;

  static String get cameraNotFound => of(null).cameraNotFound;

  static String get cameraInitTimeout => of(null).cameraInitTimeout;

  static String get cameraInitFailed => of(null).cameraInitFailed;

  // ---------------- IAP メッセージ ----------------
  static String get iapProcessError => of(null).iapProcessError;

  static String get iapStartFailed => of(null).iapStartFailed;

  static String get iapNothingToRestore => of(null).iapNothingToRestore;

  static String get iapRestoreFailed => of(null).iapRestoreFailed;

  static String get iapAdsRemovedThanks => of(null).iapAdsRemovedThanks;

  static String get iapPurchaseFailed => of(null).iapPurchaseFailed;

  // ---------------- 視認性フィルター名 ----------------
  static String get filterLabelNormal => of(null).filterLabelNormal;

  static String get filterLabelHighContrastBw =>
      of(null).filterLabelHighContrastBw;

  static String get filterLabelInverted => of(null).filterLabelInverted;

  static String get filterLabelEdgeSharpen => of(null).filterLabelEdgeSharpen;

  static String get filterShortLabelNormal => of(null).filterShortLabelNormal;

  static String get filterShortLabelHighContrastBw =>
      of(null).filterShortLabelHighContrastBw;

  static String get filterShortLabelInverted =>
      of(null).filterShortLabelInverted;

  static String get filterShortLabelEdgeSharpen =>
      of(null).filterShortLabelEdgeSharpen;
}

/// 判定済み言語に応じたUI文言を提供するアクセサ。
///
/// 毎回 [AppStrings.of] で生成し、静的にキャッシュしないこと。
class LocalizedAppStrings {
  const LocalizedAppStrings._({required this.isJapanese});

  final bool isJapanese;

  String _pick({required String ja, required String en}) => isJapanese ? ja : en;

  // ---------------- アプリ共通 ----------------
  String get appTitle => _pick(
        ja: 'ルーペ＆手鏡',
        en: 'Magnifier - Zoom & Mirror',
      );

  // ---------------- メイン画面・操作UI ----------------
  String get filterFrozenOnlyMessage => _pick(
        ja: 'フィルターは画面静止時のみ利用できます',
        en: 'Filters are only available while the screen is frozen.',
      );

  String cameraStartFailed(String detail) => _pick(
        ja: 'カメラを起動できません\n$detail',
        en: 'Unable to start the camera\n$detail',
      );

  String get retry => _pick(ja: '再試行', en: 'Retry');

  String get tooltipFlashlight => _pick(ja: 'ライト', en: 'Flashlight');

  String get tooltipRemoveAds => _pick(ja: '広告を非表示', en: 'Remove ads');

  String get tooltipZoomIn => _pick(ja: '拡大', en: 'Zoom in');

  String get tooltipZoomOut => _pick(ja: '縮小', en: 'Zoom out');

  String get tooltipSwitchCamera =>
      _pick(ja: 'インカメラ/アウトカメラ', en: 'Switch camera');

  String tooltipFilterActive(String filterLabel) => _pick(
        ja: '視認性フィルター（$filterLabel）',
        en: 'Visibility filter ($filterLabel)',
      );

  String lensLabel(int current, int total) => _pick(
        ja: 'レンズ $current/$total',
        en: 'Lens $current/$total',
      );

  String switchBackLensSemantics(int current, int total) => _pick(
        ja: '背面レンズ切替 $current/$total',
        en: 'Switch rear lens $current/$total',
      );

  String switchBackLensTooltip(int current, int total) => _pick(
        ja: '背面レンズ切替（$current/$total）',
        en: 'Switch rear lens ($current/$total)',
      );

  String zoomPresetSemantics(String label) => _pick(
        ja: 'ズーム $label',
        en: 'Zoom $label',
      );

  String get tooltipUnfreezeScreen => _pick(ja: '静止を解除', en: 'Unfreeze screen');

  String get tooltipFreezeScreen => _pick(ja: '画面を静止', en: 'Freeze screen');

  // ---------------- カメラ権限画面 ----------------
  String get cameraPermissionTitle => _pick(
        ja: 'ルーペとして使うには\nカメラの許可が必要です',
        en: 'Camera permission is required\nto use the magnifier',
      );

  String get cameraPermissionPrivacyNote => _pick(
        ja: '映像は端末内だけで処理され、外部に送信されません。',
        en: 'Video is processed only on your device and is never sent externally.',
      );

  String get openSettings => _pick(ja: '設定を開く', en: 'Open Settings');

  String get allowPermission => _pick(ja: '許可する', en: 'Allow');

  // ---------------- 広告非表示ダイアログ ----------------
  String get removeAdsDialogTitle =>
      _pick(ja: '広告を非表示にする', en: 'Remove Ads');

  String get removeAdsAlreadyRemoved => _pick(
        ja: '広告は非表示になっています。',
        en: 'Ads have been removed.',
      );

  String removeAdsPurchaseDescription(String price) => _pick(
        ja: '買い切り $price で、画面上部のバナー広告がすべて非表示になります。',
        en: 'Remove the top banner ad permanently with a one-time purchase of $price.',
      );

  String get removeAdsStoreUnavailable => _pick(
        ja: '現在ストアに接続できません。時間をおいてお試しください。',
        en: 'Unable to connect to the store right now. Please try again later.',
      );

  String get restorePurchase => _pick(ja: '購入を復元', en: 'Restore Purchase');

  String get processing => _pick(ja: '処理中…', en: 'Processing...');

  String get purchase => _pick(ja: '購入する', en: 'Purchase');

  String get close => _pick(ja: '閉じる', en: 'Close');

  // ---------------- カメラサービスエラー ----------------
  String get cameraListTimeout => _pick(
        ja: 'カメラ一覧の取得がタイムアウトしました。再試行してください。',
        en: 'Timed out while loading cameras. Please try again.',
      );

  String get cameraNotFound => _pick(
        ja: 'カメラが見つかりません',
        en: 'No camera found.',
      );

  String get cameraInitTimeout => _pick(
        ja: 'カメラの初期化がタイムアウトしました。再起動をお試しください。',
        en: 'Camera initialization timed out. Please try restarting the app.',
      );

  String get cameraInitFailed => _pick(
        ja: 'カメラの初期化に失敗しました。',
        en: 'Failed to initialize the camera.',
      );

  // ---------------- IAP メッセージ ----------------
  String get iapProcessError => _pick(
        ja: '購入処理でエラーが発生しました',
        en: 'An error occurred during the purchase.',
      );

  String get iapStartFailed => _pick(
        ja: '購入を開始できませんでした',
        en: 'Could not start the purchase.',
      );

  String get iapNothingToRestore => _pick(
        ja: '復元できる購入がありませんでした',
        en: 'No purchases found to restore.',
      );

  String get iapRestoreFailed => _pick(
        ja: '復元に失敗しました',
        en: 'Failed to restore purchases.',
      );

  String get iapAdsRemovedThanks => _pick(
        ja: '広告を非表示にしました。ありがとうございます！',
        en: 'Ads have been removed. Thank you!',
      );

  String get iapPurchaseFailed => _pick(
        ja: '購入に失敗しました',
        en: 'Purchase failed.',
      );

  // ---------------- 視認性フィルター名 ----------------
  String get filterLabelNormal => _pick(ja: '通常カラー', en: 'Normal Color');

  String get filterLabelHighContrastBw =>
      _pick(ja: 'ハイコントラスト白黒', en: 'High-Contrast B&W');

  String get filterLabelInverted => _pick(ja: 'ネガ反転', en: 'Inverted');

  String get filterLabelEdgeSharpen => _pick(ja: '輪郭強調', en: 'Edge Sharpen');

  String get filterShortLabelNormal => _pick(ja: '通常', en: 'Normal');

  String get filterShortLabelHighContrastBw => _pick(ja: '白黒', en: 'B&W');

  String get filterShortLabelInverted => _pick(ja: 'ネガ', en: 'Invert');

  String get filterShortLabelEdgeSharpen => _pick(ja: '輪郭', en: 'Sharp');
}

class _FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      DefaultMaterialLocalizations.load(locale);

  @override
  bool shouldReload(_FallbackMaterialLocalizationsDelegate old) => false;
}

class _FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      DefaultCupertinoLocalizations.load(locale);

  @override
  bool shouldReload(_FallbackCupertinoLocalizationsDelegate old) => false;
}
