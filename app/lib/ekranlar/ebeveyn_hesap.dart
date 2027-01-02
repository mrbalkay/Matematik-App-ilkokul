// Ebeveyn hesabı: kart, giriş ve kayıt formu, hesap ekranı, yedek seçimi. Hepsi ebeveyn kapısının ardındadır.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cekirdek/derleme.dart';
import '../cekirdek/durum.dart';
import '../cekirdek/hesap.dart';
import '../cekirdek/sunucu.dart';
import '../cekirdek/tema.dart';
import '../uygulama.dart';
import 'ebeveyn_hatirlatma.dart' show EbeveynSayfasi;
import 'ebeveyn_parcalar.dart';

const _ay = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

/// "31 Aralık 2027"
String tarihYazi(DateTime t) => '${t.toLocal().day} ${_ay[t.toLocal().month - 1]} ${t.toLocal().year}';

/// Gizlilik metni: telefonun tarayıcısında açılır. Yalnızca ebeveyn bölümünden çağrılır.
Future<void> gizlilikAc(BuildContext context) async {
  final adres = context.read<Sunucu?>()?.sayfa('/gizlilik') ?? Uri.parse('$sunucuAdresi/gizlilik');
  final mesaj = ScaffoldMessenger.maybeOf(context);
  var oldu = false;
  try {
    oldu = await launchUrl(adres, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!oldu) mesaj?.showSnackBar(SnackBar(content: Text('Tarayıcı açılamadı. Adres: $adres')));
}

void _ac(BuildContext c, Widget e) => unawaited(Navigator.of(c).push(gecis<void>(e)));

/// Pro hesaba işlenir: hesabı olmayan önce açar ya da giriş yapar, kod penceresi ardından gelir
void hediyeKoduAc(BuildContext c) => _ac(c, c.read<Hesap?>()?.acik ?? false ? const HesapEkrani(kodAc: true) : const HesapFormu(kayit: true, kodIcin: true));

/// Ebeveyn bölümündeki özet kart
class HesapKarti extends StatelessWidget {
  const HesapKarti(this.h, {super.key});
  final Hesap h;

  @override
  Widget build(BuildContext context) {
    final u = h.uye;
    return EbeveynKart(
      baslik: 'Ebeveyn hesabı',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!h.acik || u == null) ...[
            if (h.oturumDustu) const Padding(padding: EdgeInsets.only(bottom: 10), child: BilgiKutusu(ust: 0, baslik: 'Oturumunuz kapandı', metin: 'Yedeklemenin sürmesi için yeniden giriş yapın. Bu cihazdaki ilerleme duruyor.')),
            Text('İsteğe bağlıdır; oyunlar hesapsız da oynanır.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
            for (final (s, m) in [(Icons.cloud_done_rounded, 'İlerlemeyi yedekleyin'), (Icons.phonelink_rounded, 'Yeni telefona ya da tablete taşıyın'), if (Derleme.kodGirisi) (Icons.card_membership_rounded, 'Hediye koduyla Pro’yu açın')]) _Madde(s, m),
            const SizedBox(height: 12),
            ZiplayanDugme(key: const ValueKey('hesap_ac'), renk: Renk.murekkep, altRenk: Colors.black, kalinlik: 4, yaricap: 22, onTap: () => _ac(context, const HesapFormu(kayit: true)), child: FittedBox(child: Text('Hesap aç', style: yazi(18, renk: Colors.white)))),
            const SizedBox(height: 8),
            SatirDugmesi(key: const ValueKey('hesap_giris'), simge: Icons.login_rounded, metin: 'Hesabım var, giriş yap', onTap: () => _ac(context, const HesapFormu(kayit: false))),
          ] else ...[
            Text(u.eposta, key: const ValueKey('hesap_eposta'), style: yazi(17, kalinlik: FontWeight.w700, satir: 1.25)),
            Text(
              [
                if (!u.dogrulandi) 'E-posta doğrulanmadı',
                h.sonYedek == null ? 'Henüz yedeklenmedi' : 'Son yedek: ${tarihYazi(h.sonYedek!)}',
              ].join('. '),
              style: yazi(15, kalinlik: FontWeight.w600, renk: solukMurekkep, satir: 1.3),
            ),
            if (h.cakisma != null) const BilgiKutusu(baslik: 'Yedek için seçim gerekiyor', metin: 'Hesabınızda bu cihazdakinden farklı bir yedek var. Hangisinin kalacağını seçin.'),
            const SizedBox(height: 12),
            SatirDugmesi(key: const ValueKey('hesap_yonet'), simge: Icons.manage_accounts_rounded, metin: 'Yedek ve hesap ayarları', onTap: () => _ac(context, const HesapEkrani())),
          ],
        ],
      ),
    );
  }
}

