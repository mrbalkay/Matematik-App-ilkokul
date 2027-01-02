// Üyelik ekranı: yalnızca ebeveyn kapısının ardında açılır. Çocuk fiyat ve satın alma düğmesi görmez.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../cekirdek/tema.dart';
import '../cekirdek/uyelik.dart';
import '../uygulama.dart';
import 'ebeveyn_hatirlatma.dart' show EbeveynSayfasi;
import 'ebeveyn_hesap.dart' show gizlilikAc;
import 'ebeveyn_kapi.dart';
import 'ebeveyn_parcalar.dart';

/// Çocuğun ekranından açılır: önce ebeveyn kapısı
Future<void> uyelikKapidanAc(BuildContext context) async {
  final n = Navigator.of(context);
  if (await ebeveynKapisiAc(context) && n.mounted) unawaited(n.push(gecis<void>(const UyelikEkrani())));
}

final ucretliAda = dunyalar.expand((d) => d.adalar).where((a) => !a.ucretsiz).length;

/// Üyeliğin getirdikleri; ebeveyn bölümündeki kartta da kullanılır
class UyelikMaddeleri extends StatelessWidget {
  const UyelikMaddeleri({super.key});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (simge, metin) in [
            (Icons.map_rounded, 'Bütün adalar: $ucretliAda ada daha'),
            (Icons.auto_awesome_rounded, 'Düzenli olarak yeni adalar'),
            (Icons.groups_rounded, 'Tek üyelik, dört çocuk'),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Container(width: 38, height: 38, decoration: const BoxDecoration(color: Color(0xFFFFE08A), shape: BoxShape.circle), child: Icon(simge, color: Renk.murekkep, size: 23)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(metin, style: yazi(17, kalinlik: FontWeight.w700))),
                ],
              ),
            ),
        ],
      );
}

class UyelikEkrani extends StatefulWidget {
  const UyelikEkrani({super.key});

  @override
  State<UyelikEkrani> createState() => _UyelikEkraniState();
}

