// Mağaza üyeliği: haftalık, aylık, yıllık. Ödemeyi ve doğrulamayı App Store ile Google Play yapar;
// satın alma bilgisi sunucumuza gönderilmez. Üyelik aynı mağaza hesabıyla girilen cihazlarda geçerlidir.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import 'durum.dart';

enum Donem {
  haftalik('matematik_uyelik_haftalik', 'Haftalık', 'hafta', 7),
  aylik('matematik_uyelik_aylik', 'Aylık', 'ay', 30),
  yillik('matematik_uyelik_yillik', 'Yıllık', 'yıl', 365);

  const Donem(this.urunNo, this.ad, this.birim, this.gun);

  /// App Store Connect ve Play Console'daki ürün kimliği; değiştirilemez
  final String urunNo;
  final String ad, birim;
  final int gun;

  static Donem? bul(String urunNo) => values.where((d) => d.urunNo == urunNo).firstOrNull;
}

/// Fiyat mağazadan gelir, uygulamada yazılı durmaz
class Urun {
  const Urun(this.donem, {required this.fiyat, required this.tutar, this.ham});
  final Donem donem;
  final String fiyat;
  final double tutar;

  /// Mağazanın kendi ürün nesnesi
  final Object? ham;
}

enum SatinAlma { tamam, bekliyor, vazgecildi, hata }

abstract class Magaza {
  Stream<SatinAlma> get akis;

  /// Mağazaya ulaşılamazsa boş döner
  Future<List<Urun>> urunler();
  Future<void> satinAl(Urun u);

  /// Ürünlerden birinin süresi sürüyor mu; öğrenilemediyse null
  Future<bool?> etkin();
  Future<void> geriYukle();
}

class TelefonMagazasi implements Magaza {
  TelefonMagazasi();
  static bool get destekli => !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  InAppPurchase get _m => InAppPurchase.instance;

  @override
  Stream<SatinAlma> get akis => _m.purchaseStream.asyncExpand((l) async* {
        for (final p in l) {
          if (p.productID.isNotEmpty && Donem.bul(p.productID) == null) continue;
          if (p.pendingCompletePurchase && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) await _onayla(p);
          yield switch (p.status) {
            PurchaseStatus.purchased || PurchaseStatus.restored => SatinAlma.tamam,
            PurchaseStatus.pending => SatinAlma.bekliyor,
            PurchaseStatus.canceled => SatinAlma.vazgecildi,
            PurchaseStatus.error => SatinAlma.hata,
          };
        }
      });

  /// Google Play üç gün içinde onaylanmayan satın almayı geri öder
  Future<void> _onayla(PurchaseDetails p) async {
    try {
      await _m.completePurchase(p);
    } catch (e) {
      debugPrint('Satın alma onaylanamadı, sonraki açılışta yeniden denenir: $e');
    }
  }

  @override
  Future<List<Urun>> urunler() async {
    if (!await _m.isAvailable()) return const [];
    final y = await _m.queryProductDetails({for (final d in Donem.values) d.urunNo});
    return [
      for (final d in Donem.values)
        if (y.productDetails.where((p) => p.id == d.urunNo).firstOrNull case final p?) Urun(d, fiyat: p.price, tutar: p.rawPrice, ham: p),
    ];
  }

  @override
  Future<void> satinAl(Urun u) => _m.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: u.ham! as ProductDetails));

  @override
  Future<bool?> etkin() async {
    if (!await _m.isAvailable()) return null;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return (await SK2Transaction.currentEntitlements()).any((t) => Donem.bul(t.productId) != null);
    }
    final y = await _m.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>().queryPastPurchases();
    if (y.error != null) return null;
    final l = [for (final p in y.pastPurchases) if (Donem.bul(p.productID) != null && p.status != PurchaseStatus.pending) p];
    for (final p in l) {
      if (p.pendingCompletePurchase) await _onayla(p);
    }
    return l.isNotEmpty;
  }

  @override
  Future<void> geriYukle() => _m.restorePurchases();
}

class Uyelik extends ChangeNotifier {
  Uyelik(this._durum, [this._magaza]);
  final Durum _durum;

  /// null: bu cihazda satış yok (web)
  final Magaza? _magaza;
  bool get destekli => _magaza != null;

  List<Urun> urunler = const [];
  bool yukleniyor = false, mesgul = false;
  String? mesaj;

  StreamSubscription<SatinAlma>? _dinleyici;
  bool _kapandi = false;

  Future<void> baslat() async {
    // Uygulama kapalıyken onaylanan satın almalar da buradan gelir
    _dinleyici ??= _magaza?.akis.listen((s) => unawaited(_islendi(s)), onError: (Object h) => unawaited(_islendi(SatinAlma.hata)));
    await denetle();
  }

  /// Süren üyeliği mağazadan öğrenir; ulaşılamazsa son bilinen durum kalır
  Future<bool?> denetle() async {
    bool? e;
    try {
      e = await _magaza?.etkin();
    } catch (h) {
      debugPrint('Üyelik öğrenilemedi: $h');
    }
    if (e != null && !_kapandi) _durum.magazaUyeligiAyarla(e);
    return e;
  }

  Future<void> urunleriGetir() async {
    if (yukleniyor || _magaza == null) return;
    yukleniyor = true;
    _bildir();
    try {
      urunler = await _magaza.urunler();
    } catch (h) {
      debugPrint('Ürünler alınamadı: $h');
      urunler = const [];
    }
    yukleniyor = false;
    _bildir();
  }

  Future<void> al(Urun u) async {
    if (mesgul || _magaza == null || _durum.magazaUyesi) return;
    mesgul = true;
    mesaj = null;
    _bildir();
    try {
      await _magaza.satinAl(u);
    } catch (h) {
      debugPrint('Satın alma başlatılamadı: $h');
      await _islendi(SatinAlma.hata);
    }
  }

  Future<void> _islendi(SatinAlma s) async {
    if (s == SatinAlma.tamam) {
      final e = await denetle();
      // Mağaza satın almayı bildirdi ama soruya yanıt vermediyse bildirime güvenilir
      if (e == null && !_kapandi) _durum.magazaUyeligiAyarla(true);
    }
    mesgul = false;
    mesaj = switch (s) {
      SatinAlma.tamam => null,
      SatinAlma.vazgecildi => null,
      SatinAlma.bekliyor => 'Ödeme onay bekliyor. Onaylanınca adalar kendiliğinden açılır.',
      SatinAlma.hata => 'Satın alma tamamlanamadı. Biraz sonra yeniden deneyin.',
    };
    _bildir();
  }

  Future<void> geriYukle() async {
    if (mesgul || _magaza == null) return;
    mesgul = true;
    mesaj = null;
    _bildir();
    bool? e;
    try {
      await _magaza.geriYukle();
      e = await denetle();
    } catch (h) {
      debugPrint('Geri yükleme olmadı: $h');
    }
    mesgul = false;
    mesaj = switch (e) { true => 'Üyeliğiniz bu cihazda açıldı.', false => 'Bu mağaza hesabında süren bir üyelik bulunamadı.', null => 'Mağazaya ulaşılamadı. İnternet bağlantınızı denetleyin.' };
    _bildir();
  }

  void _bildir() {
    if (!_kapandi) notifyListeners();
  }

  @override
  void dispose() {
    _kapandi = true;
    unawaited(_dinleyici?.cancel());
    super.dispose();
  }
}