class _Madde extends StatelessWidget {
  const _Madde(this.simge, this.metin);
  final IconData simge;
  final String metin;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Icon(simge, color: Renk.yaprakKoyu, size: 24),
            const SizedBox(width: 10),
            Expanded(child: Text(metin, style: yazi(16, kalinlik: FontWeight.w700, satir: 1.25))),
          ],
        ),
      );
}

/// Ebeveyn formlarının metin alanı
class EbeveynAlani extends StatelessWidget {
  const EbeveynAlani({super.key, required this.etiket, required this.denetci, this.gizli = false, this.tur, this.ipuclari, this.sonIslem, this.onBitti, this.hata, this.buyukHarf = false});
  final String etiket;
  final TextEditingController denetci;
  final bool gizli, buyukHarf;
  final TextInputType? tur;
  final List<String>? ipuclari;
  final TextInputAction? sonIslem;
  final VoidCallback? onBitti;
  final String? hata;

  @override
  Widget build(BuildContext context) => TextField(
        controller: denetci,
        obscureText: gizli,
        keyboardType: tur,
        autofillHints: ipuclari,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: buyukHarf ? TextCapitalization.characters : TextCapitalization.none,
        textInputAction: sonIslem ?? TextInputAction.next,
        onSubmitted: (_) => onBitti?.call(),
        style: yazi(18, kalinlik: FontWeight.w600, satir: 1.3),
        decoration: InputDecoration(
          labelText: etiket,
          labelStyle: yazi(16, kalinlik: FontWeight.w600, renk: solukMurekkep),
          errorText: hata,
          errorMaxLines: 3,
          errorStyle: yazi(14, kalinlik: FontWeight.w600, renk: const Color(0xFFA32A1A), satir: 1.25),
          filled: true,
          fillColor: const Color(0xFFF2F7FA),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFC6D6E2), width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Renk.deniz, width: 3)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFA32A1A), width: 2)),
          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFA32A1A), width: 3)),
        ),
      );
}

/// İstek sürerken bekletir, hatayı ebeveyne yazar
mixin _Istek<T extends StatefulWidget> on State<T> {
  bool mesgul = false;
  String? hata;

  Future<bool> calistir(Future<void> Function() is_) async {
    if (mesgul) return false;
    setState(() {
      mesgul = true;
      hata = null;
    });
    String? h;
    try {
      await is_();
    } on SunucuHatasi catch (e) {
      h = e.mesaj;
    }
    if (mounted) {
      setState(() {
        mesgul = false;
        hata = h;
      });
    }
    return h == null;
  }
}

Widget _hataYazisi(String? h) => AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: h == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                key: const ValueKey('form_hata'),
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFE1DB), borderRadius: BorderRadius.circular(16)),
                child: Text(h, style: yazi(16, kalinlik: FontWeight.w600, renk: const Color(0xFF8A2316), satir: 1.3)),
              ),
            ),
    );

class _Gonder extends StatelessWidget {
  const _Gonder(this.metin, {super.key, required this.mesgul, required this.onTap, this.tehlikeli = false});
  final String metin;
  final bool mesgul, tehlikeli;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ZiplayanDugme(
        renk: onTap == null ? const Color(0xFFC5CFD9) : (tehlikeli ? Renk.narKoyu : Renk.yaprakKoyu),
        yaricap: 22,
        onTap: mesgul ? null : onTap,
        child: mesgul
            ? Semantics(label: 'Bekleyin', child: const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)))
            : FittedBox(child: Text(metin, style: yazi(19, renk: Colors.white))),
      );
}

bool epostaGecerli(String s) => s.trim().length <= 190 && RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]{2,}$').hasMatch(s.trim());

class HesapFormu extends StatefulWidget {
  const HesapFormu({super.key, required this.kayit, this.kodIcin = false});
  final bool kayit;

  /// Hediye kodu için gelindi: giriş bitince kod penceresi açılır
  final bool kodIcin;