class _UyelikEkraniState extends State<UyelikEkrani> {
  Donem _secili = Donem.aylik;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<Uyelik?>()?.urunleriGetir());
    });
  }

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _ac(String adres) async {
    final m = ScaffoldMessenger.maybeOf(context);
    var oldu = false;
    try {
      oldu = await launchUrl(Uri.parse(adres), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!oldu) m?.showSnackBar(SnackBar(content: Text('Sayfa açılamadı. Adres: $adres')));
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Durum>(), u = context.watch<Uyelik?>();
    return EbeveynSayfasi(
      baslik: 'Üyelik',
      kartlar: [
        EbeveynKart(
          renk: Renk.gunes,
          baslik: d.proEtkin ? 'Üyeliğiniz açık' : 'Bütün adaları açın',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const UyelikMaddeleri(),
              const SizedBox(height: 10),
              Text('Her sınıfın ilk iki adası ücretsizdir. Ötekiler sırayla, önceki ada bitince açılır.', style: yazi(15, kalinlik: FontWeight.w600, satir: 1.3)),
            ],
          ),
        ),
        if (!d.proEtkin) _secimKarti(u),
        EbeveynKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (u?.destekli ?? false) ...[
                if (d.magazaUyesi)
                  SatirDugmesi(
                    key: const ValueKey('uyelik_yonet'),
                    simge: Icons.manage_accounts_rounded,
                    metin: 'Üyeliği yönet ya da iptal et',
                    onTap: () => unawaited(_ac(_ios ? 'https://apps.apple.com/account/subscriptions' : 'https://play.google.com/store/account/subscriptions?package=net.balkay.matematik')),
                  )
                else
                  SatirDugmesi(key: const ValueKey('geri_yukle'), simge: Icons.restore_rounded, metin: 'Satın alınanı geri yükle', onTap: u!.mesgul ? null : () => unawaited(u.geriYukle())),
                const SizedBox(height: 10),
              ],
              if (_ios) ...[
                SatirDugmesi(key: const ValueKey('kosullar'), simge: Icons.description_rounded, metin: 'Kullanım koşulları', onTap: () => unawaited(_ac('https://www.apple.com/legal/internet-services/itunes/dev/stdeula/'))),
                const SizedBox(height: 10),
              ],
              SatirDugmesi(key: const ValueKey('uyelik_gizlilik'), simge: Icons.open_in_new_rounded, metin: 'Gizlilik metni', onTap: () => unawaited(gizlilikAc(context))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _secimKarti(Uyelik? u) {
    final bilgi = yazi(15, kalinlik: FontWeight.w600, renk: solukMurekkep, satir: 1.32);
    final l = u?.urunler ?? const <Urun>[];
    final secili = l.where((x) => x.donem == _secili).firstOrNull ?? l.firstOrNull;
    return EbeveynKart(
      baslik: 'Süreyi seçin',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (u == null || !u.destekli)
            Text('Üyelik, telefon ve tabletteki uygulamadan alınır.', style: bilgi)
          else if (u.yukleniyor)
            const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
          else if (secili == null)
            BilgiKutusu(key: const ValueKey('urun_yok'), ust: 0, baslik: 'Üyelikler gösterilemedi', metin: 'Mağazaya ulaşılamadı. İnternet bağlantınızı denetleyip yeniden deneyin.', dugme: 'Yeniden dene', onTap: () => unawaited(u.urunleriGetir()))
          else ...[
            for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 10), child: _Secenek(x, secili: x == secili, indirim: _indirim(x, l), onTap: () => setState(() => _secili = x.donem))),
            const SizedBox(height: 4),
            ZiplayanDugme(
              key: const ValueKey('uye_ol'),
              renk: u.mesgul ? const Color(0xFFEDF1F5) : Renk.gunes,
              altRenk: u.mesgul ? const Color(0xFFDCE3EA) : Renk.gunesKoyu,
              onTap: u.mesgul ? null : () => unawaited(u.al(secili)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(u.mesgul ? 'Mağaza bekleniyor…' : '${secili.donem.ad} üye ol: ${secili.fiyat}', style: yazi(20))),
            ),
            const SizedBox(height: 12),
            Text(
              '${secili.fiyat}, her ${secili.donem.birim} ${_ios ? 'Apple' : 'Google Play'} hesabınızdan alınır. Üyelik, dönem bitmeden en az 24 saat önce iptal etmezseniz kendiliğinden yenilenir. '
              'İstediğiniz zaman ${_ios ? 'App Store' : 'Google Play'} abonelik ayarlarından iptal edebilirsiniz; ödediğiniz dönemin sonuna kadar adalar açık kalır.',
              style: bilgi,
            ),
          ],
          if (u?.mesaj case final m?) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(m, key: const ValueKey('uyelik_mesaj'), style: yazi(16, satir: 1.3))),
          ],
        ],
      ),
    );
  }

  /// Aynı süreyi aylık üyelikle almaya göre yüzde kazanç; yalnızca yıllıkta
  static int? _indirim(Urun x, List<Urun> l) {
    final ay = l.where((e) => e.donem == Donem.aylik).firstOrNull;
    if (x.donem != Donem.yillik || ay == null || ay.tutar <= 0) return null;
    final y = ((1 - x.tutar / (ay.tutar * 12)) * 100).floor();
    return y > 0 ? y : null;
  }
}

class _Secenek extends StatelessWidget {
  const _Secenek(this.u, {required this.secili, required this.indirim, required this.onTap});
  final Urun u;
  final bool secili;
  final int? indirim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: secili,
        label: '${u.donem.ad}, ${u.fiyat}${indirim == null ? '' : ', aylığa göre yüzde $indirim uygun'}',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          key: ValueKey('donem_${u.donem.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: secili ? const Color(0xFFFFF1C9) : const Color(0xFFF1F6FA),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: secili ? Renk.gunesKoyu : const Color(0xFFD5E0EA), width: 3),
            ),
            child: Row(
              children: [
                Icon(secili ? Icons.check_circle_rounded : Icons.circle_outlined, color: secili ? Renk.murekkep : solukMurekkep, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.donem.ad, style: yazi(18, satir: 1.15)),
                      if (indirim != null) Text('Aylığa göre %$indirim uygun', style: yazi(14, kalinlik: FontWeight.w700, renk: const Color(0xFF1F6B38), satir: 1.2)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: FittedBox(fit: BoxFit.scaleDown, child: Text(u.fiyat, style: yazi(20)))),
              ],
            ),
          ),
        ),
      );
}
