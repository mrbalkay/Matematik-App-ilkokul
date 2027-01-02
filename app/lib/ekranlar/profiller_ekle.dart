// Yeni çocuk: takma ad, karakter ve sınıf tek ekranda seçilir.

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/kullanim.dart';
import '../cekirdek/ses.dart';
import '../cekirdek/tema.dart';
import '../karakterler/efektler.dart';
import '../karakterler/karakter.dart';
import '../uygulama.dart';
import 'harita.dart';
import 'harita_balon.dart';
import 'harita_cizim.dart';
import 'muzik_dugmesi.dart';
import 'profiller.dart';
import 'profiller_zemin.dart';

class CocukEkleEkrani extends StatefulWidget {
  const CocukEkleEkrani({super.key});

  @override
  State<CocukEkleEkrani> createState() => _CocukEkleEkraniState();
}

class _CocukEkleEkraniState extends State<CocukEkleEkrani> with SingleTickerProviderStateMixin {
  final _ad = TextEditingController();
  final _odak = FocusNode();
  late final _titre = AnimationController(vsync: this, duration: const Duration(milliseconds: 700), value: 1);
  int _sinif = 1;
  KarakterTuru _tur = KarakterTuru.kedi;
  KarakterTuru? _sevinen;
  Timer? _sevincSure, _gecis;
  bool _bitti = false;

  /// Geniş ekranda yazı ve kutu büyütmesi
  double _g = 1;