  @override
  State<HesapFormu> createState() => _HesapFormuState();
}

class _HesapFormuState extends State<HesapFormu> with _Istek {
  late bool _kayit = widget.kayit;
  bool _onay = false, _goster = false, _denendi = false;
  final _eposta = TextEditingController(), _sifre = TextEditingController();

  @override
  void dispose() {
    _eposta.dispose();
    _sifre.dispose();
    super.dispose();
  }

  String? get _epostaHata => !_denendi || epostaGecerli(_eposta.text) ? null : 'Geçerli bir e-posta adresi yazın.';
  String? get _sifreHata => !_denendi || (_kayit ? _sifre.text.length >= 8 : _sifre.text.isNotEmpty) ? null : (_kayit ? 'Şifre en az 8 karakter olmalı.' : 'Şifrenizi yazın.');

  Future<void> _gonder() async {
    setState(() => _denendi = true);
    if (_epostaHata != null || _sifreHata != null) return;
    if (_kayit && !_onay) {
      setState(() => hata = 'Devam etmek için gizlilik metnini onaylayın.');
      return;
    }
    FocusScope.of(context).unfocus();
    final h = context.read<Hesap?>()!;
    if (!await calistir(() => _kayit ? h.kayitOl(_eposta.text, _sifre.text) : h.girisYap(_eposta.text, _sifre.text)) || !mounted) return;
    TextInput.finishAutofillContext();
    unawaited(Navigator.of(context).pushReplacement(gecis<void>(HesapEkrani(kodAc: widget.kodIcin))));
  }

  @override
  Widget build(BuildContext context) => EbeveynSayfasi(
        baslik: _kayit ? 'Hesap aç' : 'Giriş yap',
        kartlar: [
          if (widget.kodIcin) const BilgiKutusu(ust: 0, baslik: 'Hediye kodunuz için', metin: 'Pro hesabınıza işlenir; telefon değişse de kalır. Hesap açın ya da giriş yapın, ardından kodu yazın.'),
          EbeveynKart(
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_kayit ? 'Hesap ebeveyne aittir; kendi adresinizi yazın.' : 'Ebeveyn hesabınızın bilgilerini yazın.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
                  const SizedBox(height: 14),
                  EbeveynAlani(key: const ValueKey('form_eposta'), etiket: 'E-posta', denetci: _eposta, tur: TextInputType.emailAddress, ipuclari: const [AutofillHints.username, AutofillHints.email], hata: _epostaHata),
                  const SizedBox(height: 12),
                  EbeveynAlani(key: const ValueKey('form_sifre'), etiket: _kayit ? 'Şifre (en az 8 karakter)' : 'Şifre', denetci: _sifre, gizli: !_goster, ipuclari: [_kayit ? AutofillHints.newPassword : AutofillHints.password], sonIslem: TextInputAction.done, onBitti: () => unawaited(_gonder()), hata: _sifreHata),
                  const SizedBox(height: 10),
                  _Onay(anahtar: 'form_goster', secili: _goster, metin: 'Şifreyi göster', onTap: () => setState(() => _goster = !_goster)),
                  if (_kayit) ...[
                    const SizedBox(height: 4),
                    _Onay(anahtar: 'form_onay', secili: _onay, metin: '18 yaşından büyüğüm. Gizlilik metnini okudum, hesabımın ve ilerleme yedeğinin sunucuda saklanmasını kabul ediyorum.', onTap: () => setState(() => _onay = !_onay)),
                    const SizedBox(height: 8),
                    SatirDugmesi(key: const ValueKey('form_gizlilik'), simge: Icons.open_in_new_rounded, metin: 'Gizlilik metnini oku', onTap: () => unawaited(gizlilikAc(context))),
                  ],
                  _hataYazisi(hata),
                  const SizedBox(height: 16),
                  _Gonder(_kayit ? 'Hesabı aç' : 'Giriş yap', key: const ValueKey('form_gonder'), mesgul: mesgul, onTap: () => unawaited(_gonder())),
                ],
              ),
            ),
          ),
          EbeveynKart(
            child: Column(
              children: [
                SatirDugmesi(
                  key: const ValueKey('form_degistir'),
                  simge: Icons.swap_horiz_rounded,
                  metin: _kayit ? 'Hesabım var, giriş yap' : 'Hesabım yok, yeni hesap aç',
                  onTap: () => setState(() {
                    _kayit = !_kayit;
                    _denendi = false;
                    hata = null;
                  }),
                ),
                if (!_kayit) ...[
                  const SizedBox(height: 8),
                  SatirDugmesi(key: const ValueKey('form_unuttum'), simge: Icons.help_rounded, metin: 'Şifremi unuttum', onTap: () => _ac(context, SifreUnuttumEkrani(eposta: _eposta.text))),
                ],
              ],
            ),
          ),
        ],
      );
}

