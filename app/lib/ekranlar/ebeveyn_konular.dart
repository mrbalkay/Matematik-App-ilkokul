// Konu başarıları ve zorlanılan konular için ebeveyne öneriler.

import 'package:material_ui/material_ui.dart';

import '../cekirdek/durum.dart';
import '../cekirdek/mufredat.dart';
import '../cekirdek/tema.dart';
import 'ebeveyn_parcalar.dart';

/// Bundan az soruyla başarı hakkında söz söylenmez
const enAzSoru = 6;

enum KonuDurumu {
  cokIyi('Çok iyi', Icons.star_rounded, Renk.yaprak),
  iyi('İyi', Icons.thumb_up_rounded, Renk.yaprak),
  destek('Desteğe ihtiyacı var', Icons.volunteer_activism_rounded, Renk.nar),
  az('Biraz daha oynasın', Icons.hourglass_top_rounded, Color(0xFF9DACBD));

  const KonuDurumu(this.ad, this.simge, this.renk);
  final String ad;
  final IconData simge;
  final Color renk;

  static KonuDurumu bul(KonuIstatistik k) {
    if (k.toplam < enAzSoru) return az;
    final o = k.dogru / k.toplam;
    return o >= .85 ? cokIyi : (o >= .6 ? iyi : destek);
  }
}

class KonuSatiri {
  const KonuSatiri(this.sinif, this.konu, this.ist);
  final int sinif;
  final Konu konu;
  final KonuIstatistik ist;
  KonuDurumu get durum => KonuDurumu.bul(ist);
}

/// Oynanmış konular: çocuğun kendi sınıfı önce, sonra müfredat sırası. Tanınmayan anahtarlar atlanır.
List<KonuSatiri> konuSatirlari(Profil p) {
  final l = <KonuSatiri>[];
  for (final e in p.konular.entries) {
    final i = e.key.indexOf('-');
    if (i < 1 || e.value.toplam <= 0) continue;
    final sinif = int.tryParse(e.key.substring(0, i)), konu = Konu.values.asNameMap()[e.key.substring(i + 1)];
    if (sinif != null && konu != null) l.add(KonuSatiri(sinif, konu, e.value));
  }
  int sira(KonuSatiri k) => (k.sinif == p.sinif ? 0 : k.sinif) * 100 + k.konu.index;
  return l..sort((a, b) => sira(a).compareTo(sira(b)));
}

String evdeOneri(Konu k, int sinif) => switch (k) {
      Konu.sayma => 'Merdiven çıkarken basamakları birlikte sayın.',
      Konu.toplama when sinif <= 2 => 'Sofraya önce 3, sonra 2 kaşık koyun. Hepsinin kaç ettiğini sorun.',
      Konu.toplama => 'Market fişinden iki fiyat seçip birlikte toplayın. Önce birlikleri, sonra onlukları toplasın.',
      Konu.cikarma when sinif <= 2 => 'Tabağa 8 üzüm koyun. Üçünü yesin, kaç üzüm kaldığını söylesin.',
      Konu.cikarma => '100 lirayla alışveriş yapmış gibi oynayın. Para üstünü o hesaplasın.',
      Konu.oruntu => 'Yürürken ikişer, beşer ve onar birlikte sayın.',
      Konu.carpma => 'Yumurta kutusuna birlikte bakın: 2 sıra, her sırada 5 yumurta. Kaç yumurta eder?',
      Konu.bolme => '12 bisküviyi 3 tabağa eşit paylaştırmasını isteyin.',
      Konu.kesir => 'Ekmeği önce ikiye, sonra dörde bölün. Yarımı ve çeyreği göstersin.',
      Konu.kiyas when sinif <= 2 => 'Merdivende, asansörde gördüğünüz iki sayıdan hangisinin büyük olduğunu sorun.',
      Konu.kiyas => 'Market fişindeki üç fiyatı küçükten büyüğe sıralatın.',
      Konu.sekil when sinif == 4 => 'Masanın kenarlarını birlikte ölçün, çevresini o hesaplasın.',
      Konu.sekil => 'Evde şekil avına çıkın: daire, kare ve üçgene benzeyen üçer eşya bulsun.',
      Konu.saat when sinif <= 2 => 'Yemek ve uyku vaktinde duvar saatine birlikte bakın, saati o söylesin.',
      Konu.saat => 'Çizgi film başlarken saate bakın. Yarım saat sonra kaç olacağını sorun.',
      Konu.para => 'Evdeki paralarla 10 lirayı farklı yollarla oluşturmasını isteyin.',
    };

class KonuListesi extends StatelessWidget {
  const KonuListesi(this.satirlar, {super.key, required this.ad});
  final List<KonuSatiri> satirlar;
  final String ad;

  @override
  Widget build(BuildContext context) {
    if (satirlar.isEmpty) {
      return Row(
        children: [
          const Icon(Icons.explore_rounded, size: 40, color: Renk.deniz),
          const SizedBox(width: 12),
          Expanded(child: Text('$ad henüz soru çözmedi. İlk adayı bitirince konular burada görünür.', style: yazi(16, kalinlik: FontWeight.w600, satir: 1.25))),
        ],
      );
    }
    return Column(
      children: [
        for (final (i, k) in satirlar.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 14), child: _Satir(k, key: ValueKey('konu_${k.sinif}-${k.konu.name}'), sira: i)),
      ],
    );
  }
}

class _Satir extends StatelessWidget {
  const _Satir(this.k, {super.key, required this.sira});
  final KonuSatiri k;
  final int sira;

  @override
  Widget build(BuildContext context) {
    final d = k.durum;
    final oran = k.ist.dogru / k.ist.toplam;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: '${k.konu.ad}, ${k.sinif}. sınıf: ${d.ad}. ${k.ist.toplam} sorunun ${k.ist.dogru} tanesi ilk denemede doğru.',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Uzun adda durum alt satıra iner
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: k.konu.ad, style: yazi(18)),
                    TextSpan(text: '  ${k.sinif}. sınıf', style: yazi(14, kalinlik: FontWeight.w600, renk: solukMurekkep)),
                  ])),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(d.simge, size: 20, color: d == KonuDurumu.az ? const Color(0xFF6B7A8F) : (d == KonuDurumu.destek ? Renk.narKoyu : Renk.yaprakKoyu)),
                      const SizedBox(width: 5),
                      Text(d.ad, style: yazi(16, kalinlik: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Container(
                height: 13,
                decoration: BoxDecoration(color: const Color(0xFFE1E9F1), borderRadius: BorderRadius.circular(7)),
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder(
                  tween: Tween(begin: hareketAz(context) ? oran : 0.0, end: oran),
                  duration: Duration(milliseconds: 750 + sira.clamp(0, 6) * 110),
                  curve: Curves.easeOutBack,
                  builder: (_, v, _) => FractionallySizedBox(
                    widthFactor: v.clamp(.05, 1),
                    heightFactor: 1,
                    child: DecoratedBox(decoration: BoxDecoration(color: d.renk, borderRadius: BorderRadius.circular(7))),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (d == KonuDurumu.destek)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
            decoration: BoxDecoration(color: const Color(0xFFFFF1CC), borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_rounded, color: Renk.gunesKoyu, size: 24),
                const SizedBox(width: 8),
                Expanded(child: Text('Evde deneyin: ${evdeOneri(k.konu, k.sinif)}', style: yazi(15.5, kalinlik: FontWeight.w600, satir: 1.28))),
              ],
            ),
          ),
      ],
    );
  }
}
