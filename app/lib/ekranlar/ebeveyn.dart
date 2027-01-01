// Ebeveyn bölümü. Her açılışta ve uygulama arka plandan dönünce kapıdan geçilir.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/karakter.dart';
import 'ebeveyn_grafik.dart';
import 'ebeveyn_kapi.dart';
import 'ebeveyn_konular.dart';
import 'ebeveyn_parcalar.dart';

class EbeveynEkrani extends StatefulWidget {
  const EbeveynEkrani({super.key});

  @override
  State<EbeveynEkrani> createState() => _EbeveynEkraniState();
}

class _EbeveynEkraniState extends State<EbeveynEkrani> with WidgetsBindingObserver {
  bool _acik = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Telefon açık bırakılıp çocuğa verilirse ayarlar yeniden kilitlenir
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.paused || !_acik || !mounted) return;
    final rota = ModalRoute.of(context);
    Navigator.of(context).popUntil((r) => r == rota || r.isFirst);
    setState(() => _acik = false);
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: _acik
            ? const _Panel()
            : EbeveynKapisi(
                onGecti: () => setState(() => _acik = true),
                onVazgec: () => Navigator.of(context).maybePop(),
              ),
      );
}

class _Panel extends StatefulWidget {
  const _Panel();

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> with SingleTickerProviderStateMixin {
  late final _giris = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  Timer? _ruhSure;
  Ruh _ruh = Ruh.bosta;

  /// Raporu gösterilen çocuk. Oynayan profili değiştirmez.
  String? _gorunen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_giris.isAnimating || _giris.isCompleted) return;
    hareketAz(context) ? _giris.value = 1 : _giris.forward();
  }

  @override
  void dispose() {
    _ruhSure?.cancel();
    _giris.dispose();
    super.dispose();
  }

  void _sevindir() {
    _ruhSure?.cancel();
    setState(() => _ruh = Ruh.mutlu);
    _ruhSure = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _ruh = Ruh.bosta);
    });
  }

  void _cik(Durum d) {
    final n = Navigator.of(context);
    // Son profil silindiyse harita boş kalmasın: ilk ekrana (profiller) dönülür
    d.profil == null ? n.popUntil((r) => r.isFirst) : unawaited(n.maybePop());
  }

  Future<void> _sil(Durum d, Profil p) async {
    final evet = await showDialog<bool>(context: context, barrierColor: Renk.murekkep.withValues(alpha: .6), builder: (c) => _SilmeOnayi(p));
    if (evet != true || !mounted) return;
    setState(() => _gorunen = null);
    d.profilSil(p.id);
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Durum>();
    final p = d.profiller.where((p) => p.id == _gorunen).firstOrNull ?? d.profil ?? d.profiller.firstOrNull;
    return Scaffold(
      body: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Column(
          children: [
            Container(height: MediaQuery.paddingOf(context).top, color: Renk.murekkep),
            Expanded(
              child: LayoutBuilder(builder: (context, k) {
                final cift = k.maxWidth >= 700;
                final yan = max(16.0, (k.maxWidth - 900) / 2);
                final kartlar = _kartlar(d, p, cift);
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [
                      _Baslik(durum: d, profil: p, ruh: _ruh, yan: yan, onCik: () => _cik(d), onSec: (id) => setState(() => _gorunen = id)),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // İlk kartlar lacivert başlığın üstüne biner
                          const Positioned(top: -1, left: 0, right: 0, height: 23, child: ColoredBox(color: Renk.murekkep)),
                          Padding(
                            padding: EdgeInsets.fromLTRB(yan, 0, yan, 24 + MediaQuery.paddingOf(context).bottom),
                            child: cift
                                ? Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: _sutun([kartlar.$1, ...kartlar.$3])),
                                      const SizedBox(width: 14),
                                      Expanded(child: _sutun([kartlar.$2, ...kartlar.$4])),
                                    ],
                                  )
                                : _sutun([kartlar.$1, kartlar.$2, ...kartlar.$3, ...kartlar.$4]),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sutun(List<Widget?> l) {
    final dolu = l.nonNulls.toList();
    return Column(
      children: [
        for (final (i, w) in dolu.indexed)
          Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 12), child: _Gir(_giris, i, child: w)),
      ],
    );
  }

  /// (grafik, konular, sol alt, sağ alt)
  (Widget?, Widget?, List<Widget?>, List<Widget?>) _kartlar(Durum d, Profil? p, bool cift) => (
        p == null
            ? EbeveynKart(baslik: 'Çocuk profili yok', child: Text('Geri dönüp yeni bir profil ekleyebilirsiniz.', style: yazi(16, kalinlik: FontWeight.w600)))
            : EbeveynKart(
                baslik: 'Günlük dakika',
                yanBosluk: 0,
                child: HaftaGrafigi(key: ValueKey('grafik_${p.id}'), gunler: sonYediGun(d, p), ad: p.ad, onDokun: _sevindir, yukseklik: cift ? 250 : 176),
              ),
        p == null ? null : EbeveynKart(key: ValueKey('konular_${p.id}'), baslik: 'Konular', child: KonuListesi(konuSatirlari(p), ad: p.ad)),
        [
          _SureKarti(d, onDegis: _sevindir),
          EbeveynKart(
            child: Column(
              children: [
                AnahtarSatiri(
                  key: const ValueKey('ses'),
                  baslik: 'Ses ve seslendirme',
                  aciklama: d.sesAcik ? 'Açık' : 'Kapalı',
                  simge: d.sesAcik ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  acik: d.sesAcik,
                  onDegis: (v) {
                    d.sesAyarla(v);
                    _sevindir();
                  },
                ),
                ValueListenableBuilder(valueListenable: Ses.turkceSesYok, builder: (_, yok, _) => yok ? const _SesPaketiYok() : const SizedBox()),
              ],
            ),
          ),
          EbeveynKart(
            renk: const Color(0xFFE9E5FB),
            child: AnahtarSatiri(
              key: const ValueKey('demo'),
              baslik: 'Demo: tüm adaları aç',
              aciklama: 'Yalnızca deneme içindir. Yayından önce kaldırılır.',
              simge: d.demoAcik ? Icons.lock_open_rounded : Icons.lock_rounded,
              zemin: Colors.white,
              acik: d.demoAcik,
              onDegis: (v) {
                d.demoAyarla(v);
                _sevindir();
              },
            ),
          ),
          if (cift) const _GizlilikKarti(),
        ],
        [
          const _ProKarti(),
          if (!cift) const _GizlilikKarti(),
          if (p != null)
            EbeveynKart(
              baslik: 'Profil',
              child: ZiplayanDugme(
                key: const ValueKey('profil_sil'),
                renk: const Color(0xFFFFE1DB),
                altRenk: const Color(0xFFF0B9AE),
                kalinlik: 4,
                yaricap: 22,
                onTap: () => _sil(d, p),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.delete_rounded, color: Color(0xFFA32A1A), size: 24),
                      const SizedBox(width: 8),
                      Text('${p.ad} profilini sil', style: yazi(17, renk: const Color(0xFFA32A1A))),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

/// Kartlar ilk açılışta sırayla yükselir
class _Gir extends StatelessWidget {
  const _Gir(this.a, this.sira, {required this.child});
  final Animation<double> a;
  final int sira;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, c) {
          final t = ((a.value - sira.clamp(0, 5) * .09) / .5).clamp(0.0, 1.0);
          return Transform.translate(offset: Offset(0, 46 * (1 - Curves.easeOutBack.transform(t))), child: c);
        },
        child: child,
      );
}

class _Baslik extends StatelessWidget {
  const _Baslik({required this.durum, required this.profil, required this.ruh, required this.yan, required this.onCik, required this.onSec});
  final Durum durum;
  final Profil? profil;
  final Ruh ruh;
  final double yan;
  final VoidCallback onCik;
  final ValueChanged<String> onSec;

  @override
  Widget build(BuildContext context) {
    final p = profil;
    final toplam = p == null ? 0 : sonYediGun(durum, p).fold(0, (t, g) => t + g.dakika);
    return ColoredBox(
      color: Renk.murekkep,
      child: Stack(
        children: [
          const Positioned.fill(child: IsaretZemini(renk: Color(0xFF26366B))),
          Padding(
            padding: EdgeInsets.fromLTRB(yan, 12, yan, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GeriDugmesi(durum.profil == null ? 'Profillere dön' : 'Haritaya dön', key: const ValueKey('ebeveyn_geri'), onTap: onCik),
                if (durum.profiller.length > 1) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final c in durum.profiller) _CocukDugmesi(c, secili: c.id == p?.id, onTap: () => onSec(c.id)),
                    ],
                  ),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 16),
                        child: Semantics(
                          header: true,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [...o, ?c]),
                            child: Column(
                              key: ValueKey('${p?.id}$toplam'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final s in p == null ? ['Ebeveyn bölümü'] : ['${p.ad} son 7 günde', toplam == 0 ? 'hiç oynamadı' : '$toplam dakika oynadı'])
                                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(s, style: yazi(30, renk: Colors.white, satir: 1.18))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (p != null) ...[
                      const SizedBox(width: 8),
                      Karakter(key: ValueKey('karakter_${p.id}'), tur: p.tur, kiyafet: p.kiyafet, ruh: ruh, boyut: 86),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CocukDugmesi extends StatelessWidget {
  const _CocukDugmesi(this.p, {required this.secili, required this.onTap});
  final Profil p;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: secili,
        child: ZiplayanDugme(
          key: ValueKey('cocuk_${p.id}'),
          etiket: '${p.ad}, ${p.sinif}. sınıf raporu',
          renk: secili ? Renk.gunes : const Color(0xFF3A4C86),
          altRenk: secili ? Renk.gunesKoyu : const Color(0xFF121D40),
          kalinlik: 4,
          dolgu: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (secili) const Padding(padding: EdgeInsets.only(right: 5), child: Icon(Icons.check_rounded, size: 21, color: Renk.murekkep)),
              Text(p.ad, style: yazi(17, renk: secili ? Renk.murekkep : Colors.white)),
            ],
          ),
        ),
      );
}

class _SureKarti extends StatelessWidget {
  const _SureKarti(this.d, {required this.onDegis});
  final Durum d;
  final VoidCallback onDegis;

  void _ayarla(int v) {
    d.sureSiniriAyarla(v);
    onDegis();
  }

  @override
  Widget build(BuildContext context) {
    final s = d.sureSiniri;
    return EbeveynKart(
      child: Row(
        children: [
          SureSaati(s, boyut: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text('Günlük süre sınırı', style: yazi(18, satir: 1.15))),
                const SizedBox(height: 2),
                Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    layoutBuilder: (c, o) => Stack(alignment: Alignment.centerLeft, children: [...o, ?c]),
                    transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), alignment: Alignment.centerLeft, child: FadeTransition(opacity: a, child: c)),
                    child: Text(s == 0 ? 'Sınırsız' : '$s dakika', key: ValueKey('sinir_$s'), style: yazi(17, kalinlik: FontWeight.w600)),
                  ),
                ),
                if (s > 0) FittedBox(fit: BoxFit.scaleDown, child: Text('Her çocuk için ayrı', style: yazi(14, kalinlik: FontWeight.w600))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _dugme('sure_eksi', Icons.remove_rounded, 'Süreyi 15 dakika azalt', s > 0 ? () => _ayarla(s - 15) : null),
          const SizedBox(width: 8),
          _dugme('sure_arti', Icons.add_rounded, 'Süreyi 15 dakika artır', s < 120 ? () => _ayarla(s + 15) : null),
        ],
      ),
    );
  }

  Widget _dugme(String k, IconData i, String e, VoidCallback? f) => ZiplayanDugme(
        key: ValueKey(k),
        etiket: e,
        renk: f == null ? const Color(0xFFF0F4F8) : const Color(0xFFDDE8F1),
        altRenk: f == null ? const Color(0xFFE2E9F0) : const Color(0xFFB4C6D6),
        kalinlik: 4,
        dolgu: EdgeInsets.zero,
        onTap: f,
        child: SizedBox.square(dimension: 48, child: Icon(i, size: 30, color: Renk.murekkep.withValues(alpha: f == null ? .3 : 1))),
      );
}

class _ProKarti extends StatelessWidget {
  const _ProKarti();

  @override
  Widget build(BuildContext context) => EbeveynKart(
        renk: Renk.gunes,
        baslik: 'Pro yakında',
        child: Column(
          children: [
            for (final (i, m) in const [(Icons.map_rounded, 'Tüm adalar'), (Icons.groups_rounded, '4 çocuk profili'), (Icons.insights_rounded, 'Ayrıntılı rapor')])
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Container(width: 38, height: 38, decoration: const BoxDecoration(color: Color(0xFFFFE08A), shape: BoxShape.circle), child: Icon(i, color: Renk.murekkep, size: 23)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(m, style: yazi(17, kalinlik: FontWeight.w700))),
                  ],
                ),
              ),
          ],
        ),
      );
}

/// Türkçe ses bulunamadıysa seslendirme çalışmaz: ebeveyne nedeni ve çaresi söylenir
class _SesPaketiYok extends StatelessWidget {
  const _SesPaketiYok();

  String get _care => switch (defaultTargetPlatform) {
        _ when kIsWeb => 'Bu tarayıcıda Türkçe ses yok. Başka bir tarayıcı deneyin.',
        TargetPlatform.iOS => 'Ayarlar’da Erişilebilirlik bölümünü açın, seslendirilen içerik sesleri arasından Türkçeyi indirin.',
        _ => 'Cihazın ayarlarında “metin okuma” diye arayın ve Türkçe ses verisini yükleyin.',
      };

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('ses_paketi_yok'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFFF1C9), borderRadius: BorderRadius.circular(18)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_rounded, color: Renk.murekkep, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Türkçe ses paketi yüklü değil', style: yazi(17, satir: 1.25)),
                  Text('Sorular sesli okunamaz. $_care${kIsWeb ? '' : ' Sonra uygulamayı kapatıp yeniden açın.'}', style: yazi(15, kalinlik: FontWeight.w600, satir: 1.32)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _GizlilikKarti extends StatelessWidget {
  const _GizlilikKarti();

  @override
  Widget build(BuildContext context) => EbeveynKart(
        baslik: 'Gizlilik',
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_rounded, color: Renk.yaprak, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bu sürümde takma ad, ilerleme ve ayarlar yalnızca bu cihazda tutulur. Uygulama hiçbir bilgi göndermez, reklam göstermez. '
                    'Soruları cihazın kendi metin okuma hizmeti seslendirir.'
                    '${defaultTargetPlatform == TargetPlatform.iOS ? ' iCloud yedeği açıksa kayıtlar sizin yedeğinizde de yer alır.' : ''}',
                    style: yazi(16, kalinlik: FontWeight.w600, satir: 1.32),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ZiplayanDugme(
              key: const ValueKey('lisanslar'),
              renk: const Color(0xFFDDF1F6),
              altRenk: const Color(0xFFA9D3DE),
              kalinlik: 4,
              yaricap: 22,
              onTap: () => showLicensePage(context: context, applicationName: 'Matematik Macerası'),
              child: Row(
                children: [
                  const Icon(Icons.description_rounded, color: Renk.murekkep, size: 24),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Lisanslar', style: yazi(17))),
                  const Icon(Icons.chevron_right_rounded, color: Renk.murekkep, size: 26),
                ],
              ),
            ),
          ],
        ),
      );
}

class _SilmeOnayi extends StatelessWidget {
  const _SilmeOnayi(this.p);
  final Profil p;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Karakter(tur: p.tur, kiyafet: p.kiyafet, ruh: Ruh.dusunuyor, boyut: 88)),
                const SizedBox(height: 10),
                Semantics(header: true, child: Text('${p.ad} profili silinsin mi?', textAlign: TextAlign.center, style: yazi(24))),
                const SizedBox(height: 8),
                Text('Yıldızları, çıkartmaları ve ilerlemesi bu cihazdan silinir. Bu işlem geri alınamaz.', textAlign: TextAlign.center, style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
                const SizedBox(height: 18),
                ZiplayanDugme(key: const ValueKey('sil_vazgec'), renk: const Color(0xFFDDF1F6), altRenk: const Color(0xFFA9D3DE), onTap: () => Navigator.of(context).pop(false), child: Text('Vazgeç', style: yazi(20))),
                const SizedBox(height: 10),
                ZiplayanDugme(key: const ValueKey('sil_evet'), renk: Renk.narKoyu, onTap: () => Navigator.of(context).pop(true), child: Text('Evet, sil', style: yazi(20, renk: Colors.white))),
              ],
            ),
          ),
        ),
      );
}