class _Onay extends StatelessWidget {
  const _Onay({required this.anahtar, required this.secili, required this.metin, required this.onTap});
  final String anahtar, metin;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        checked: secili,
        label: metin,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          key: ValueKey(anahtar),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: secili ? Renk.yaprakKoyu : Colors.white, borderRadius: BorderRadius.circular(9), border: Border.all(color: secili ? Renk.yaprakKoyu : const Color(0xFF7D8DA0), width: 2.5)),
                  child: secili ? const Icon(Icons.check_rounded, size: 22, color: Colors.white) : null,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(metin, style: yazi(15, kalinlik: FontWeight.w600, satir: 1.3))),
              ],
            ),
          ),
        ),
      );
}

class SifreUnuttumEkrani extends StatefulWidget {
  const SifreUnuttumEkrani({super.key, this.eposta = ''});
  final String eposta;

  @override
  State<SifreUnuttumEkrani> createState() => _SifreUnuttumEkraniState();
}

class _SifreUnuttumEkraniState extends State<SifreUnuttumEkrani> with _Istek {
  late final _eposta = TextEditingController(text: widget.eposta);
  bool _gitti = false;

  @override
  void dispose() {
    _eposta.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!epostaGecerli(_eposta.text)) {
      setState(() => hata = 'Geçerli bir e-posta adresi yazın.');
      return;
    }
    if (await calistir(() => context.read<Hesap?>()!.sifreUnuttum(_eposta.text)) && mounted) setState(() => _gitti = true);
  }

  @override
  Widget build(BuildContext context) => EbeveynSayfasi(
        baslik: 'Şifremi unuttum',
        kartlar: [
          EbeveynKart(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _gitti
                  ? [
                      const Icon(Icons.mark_email_read_rounded, size: 54, color: Renk.yaprak),
                      const SizedBox(height: 8),
                      Text('Bu adresle bir hesap varsa sıfırlama bağlantısını gönderdik. Gelen kutunuza ve gereksiz e-postalara bakın; bağlantı 1 saat geçerlidir.', key: const ValueKey('unuttum_gitti'), textAlign: TextAlign.center, style: yazi(17, kalinlik: FontWeight.w600, satir: 1.32)),
                    ]
                  : [
                      Text('Hesabınızın e-postasını yazın, yeni şifre bağlantısı gönderelim.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
                      const SizedBox(height: 14),
                      EbeveynAlani(key: const ValueKey('unuttum_eposta'), etiket: 'E-posta', denetci: _eposta, tur: TextInputType.emailAddress, ipuclari: const [AutofillHints.email], sonIslem: TextInputAction.done, onBitti: () => unawaited(_gonder())),
                      _hataYazisi(hata),
                      const SizedBox(height: 16),
                      _Gonder('Bağlantı gönder', key: const ValueKey('unuttum_gonder'), mesgul: mesgul, onTap: () => unawaited(_gonder())),
                    ],
            ),
          ),
        ],
      );
}

// ------------------------------------------------------------------ Hesap ekranı

class HesapEkrani extends StatefulWidget {
  const HesapEkrani({super.key, this.kodAc = false});

  /// Açılınca hediye kodu sorulur
  final bool kodAc;

  @override
  State<HesapEkrani> createState() => _HesapEkraniState();
}

class _HesapEkraniState extends State<HesapEkrani> with _Istek {
  bool _cikiliyor = false;
  String? _bilgi;

