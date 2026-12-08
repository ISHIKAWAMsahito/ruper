import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_strings.dart';

/// 買い切り「広告非表示」IAP。購入状態は SharedPreferences に保存する。
class IapService extends ChangeNotifier {
  IapService(this._prefs) {
    _adsRemoved = _prefs.getBool(_kAdsRemoved) ?? false;
  }

  /// Play Console / App Store Connect に登録する商品ID（管理対象・非消耗型）
  static const String productId = 'remove_ads';
  static const String _kAdsRemoved = 'ads_removed';

  /// 復元結果がストアから返らない場合に処理中表示を解除するまでの時間
  static const Duration _restoreTimeout = Duration(seconds: 8);

  final SharedPreferences _prefs;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  Timer? _restoreTimer;

  bool _adsRemoved = false;
  bool _restoreInFlight = false;
  bool _syncInFlight = false;
  bool _disposed = false;
  bool storeAvailable = false;
  bool purchasing = false;
  ProductDetails? product;
  String? message;

  bool get adsRemoved => _adsRemoved;

  Future<void> init() async {
    _sub ??= _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) {
        purchasing = false;
        _restoreInFlight = false;
        _restoreTimer?.cancel();
        message = AppStrings.iapProcessError;
        _notify();
      },
    );
    try {
      storeAvailable = await _iap.isAvailable();
      if (!storeAvailable) {
        _notify();
        return;
      }
      // 起動時に購入状態をサイレント同期し、Play ストアで引き換え済みの
      // プロモコードや未承認購入を自動反映・承認する。
      await syncPurchases();
      final res = await _iap.queryProductDetails({productId});
      if (res.productDetails.isNotEmpty) {
        product = res.productDetails.first;
      }
    } catch (_) {
      storeAvailable = false;
    }
    _notify();
  }

  /// Android の購入状態（Play ストア側でのプロモコード引き換えや未承認購入）を
  /// UI ロックやエラー表示なしでバックグラウンド同期する。
  Future<void> syncPurchases() async {
    if (_disposed || _syncInFlight || _restoreInFlight || purchasing) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _syncInFlight = true;
    try {
      if (!storeAvailable) {
        storeAvailable = await _iap.isAvailable();
        if (!storeAvailable || _disposed) return;
      }
      await _iap.restorePurchases();
    } catch (_) {
      // サイレント同期の失敗はUIエラー表示しない（次回復帰時・手動復元で再試行）。
    } finally {
      _syncInFlight = false;
    }
  }

  Future<void> buy() async {
    final p = product;
    if (p == null || purchasing || _adsRemoved) return;
    purchasing = true;
    message = null;
    _notify();
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: p),
      );
      if (!started) {
        purchasing = false;
        message = AppStrings.iapStartFailed;
        _notify();
        // 既に所有済み（プロモコード引き換え済み等）のケースに備えて同期を試みる。
        unawaited(syncPurchases());
      }
    } catch (_) {
      purchasing = false;
      message = AppStrings.iapStartFailed;
      _notify();
    }
  }

  Future<void> restore() async {
    if (purchasing) return;
    purchasing = true;
    _restoreInFlight = true;
    message = null;
    _notify();
    try {
      await _iap.restorePurchases();
      // ストアから何も返らなかった場合に「処理中…」のまま固まらないようにする。
      if (_restoreInFlight && !_disposed) {
        _restoreTimer?.cancel();
        _restoreTimer = Timer(_restoreTimeout, () {
          if (_disposed || !_restoreInFlight) return;
          purchasing = false;
          _restoreInFlight = false;
          if (!_adsRemoved) {
            message = AppStrings.iapNothingToRestore;
          }
          _notify();
        });
      }
    } catch (_) {
      purchasing = false;
      _restoreInFlight = false;
      message = AppStrings.iapRestoreFailed;
      _notify();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    var handled = false;
    var stateChanged = false;
    for (final p in list) {
      // Android ではキャンセル・エラー時に productID が空文字で届くことがあるため、
      // 他商品だけを除外し、空文字の canceled / error は処理して購入中状態を解除する。
      final isTargetProduct = p.productID == productId;
      final isGlobalCancelOrError = p.productID.isEmpty &&
          (p.status == PurchaseStatus.canceled ||
              p.status == PurchaseStatus.error);
      if (!isTargetProduct && !isGlobalCancelOrError) continue;

      if (isTargetProduct) {
        handled = true;
      }
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // バナーを即座に dispose / 非表示にするため、完了処理より先に永続化して通知する。
          final wasRemoved = _adsRemoved;
          final wasBusy = purchasing || _restoreInFlight;
          purchasing = false;
          _restoreInFlight = false;
          _restoreTimer?.cancel();
          if (!wasRemoved) {
            message = AppStrings.iapAdsRemovedThanks;
            await _setAdsRemoved(true);
          } else if (wasBusy) {
            stateChanged = true;
          }
          if (p.pendingCompletePurchase) {
            await _completePurchaseSafely(p);
          }
          break;
        case PurchaseStatus.error:
          if (purchasing || _restoreInFlight) {
            purchasing = false;
            _restoreInFlight = false;
            _restoreTimer?.cancel();
            message = AppStrings.iapPurchaseFailed;
            stateChanged = true;
          }
          break;
        case PurchaseStatus.canceled:
          if (purchasing || _restoreInFlight) {
            purchasing = false;
            _restoreInFlight = false;
            _restoreTimer?.cancel();
            stateChanged = true;
          }
          break;
        case PurchaseStatus.pending:
          if (!purchasing) {
            purchasing = true;
            stateChanged = true;
          }
          // pending 状態では completePurchase（acknowledgePurchase）を呼ばない。
          break;
      }
    }
    if (!handled && _restoreInFlight) {
      purchasing = false;
      _restoreInFlight = false;
      _restoreTimer?.cancel();
      if (!_adsRemoved) {
        message = AppStrings.iapNothingToRestore;
      }
      stateChanged = true;
    }
    if (stateChanged) {
      _notify();
    }
  }

  Future<void> _completePurchaseSafely(PurchaseDetails purchase) async {
    try {
      await _iap.completePurchase(purchase);
    } catch (_) {
      // 通信不良等で承認に失敗しても未処理例外にしない。
      // 次回起動時・復帰時の syncPurchases() で未承認のまま再取得され再試行される。
    }
  }

  Future<void> _setAdsRemoved(bool v) async {
    _adsRemoved = v;
    await _prefs.setBool(_kAdsRemoved, v);
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _restoreTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