  bool get _hazir => _ad.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _ad.addListener(() => setState(() {}));
    _odak.addListener(() => setState(() {}));
    Ses.konus('Merhaba! Sana ne diyelim? Arkadaşını ve sınıfını da seç.');
  }

  @override
  void dispose() {
    _sevincSure?.cancel();
    _gecis?.cancel();
    _ad.dispose();
    _odak.dispose();
    _titre.dispose();
    // Başlarken söylenen selam harita açılırken kesilmesin
    if (!_bitti) Ses.sus();
    super.dispose();
  }

  void _turSec(KarakterTuru t) {
    if (_bitti) return;
    HapticFeedback.lightImpact();
    Ses.cal(karakterSesi(t));
    Ses.konus('Merhaba! Ben ${t.ad}.');
    _sevincSure?.cancel();
    setState(() {
      _tur = t;
      _sevinen = t;
    });
    _sevincSure = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && !_bitti) setState(() => _sevinen = null);
    });
  }

  void _adIste() {
    if (_hazir || _bitti) return;
    _odak.requestFocus();
    unawaited(_titre.forward(from: 0));
    Ses.konus('Önce takma adını yaz.');
  }

  void _basla() {
    if (_bitti || !_hazir) return;
    final p = context.read<Durum>().profilEkle(_ad.text, _sinif, _tur);
    if (p == null) {
      // Dört çocuk dolmuş: profillere dönülür
      unawaited(Navigator.of(context).maybePop());
      return;
    }
    Kullanim.olay('profil_eklendi', {'sinif': _sinif, 'karakter': _tur.name});
    _odak.unfocus();
    Ses.cal(Efekt.kutlama);
    Ses.konus('Merhaba, ${p.ad}!');
    setState(() {
      _bitti = true;
      _sevinen = _tur;
    });
    _gecis = Timer(Duration(milliseconds: hareketAz(context) ? 300 : 1000), () {
      if (mounted) unawaited(Navigator.of(context).pushReplacement(gecis<void>(const HaritaEkrani())));
    });
  }

  Ruh _ruh(KarakterTuru t) => _sevinen == t ? Ruh.mutlu : Ruh.bosta;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Renk.gunes,
    body: PopScope(
      canPop: !_bitti,
      child: GunesZemin(
        tepeler: false,
        merkez: .25,
        builder: (context, saat) => SafeArea(
          child: LayoutBuilder(
            builder: (context, k) {
              final klavye = MediaQuery.viewInsetsOf(context).bottom > 0 || k.maxHeight < 500;
              final w = min(k.maxWidth, 680.0), genis = w > 520;
              _g = genis ? 1.3 : 1;
              // Yeterince yer varsa seçilen karakter büyük görünür ve konuşur
              final yer = k.maxHeight - 64 - 92 - (genis ? 560 : 388), onizleme = !klavye && yer > 90;
              return Center(
                child: SizedBox(
                  width: w,
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          _ust(),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: max(0, k.maxHeight - 64 - 92)),
                                child: Column(
                                  mainAxisAlignment: klavye ? MainAxisAlignment.start : MainAxisAlignment.spaceEvenly,
                                  children: [if (onizleme) _onizleme(min(yer, genis ? 260 : 170)), _adBolumu(), const SizedBox(height: 10), _karakterBolumu(w - 40, genis), const SizedBox(height: 10), _sinifBolumu(genis), const SizedBox(height: 6)],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 92,
                            child: Center(
                              child: Listener(
                                onPointerUp: (_) => _adIste(),
                                child: _BaslaDugmesi(hazir: _hazir, onTap: _basla, saat: saat),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_bitti && !hareketAz(context))
                        Positioned.fill(
                          child: Center(
                            child: Patlama(boyut: w * .9, adet: 34, sekil: ParcacikSekli.yildiz, sure: const Duration(milliseconds: 1000)),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _ust() => SizedBox(
    height: 64,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          ZiplayanDugme(
            key: const ValueKey('ekle_geri'),
            etiket: 'Geri dön',
            dolgu: EdgeInsets.zero,
            kalinlik: 4,
            altRenk: Renk.gunesKoyu,
            onTap: () => unawaited(Navigator.of(context).maybePop()),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Renk.murekkep),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Yeni oyuncu', style: yazi(30 * _g)),
              ),
            ),
          ),
          const MuzikDugmesi(),
        ],
      ),
    ),
  );

  Widget _onizleme(double boy) {
    final ad = _ad.text.trim();
    return SizedBox(
      height: boy,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Karakter(key: const ValueKey('onizleme'), tur: _tur, ruh: _bitti ? Ruh.dans : _ruh(_tur), boyut: boy / 1.2),
          const SizedBox(width: 6),
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(bottom: boy * .34),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: KonusmaBalonu(ad.isEmpty ? 'Merhaba!\nSana ne diyelim?' : 'Merhaba,\n$ad!', key: ValueKey('selam_${ad.isEmpty}_${_tur.name}'), boy: 19 * _g, kuyruk: .12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _baslik(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    // Okuyamayan çocuk dokununca duyar
    child: GestureDetector(
      excludeFromSemantics: true,
      onTap: () => Ses.konus(s),
      child: Text(s, style: yazi(20 * _g)),
    ),
  );

  Widget _adBolumu() => AnimatedBuilder(
    animation: _titre,
    builder: (_, child) => Transform.translate(offset: Offset(_titre.value < 1 ? 14 * sal(_titre.value * .8, hiz: 26, son: 4) : 0, 0), child: child),
    child: Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 60 * _g,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: _odak.hasFocus ? Renk.murekkep : Colors.white, width: 4),
            boxShadow: const [BoxShadow(color: Renk.gunesKoyu, offset: Offset(0, 5))],
          ),
          alignment: Alignment.center,
          child: TextField(
            key: const ValueKey('ad_alani'),
            controller: _ad,
            focusNode: _odak,
            enabled: !_bitti,
            textAlign: TextAlign.center,
            style: yazi(25 * _g, satir: 1.2),
            cursorColor: Renk.nar,
            cursorWidth: 3,
            maxLength: 12,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
            decoration: InputDecoration(
              isCollapsed: true,
              counterText: '',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              hintText: 'Takma adın',
              hintStyle: yazi(25 * _g, kalinlik: FontWeight.w700, renk: const Color(0xFF6B769A), satir: 1.2),
            ),
          ),
        ),
        const SizedBox(height: 11),
        Text(
          'Gerçek adını ve soyadını değil, bir takma ad yaz.',
          textAlign: TextAlign.center,
          style: yazi(15 * _g, kalinlik: FontWeight.w700),
        ),
      ],
    ),
  );

  Widget _karakterBolumu(double w, bool genis) {
    final ara = genis ? 14.0 : 8.0, kw = (w - ara * 3) / 4, kar = kw * .84;
    return Column(
      children: [
        _baslik('Arkadaşını seç'),
        Row(
          children: [
            for (final (i, t) in KarakterTuru.values.indexed) ...[
              if (i > 0) SizedBox(width: ara),
              _Secenek(
                key: ValueKey('tur_${t.name}'),
                etiket: t.ad,
                secili: _tur == t,
                genislik: kw,
                boy: kar * 1.15 + 14 + 24 * _g,
                renk: profilRenkleri[i],
                onTap: () => _turSec(t),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Karakter(tur: t, ruh: _ruh(t), boyut: kar, dokunulur: false),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(t.ad, style: yazi(16 * _g)),
                    ),
                    const SizedBox(height: 5),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _sinifBolumu(bool genis) => Column(
    children: [
      _baslik('Kaçıncı sınıftasın?'),
      Row(
        children: [
          for (var n = 1; n <= 4; n++) ...[
            if (n > 1) SizedBox(width: genis ? 14 : 8),
            Expanded(
              child: _Secenek(
                key: ValueKey('sinif_$n'),
                etiket: '$n. sınıf',
                secili: _sinif == n,
                boy: 70 * _g,
                renk: const [Renk.denizAcik, Color(0xFFFFB59F), Color(0xFFBDB2F5), Color(0xFFFF9C8B)][n - 1],
                onTap: () {
                  if (_bitti) return;
                  HapticFeedback.lightImpact();
                  Ses.cal(Efekt.dokun);
                  Ses.konus('$n. sınıf');
                  setState(() => _sinif = n);
                },
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$n', style: yazi(32 * _g, satir: 1)),
                      Text('sınıf', style: yazi(15 * _g, kalinlik: FontWeight.w700, satir: 1)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}

/// Seçilebilir kutu: seçilince zıplar, renklenir, kalın çerçeve ve onay işareti alır
class _Secenek extends StatefulWidget {
  const _Secenek({super.key, required this.etiket, required this.secili, this.genislik, required this.boy, required this.renk, required this.onTap, required this.child});
  final String etiket;
  final bool secili;
  final double? genislik;
  final double boy;
  final Color renk;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Secenek> createState() => _SecenekState();
}

class _SecenekState extends State<_Secenek> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000), value: 1);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.secili,
    label: widget.etiket,
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!hareketAz(context)) unawaited(_c.forward(from: 0));
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final y = _c.value < 1 ? _c.value : -1.0, e = .13 * sal(y);
          return Transform(alignment: Alignment.bottomCenter, transform: Matrix4.translationValues(0, zipla(y, 12), 0)..scaleByDouble(1 + e, 1 - e, 1, 1), child: child);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: widget.genislik ?? double.infinity,
              height: widget.boy,
              decoration: BoxDecoration(
                color: widget.secili ? widget.renk : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: widget.secili ? Renk.murekkep : Colors.white, width: 4),
                boxShadow: const [BoxShadow(color: Renk.gunesKoyu, offset: Offset(0, 5))],
              ),
              child: widget.child,
            ),
            Positioned(
              right: -5,
              top: -7,
              child: AnimatedScale(
                scale: widget.secili ? 1 : 0,
                duration: const Duration(milliseconds: 320),
                curve: widget.secili ? Curves.easeOutBack : Curves.easeIn,
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Renk.yaprakKoyu, shape: BoxShape.circle),
                  child: Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(Icons.check_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BaslaDugmesi extends StatelessWidget {
  const _BaslaDugmesi({required this.hazir, required this.onTap, required this.saat});
  final bool hazir;
  final VoidCallback onTap;
  final ZeminSaati saat;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: saat,
    builder: (_, c) {
      final k = hazir ? .03 * sin((saat.t - 10) * 4) : 0.0;
      return Transform.scale(scaleX: 1 + k, scaleY: 1 - k * .5, child: c);
    },
    child: ZiplayanDugme(
      key: const ValueKey('basla'),
      renk: hazir ? Renk.nar : const Color(0xFFF3E3B4),
      altRenk: hazir ? Renk.narKoyu : const Color(0xFFDDC27A),
      yaricap: 34,
      kalinlik: 7,
      dolgu: const EdgeInsets.symmetric(horizontal: 56, vertical: 12),
      onTap: hazir ? onTap : null,
      child: Text('Başla!', style: yazi(28, renk: hazir ? Colors.white : const Color(0xFF7D6B3A))),
    ),
  );
}