  @override
  void initState() {
    super.initState();
    if (widget.kodAc && Derleme.kodGirisi) WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_kodGir()));
  }

  Future<void> _kodGir() async {
    if (!mounted || !await _formAc(context, const _KodFormu()) || !mounted) return;
    final b = context.read<Durum>().proBitis;
    setState(() => _bilgi = 'Hediyeniz açıldı! Pro${b == null ? '' : ' ${tarihYazi(b)} gününe kadar'} sizin.');
  }

  Future<bool> _yap(Future<void> Function() is_, String bilgi) async {
    setState(() => _bilgi = null);
    final oldu = await calistir(is_);
    if (oldu && mounted) setState(() => _bilgi = bilgi);
    return oldu;
  }

  Future<void> _yedekle(Hesap h) async {
    if (!h.otomatikYedek && h.sonYedek == null) {
      final evet = await _sor(context,
          simge: Icons.cloud_upload_rounded,
          baslik: 'İlerleme yedeklensin mi?',
          metin: 'Yedekte çocuklarınızın takma adları, sınıfları, yıldızları ve oynama süreleri yer alır. Sunucuda şifreli saklanır, yönetim panelinde okunamaz. Bundan sonra uygulama kapanırken kendiliğinden yenilenir; isterseniz kapatabilirsiniz.',
          evet: 'Yedekle');
      if (!evet || !mounted) return;
    }
    var yazildi = false;
    await calistir(() async => yazildi = await h.yedekle());
    if (mounted && yazildi) setState(() => _bilgi = 'Yedeklendi.');
  }

  Future<void> _getir(Hesap h) async {
    final d = context.read<Durum>();
    if (d.profiller.isNotEmpty &&
        !await _sor(context, simge: Icons.cloud_download_rounded, baslik: 'Yedek getirilsin mi?', metin: 'Bu cihazdaki profiller (${_adlar(d.profiller)}) silinir, yerlerine yedektekiler gelir.', evet: 'Yedeği getir', tehlikeli: true)) {
      return;
    }
    if (mounted) await _yerineKoy(h);
  }

  Future<void> _yerineKoy(Hesap h) async {
    var geldi = false;
    setState(() => _bilgi = null);
    if (!await calistir(() async => geldi = await h.yedektenGetir()) || !mounted) return;
    setState(() => geldi ? _bilgi = 'Yedek bu cihaza getirildi.' : hata = 'Hesabınızda kullanılabilir bir yedek yok.');
  }

  Future<void> _cik(Hesap h) async {
    if (!await _sor(context, simge: Icons.logout_rounded, baslik: 'Çıkış yapılsın mı?', metin: 'İlerleme bu cihazda kalır. Yedekleme durur${h.uye?.pro ?? false ? ', Pro bu cihazda kapanır' : ''}.', evet: 'Çıkış yap') || !mounted) return;
    await h.cikisYap();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<Hesap?>(), d = context.watch<Durum>(), u = h?.uye;
    if (h == null || u == null) {
      // Oturum kapandıysa ebeveyn bölümüne dönülür
      if (!_cikiliyor) {
        _cikiliyor = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final r = ModalRoute.of(context);
          if (r != null && r.isActive) Navigator.of(context)..popUntil((x) => x == r || x.isFirst)..maybePop();
        });
      }
      return const EbeveynSayfasi(baslik: 'Hesap', kartlar: []);
    }
    final c = h.cakisma;
    return EbeveynSayfasi(
      baslik: 'Hesap ve yedek',
      kartlar: [
        EbeveynKart(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(u.eposta, style: yazi(20, satir: 1.25)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(u.dogrulandi ? Icons.verified_rounded : Icons.mail_rounded, color: u.dogrulandi ? Renk.yaprak : Renk.turuncu, size: 22),
                  const SizedBox(width: 8),
                  Expanded(child: Text(u.dogrulandi ? 'E-posta doğrulandı' : 'E-posta doğrulanmadı', style: yazi(16, kalinlik: FontWeight.w600))),
                ],
              ),
              if (!u.dogrulandi) ...[
                BilgiKutusu(baslik: 'Gelen kutunuza bakın', metin: 'Gönderdiğimiz bağlantıya dokunun. Doğrulanan adres, şifrenizi unutursanız hesabınızı kurtarır.', dugme: 'Doğruladım, denetle', onTap: mesgul ? null : () => unawaited(_yap(h.yenile, 'Hesap bilgileri yenilendi.'))),
                const SizedBox(height: 8),
                SatirDugmesi(key: const ValueKey('dogrulama_gonder'), simge: Icons.forward_to_inbox_rounded, metin: 'Bağlantıyı yeniden gönder', onTap: mesgul ? null : () => unawaited(_yap(h.dogrulamaGonder, 'Doğrulama bağlantısı gönderildi.'))),
              ],
              _hataYazisi(hata),
              if (_bilgi != null)
                Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [const Icon(Icons.check_circle_rounded, color: Renk.yaprakKoyu, size: 22), const SizedBox(width: 8), Expanded(child: Text(_bilgi!, key: const ValueKey('hesap_bilgi'), style: yazi(16, kalinlik: FontWeight.w700)))]))),
            ],
          ),
        ),
        if (c != null)
          _CakismaKarti(
            burada: d.profiller,
            yedek: Durum.yedekProfilleri(c.veri),
            mesgul: mesgul,
            onBurasi: () => unawaited(_yap(h.uzerineYaz, 'Bu cihazdaki ilerleme yedeklendi.')),
            onYedek: () => unawaited(_yerineKoy(h)),
          )
        else
          EbeveynKart(
            baslik: 'İlerleme yedeği',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(h.sonYedek == null ? 'Henüz yedek yok. Yedek, çocuklarınızın takma adlarını da içerir ve şifreli saklanır.' : 'Son yedek: ${tarihYazi(h.sonYedek!)}', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
                const SizedBox(height: 12),
                _Gonder('Şimdi yedekle', key: const ValueKey('yedekle'), mesgul: mesgul, onTap: d.profiller.isEmpty ? null : () => unawaited(_yedekle(h))),
                const SizedBox(height: 10),
                SatirDugmesi(key: const ValueKey('yedek_getir'), simge: Icons.cloud_download_rounded, metin: 'Yedeği bu cihaza getir', onTap: mesgul ? null : () => unawaited(_getir(h))),
                if (h.sonYedek != null) ...[
                  const SizedBox(height: 12),
                  AnahtarSatiri(key: const ValueKey('otomatik_yedek'), baslik: 'Kendiliğinden yedekle', aciklama: 'Uygulama kapanırken yenilenir', simge: Icons.autorenew_rounded, acik: h.otomatikYedek, onDegis: h.otomatikAyarla),
                ],
              ],
            ),
          ),
        EbeveynKart(
          renk: Renk.gunes,
          baslik: d.proEtkin ? 'Üyelik açık' : 'Ücretsiz üyelik',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  d.proEtkin
                      ? (!d.hesapPro || d.proBitis == null ? 'Bütün adalar açık.' : 'Bütün adalar ${tarihYazi(d.proBitis!)} gününe kadar açık. İnternet olmadan da çalışır.')
                      : 'Her sınıfın ilk iki adası ücretsizdir.${Derleme.kodGirisi ? ' Hediye kodunuz varsa bütün adaları açabilirsiniz.' : ''}',
                  style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
              if (Derleme.kodGirisi) ...[
                const SizedBox(height: 12),
                SatirDugmesi(
                  key: const ValueKey('kod_gir'),
                  simge: Icons.card_giftcard_rounded,
                  metin: 'Hediye kodu gir',
                  onTap: () => unawaited(_kodGir()),
                ),
              ],
            ],
          ),
        ),
        EbeveynKart(
          baslik: 'Hesap',
          child: Column(
            children: [
              SatirDugmesi(
                key: const ValueKey('sifre_degistir'),
                simge: Icons.key_rounded,
                metin: 'Şifreyi değiştir',
                onTap: () async {
                  if (await _formAc(context, const _SifreFormu())) setState(() => _bilgi = 'Şifreniz değişti. Öteki cihazlarda yeniden giriş gerekir.');
                },
              ),
              const SizedBox(height: 8),
              SatirDugmesi(key: const ValueKey('cikis'), simge: Icons.logout_rounded, metin: 'Çıkış yap', onTap: () => unawaited(_cik(h))),
              const SizedBox(height: 8),
              SatirDugmesi(key: const ValueKey('hesap_sil'), simge: Icons.delete_forever_rounded, metin: 'Hesabı ve verileri sil', tehlikeli: true, onTap: () => unawaited(_formAc(context, const _SilFormu()))),
            ],
          ),
        ),
      ],
    );
  }
}

