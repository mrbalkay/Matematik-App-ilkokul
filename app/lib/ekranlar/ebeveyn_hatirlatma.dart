// Ebeveyn bölümü: oyun hatırlatmalarının kartı ve ayar ekranı.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/bildirim_plan.dart';
import '../cekirdek/bildirimler.dart';
import '../cekirdek/tema.dart';
import '../uygulama.dart';
import 'ebeveyn_parcalar.dart';
import 'muzik_dugmesi.dart';

class HatirlatmaKarti extends StatelessWidget {
  const HatirlatmaKarti(this.b, {super.key});
  final Bildirimler b;

  @override
  Widget build(BuildContext context) {
    final telefonda = b.durum == HatirlatmaDurumu.telefondaKapali;
    return EbeveynKart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnahtarSatiri(
            key: const ValueKey('hatirlatma'),
            baslik: 'Oyun hatırlatmaları',
            aciklama: switch (b.durum) { HatirlatmaDurumu.acik => 'Günde en çok ${b.adet} kez, 20.00’den sonra hiç', HatirlatmaDurumu.telefondaKapali => 'Telefon ayarlarından kapalı', _ => 'Kapalı' },
            simge: b.durum == HatirlatmaDurumu.acik ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
            acik: b.durum != HatirlatmaDurumu.kapali,
            onDegis: (v) => unawaited(v ? b.ac() : b.kapat()),
          ),
          if (telefonda) TelefondaKapali(b),
          if (b.durum == HatirlatmaDurumu.acik) ...[
            const SizedBox(height: 12),
            SatirDugmesi(key: const ValueKey('hatirlatma_ayar'), simge: Icons.schedule_rounded, metin: 'Sıklığı ve saatleri ayarla', onTap: () => unawaited(Navigator.of(context).push(gecis<void>(const HatirlatmaEkrani())))),
          ],
        ],
      ),
    );
  }
}

class TelefondaKapali extends StatelessWidget {
  const TelefondaKapali(this.b, {super.key});
  final Bildirimler b;

  @override
  Widget build(BuildContext context) => BilgiKutusu(
        key: const ValueKey('hatirlatma_izin_yok'),
        baslik: 'Telefon bildirimlere izin vermiyor',
        metin: defaultTargetPlatform == TargetPlatform.iOS ? 'Ayarlar’da Matematik Maceram’ı açıp Bildirimler’e izin verin.' : 'Açılan sayfada Matematik Maceram bildirimlerini açın.',
        dugme: 'Telefon ayarlarını aç',
        onTap: () => unawaited(b.telefonAyarlari()),
      );
}

class HatirlatmaEkrani extends StatelessWidget {
  const HatirlatmaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final b = context.watch<Bildirimler?>();
    if (b == null) return const Scaffold();
    return EbeveynSayfasi(
      baslik: 'Oyun hatırlatmaları',
      kartlar: [
        EbeveynKart(
          baslik: 'Günde kaç kez?',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var n = 1; n <= enCokGunluk; n++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: n == 1 ? 0 : 8),
                        child: Semantics(
                          selected: b.adet == n,
                          child: ZiplayanDugme(
                            key: ValueKey('adet_$n'),
                            etiket: 'Günde $n kez',
                            renk: b.adet == n ? Renk.gunes : const Color(0xFFDDE8F1),
                            altRenk: b.adet == n ? Renk.gunesKoyu : const Color(0xFFB4C6D6),
                            kalinlik: 4,
                            dolgu: EdgeInsets.zero,
                            onTap: () => b.adetAyarla(n),
                            child: Text('$n', style: yazi(22)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Çocuğunuz o gün oynadıysa ya da günlük süresi dolduysa kalan hatırlatmalar gönderilmez.', style: yazi(15, kalinlik: FontWeight.w600, renk: solukMurekkep, satir: 1.3)),
            ],
          ),
        ),
        _SaatKarti(b, haftaSonu: false),
        _SaatKarti(b, haftaSonu: true),
        EbeveynKart(
          child: AnahtarSatiri(
            key: const ValueKey('takma_adli'),
            baslik: 'Takma adıyla seslen',
            aciklama: 'Açıkken takma ad kilit ekranında görünür. Telefondan dışarı gönderilmez.',
            simge: Icons.badge_rounded,
            acik: b.takmaAdli,
            onDegis: b.takmaAdAyarla,
          ),
        ),
      ],
    );
  }
}

class _SaatKarti extends StatelessWidget {
  const _SaatKarti(this.b, {required this.haftaSonu});
  final Bildirimler b;
  final bool haftaSonu;

  @override
  Widget build(BuildContext context) {
    final l = b.saatler(haftaSonu: haftaSonu), a = saatAraligi(haftaSonu: haftaSonu), on = haftaSonu ? 'hs' : 'hi';
    return EbeveynKart(
      baslik: haftaSonu ? 'Hafta sonu saatleri' : 'Hafta içi saatleri',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, d) in l.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: Builder(builder: (context) {
                final s = saatSiniri(l, i, haftaSonu: haftaSonu);
                return Row(
                  children: [
                    Expanded(child: Semantics(liveRegion: true, child: Text(saatYazi(d), key: ValueKey('${on}_saat_$i'), style: yazi(26)))),
                    AdimDugmesi('${on}_erken_$i', Icons.remove_rounded, '$saatAdimi dakika erkene al', d > s.ilk ? () => b.saatKaydir(i, -1, haftaSonu: haftaSonu) : null),
                    const SizedBox(width: 10),
                    AdimDugmesi('${on}_gec_$i', Icons.add_rounded, '$saatAdimi dakika geçe al', d < s.son ? () => b.saatKaydir(i, 1, haftaSonu: haftaSonu) : null),
                  ],
                );
              }),
            ),
          const SizedBox(height: 10),
          Text('${saatYazi(a.ilk)} ile ${saatYazi(a.son)} arasında.${haftaSonu ? '' : ' Okul saatlerinde hatırlatma yapılmaz.'}', style: yazi(15, kalinlik: FontWeight.w600, renk: solukMurekkep, satir: 1.3)),
        ],
      ),
    );
  }
}

/// Ebeveyn bölümünün alt ekranı: lacivert başlık, ortalanmış kartlar
class EbeveynSayfasi extends StatelessWidget {
  const EbeveynSayfasi({super.key, required this.baslik, required this.kartlar});
  final String baslik;
  final List<Widget> kartlar;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnnotatedRegion(
          value: SystemUiOverlayStyle.light,
          child: LayoutBuilder(builder: (context, k) {
            final yan = k.maxWidth > 652 ? (k.maxWidth - 620) / 2 : 16.0;
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                children: [
                  ColoredBox(
                    color: Renk.murekkep,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: IsaretZemini(renk: Color(0xFF26366B))),
                        Padding(
                          padding: EdgeInsets.fromLTRB(yan, MediaQuery.paddingOf(context).top + 12, yan, 18),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [GeriDugmesi('Geri', key: const ValueKey('sayfa_geri'), onTap: () => unawaited(Navigator.of(context).maybePop())), const MuzikDugmesi()],
                                ),
                                const SizedBox(height: 12),
                                Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown, child: Text(baslik, style: yazi(30, renk: Colors.white)))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(yan, 14, yan, 24 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom),
                    child: Column(children: [for (final (i, w) in kartlar.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 12), child: w)]),
                  ),
                ],
              ),
            );
          }),
        ),
      );
}