String _adlar(List<Profil> l) => l.map((p) => p.ad).join(', ');

class _CakismaKarti extends StatelessWidget {
  const _CakismaKarti({required this.burada, required this.yedek, required this.mesgul, required this.onBurasi, required this.onYedek});
  final List<Profil> burada;

  /// Okunamayan yedekte null
  final List<Profil>? yedek;
  final bool mesgul;
  final VoidCallback onBurasi, onYedek;

  @override
  Widget build(BuildContext context) => EbeveynKart(
        key: const ValueKey('cakisma'),
        renk: const Color(0xFFFFF1C9),
        baslik: burada.isEmpty ? 'Hesabınızda yedek var' : 'Hangisi kalsın?',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (burada.isNotEmpty) ...[
              Text('Hesabınızdaki yedek bu cihazdakinden farklı. Seçmediğiniz silinir; ikisi birleştirilemez.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.3)),
              const SizedBox(height: 12),
              _ozet('Bu cihazda', burada),
            ],
            const SizedBox(height: 8),
            yedek == null ? Text('Yedek bu sürümde okunamıyor. Uygulamayı güncelleyin.', style: yazi(16, satir: 1.3)) : _ozet('Yedekte', yedek!),
            const SizedBox(height: 14),
            if (burada.isNotEmpty) ...[
              _Gonder('Bu cihazdaki kalsın', key: const ValueKey('cakisma_burasi'), mesgul: mesgul, onTap: onBurasi),
              const SizedBox(height: 10),
            ],
            if (yedek != null) ZiplayanDugme(key: const ValueKey('cakisma_yedek'), altRenk: const Color(0xFFD9C27A), yaricap: 22, onTap: mesgul ? null : onYedek, child: FittedBox(child: Text(burada.isEmpty ? 'Yedeği getir' : 'Yedekteki kalsın', style: yazi(19)))),
          ],
        ),
      );

  Widget _ozet(String baslik, List<Profil> l) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(baslik, style: yazi(17)),
            if (l.isEmpty) Text('Profil yok', style: yazi(15, kalinlik: FontWeight.w600)),
            for (final p in l) Text('${p.ad}: ${p.sinif}. sınıf, ${p.adalar.length} ada, ${p.cikartmalar.length} çıkartma', style: yazi(15, kalinlik: FontWeight.w600, satir: 1.35)),
          ],
        ),
      );
}

// ------------------------------------------------------------------ Pencereler

Future<bool> _sor(BuildContext context, {required IconData simge, required String baslik, required String metin, required String evet, bool tehlikeli = false}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: Renk.murekkep.withValues(alpha: .6),
      builder: (c) => _Pencere(
        simge: simge,
        baslik: baslik,
        children: [
          Text(metin, textAlign: TextAlign.center, style: yazi(16, kalinlik: FontWeight.w600, satir: 1.32)),
          const SizedBox(height: 18),
          _Gonder(evet, key: const ValueKey('sor_evet'), mesgul: false, tehlikeli: tehlikeli, onTap: () => Navigator.of(c).pop(true)),
          const SizedBox(height: 10),
          const _Vazgec(),
        ],
      ),
    ) ??
    false;

Future<bool> _formAc(BuildContext context, Widget form) async => await showDialog<bool>(context: context, barrierColor: Renk.murekkep.withValues(alpha: .6), builder: (_) => form) ?? false;

class _Vazgec extends StatelessWidget {
  const _Vazgec();

  @override
  Widget build(BuildContext context) => ZiplayanDugme(key: const ValueKey('pencere_vazgec'), renk: const Color(0xFFDDF1F6), altRenk: const Color(0xFFA9D3DE), yaricap: 22, onTap: () => Navigator.of(context).pop(false), child: Text('Vazgeç', style: yazi(19)));
}

class _Pencere extends StatelessWidget {
  const _Pencere({required this.simge, required this.baslik, required this.children});
  final IconData simge;
  final String baslik;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(simge, size: 46, color: Renk.deniz),
                const SizedBox(height: 8),
                Semantics(header: true, child: Text(baslik, textAlign: TextAlign.center, style: yazi(23))),
                const SizedBox(height: 10),
                ...children,
              ],
            ),
          ),
        ),
      );
}

class _KodFormu extends StatefulWidget {
  const _KodFormu();

  @override
  State<_KodFormu> createState() => _KodFormuState();
}

class _KodFormuState extends State<_KodFormu> with _Istek {
  final _kod = TextEditingController();

  @override
  void dispose() {
    _kod.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!RegExp(r'^[A-Za-z0-9 -]{4,40}$').hasMatch(_kod.text.trim())) {
      setState(() => hata = 'Kodu harf ve rakamlarla yazın.');
      return;
    }
    if (await calistir(() => context.read<Hesap?>()!.kodGir(_kod.text)) && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => _Pencere(
        simge: Icons.card_giftcard_rounded,
        baslik: 'Hediye Pro kodu',
        children: [
          EbeveynAlani(key: const ValueKey('kod_alani'), etiket: 'Kod', denetci: _kod, buyukHarf: true, sonIslem: TextInputAction.done, onBitti: () => unawaited(_gonder())),
          _hataYazisi(hata),
          const SizedBox(height: 16),
          _Gonder('Kodu kullan', key: const ValueKey('kod_gonder'), mesgul: mesgul, onTap: () => unawaited(_gonder())),
          const SizedBox(height: 10),
          const _Vazgec(),
        ],
      );
}

class _SifreFormu extends StatefulWidget {
  const _SifreFormu();

  @override
  State<_SifreFormu> createState() => _SifreFormuState();
}

class _SifreFormuState extends State<_SifreFormu> with _Istek {
  final _eski = TextEditingController(), _yeni = TextEditingController();

  @override
  void dispose() {
    _eski.dispose();
    _yeni.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_eski.text.isEmpty || _yeni.text.length < 8) {
      setState(() => hata = _eski.text.isEmpty ? 'Şu anki şifrenizi yazın.' : 'Yeni şifre en az 8 karakter olmalı.');
      return;
    }
    if (await calistir(() => context.read<Hesap?>()!.sifreDegistir(_eski.text, _yeni.text)) && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => _Pencere(
        simge: Icons.key_rounded,
        baslik: 'Şifreyi değiştir',
        children: [
          EbeveynAlani(key: const ValueKey('eski_sifre'), etiket: 'Şu anki şifre', denetci: _eski, gizli: true, ipuclari: const [AutofillHints.password]),
          const SizedBox(height: 12),
          EbeveynAlani(key: const ValueKey('yeni_sifre'), etiket: 'Yeni şifre (en az 8 karakter)', denetci: _yeni, gizli: true, ipuclari: const [AutofillHints.newPassword], sonIslem: TextInputAction.done, onBitti: () => unawaited(_gonder())),
          _hataYazisi(hata),
          const SizedBox(height: 16),
          _Gonder('Değiştir', key: const ValueKey('sifre_gonder'), mesgul: mesgul, onTap: () => unawaited(_gonder())),
          const SizedBox(height: 10),
          const _Vazgec(),
        ],
      );
}

class _SilFormu extends StatefulWidget {
  const _SilFormu();

  @override
  State<_SilFormu> createState() => _SilFormuState();
}

class _SilFormuState extends State<_SilFormu> with _Istek {
  final _sifre = TextEditingController();

  @override
  void dispose() {
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (_sifre.text.isEmpty) {
      setState(() => hata = 'Onaylamak için şifrenizi yazın.');
      return;
    }
    final n = Navigator.of(context);
    if (await calistir(() => context.read<Hesap?>()!.sil(_sifre.text)) && mounted && n.canPop()) n.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final pro = context.select<Hesap?, bool>((h) => h?.uye?.pro ?? false);
    return _Pencere(
      simge: Icons.delete_forever_rounded,
      baslik: 'Hesap silinsin mi?',
      children: [
        Text('Hesabınız, ilerleme yedeğiniz ve hesaba bağlı kullanım kayıtları sunucudan kalıcı olarak silinir.${pro ? ' Kalan Pro süreniz de biter.' : ''} Bu cihazdaki ilerleme silinmez. Bu işlem geri alınamaz.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.32)),
        const SizedBox(height: 14),
        EbeveynAlani(key: const ValueKey('sil_sifre'), etiket: 'Şifreniz', denetci: _sifre, gizli: true, ipuclari: const [AutofillHints.password], sonIslem: TextInputAction.done, onBitti: () => unawaited(_gonder())),
        _hataYazisi(hata),
        const SizedBox(height: 16),
        _Gonder('Hesabı sil', key: const ValueKey('sil_gonder'), mesgul: mesgul, tehlikeli: true, onTap: () => unawaited(_gonder())),
        const SizedBox(height: 10),
        const _Vazgec(),
      ],
    );
  }
}
