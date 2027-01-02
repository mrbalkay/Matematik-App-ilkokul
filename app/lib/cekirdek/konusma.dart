// Söylenecek metni kayıtlı ses parçalarına böler. Saf hesaptır; ses çalmaz.
//
// Parça, yazıyla bir cümledir: "Ağaçta kaç elma var?". Çok çeşidi olan sayılı cümleler sayıların önünden bölünür:
// "348 artı 215 kaç eder?" -> "üç yüz" + "kırk sekiz artı" + "iki yüz" + "on beş kaç eder?"
// Kayıtlar: assets/konusma/. Üretimi: ses-uretim/README.md

/// Paketteki sessiz parça: cümlelerin arasına konur
const sessizlik = '_';

const _birler = ['', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz'];
const _onlar = ['', 'on', 'yirmi', 'otuz', 'kırk', 'elli', 'altmış', 'yetmiş', 'seksen', 'doksan'];
const _sira = {1: 'birinci', 2: 'ikinci', 3: 'üçüncü', 4: 'dördüncü'};

/// Sayının okunuşu, tek nefeste söylenen bölümleriyle: 2348 -> [iki bin, üç yüz, kırk sekiz]
List<String> sayiBolumleri(int n) {
  assert(n >= 0 && n < 1000000);
  if (n == 0) return ['sıfır'];
  final bin = n ~/ 1000, yuz = n % 1000 ~/ 100, son = n % 100;
  return [
    if (bin == 1) 'bin' else if (bin > 1) '${sayiBolumleri(bin).join(' ')} bin',
    if (yuz == 1) 'yüz' else if (yuz > 1) '${_birler[yuz]} yüz',
    if (son > 0) [_onlar[son ~/ 10], _birler[son % 10]].where((s) => s.isNotEmpty).join(' '),
  ];
}

String sayiOku(int n) => sayiBolumleri(n).join(' ');

/// Ekrandaki uzun ipuçlarının söylenişi: çok sayılı cümle parçalardan birleşince kesik duyulur, onun yerine aynı yolu
/// anlatan tek cümle söylenir. Sayılar ekranda zaten yazar.
final _soylenis = <(RegExp, String Function(Match))>[
  // Çocuğun adı kaydedilemez; ekranda yazar
  (RegExp(r'^Merhaba, .+!$'), (_) => 'Merhaba!'),
  (RegExp(r'^Bravo .*?! (?=\d+ yıldız kazandın)'), (_) => 'Bravo! '),
  (RegExp(r'^\d+ sayısına önce (\d+) ekle, sonra \d+ ekle\.$'), (m) => 'Önce ${_basamaklar(m[1]!)} ekle, sonra kalanı ekle.'),
  (RegExp(r'^\d+ sayısından önce (\d+) çıkar, sonra \d+ çıkar\.$'), (m) => 'Önce ${_basamaklar(m[1]!)} çıkar, sonra kalanı çıkar.'),
  (RegExp(r'^\d+ sayısın(?:a|dan) (\d+ (?:onluk|yüzlük|binlik) (?:ekle|çıkar)\.)$'), (m) => 'Büyük sayı${m[0]!.contains('sayısına') ? 'ya' : 'dan'} ${m[1]}'),
  (RegExp(r'^\d+ (onluk|yüzlük|binlik) ile \d+ \1 kaç \1 eder\?$'), (m) => '${_cogul(m[1]!, buyuk: true)} topla.'),
  (RegExp(r'^\d+ (?:onluk|yüzlük|binlik) vardı\. \d+ (onluk|yüzlük|binlik) çıkınca .*$'), (m) => '${_cogul(m[1]!, buyuk: true)} çıkar. Kaç ${m[1]} kalır?'),
  (RegExp(r'^Büyük sayıdan başla: \d+\. '), (_) => 'Büyük sayıdan başla. '),
  (RegExp(r'^(Önce \d+ (?:ekle|çıkar)), \d+ (?:olsun|kalsın)\. '), (m) => '${m[1]}. '),
  (RegExp(r'^\d+ sayısından geriye (\d+) adım say\.$'), (m) => 'Büyük sayıdan geriye ${m[1]} adım say.'),
  (RegExp(r'^Önce \d+ çarpı \d+, sonra \d+ çarpı \d+ bul ve topla\.$'), (_) => 'Önce onlukları çarp, sonra birlikleri çarp. İkisini topla.'),
  (RegExp(r'^(\d+) ile hangi sayıyı çarparsan \d+ olur\?$'), (m) => 'Hangi sayıyı ${m[1]} ile çarparsan yıldızların hepsini bulursun?'),
  (RegExp(r'^(\d+) yıldızı (\d+) rokete'), (m) => '${m[1]} yıldız var. ${m[2]} rokete'),
  (RegExp(r' (\d+) sıra var, her sırada (\d+) yıldız\.$'), (m) => int.parse(m[2]!) > 10 ? '' : ' ${m[1]} sıra var. Her sırada ${m[2]} yıldız.'),
  (RegExp(r'^Sayılar her vagonda \d\d+ '), (_) => 'Sayılar her vagonda aynı miktarda '),
  (RegExp(r' Tam \d+ lira öde\.'), (_) => ' Tam parasını öde.'),
  (RegExp(r'^\d+ lira daha gerek\. '), (_) => ''),
  (RegExp(r'\d+ yıldız daha topla, senin olsun\.$'), (_) => 'Biraz daha yıldız topla, senin olsun.'),
  (RegExp(r'^\d+ sayısından başla, \d+ tane daha say\.$'), (_) => 'İlk sayıdan başla, ötekini üstüne say.'),
  (RegExp(r'^\d+ sayısından geriye \d+ tane say\.$'), (_) => 'İlk sayıdan geriye doğru say.'),
  (RegExp(r'^\d+ sayısını \d+ kez topla\.$'), (_) => 'Aynı sayıyı üst üste topla.'),
  (RegExp(r'Cevap (\d+)\.$'), (m) => 'Cevap: ${m[1]}.'),
];

String _basamaklar(String n) => _cogul(n.length > 3 ? 'binlik' : (n.length == 3 ? 'yüzlük' : 'onluk'));
String _cogul(String b, {bool buyuk = false}) => '${buyuk ? '${b[0].toUpperCase()}${b.substring(1)}' : b}${b == 'onluk' ? 'ları' : 'leri'}';

String soylenis(String metin) => _soylenis.fold(metin.trim(), (t, k) => t.replaceFirstMapped(k.$1, k.$2)).trim();

/// Hatırlatma bulmacasının söylenişi: öykü tek parça, ardından işlem. [metin] bilinmiyorsa (sunucudan geldiyse) yalnızca işlem okunur.
String bulmacaSoylenisi(String metin, int a, int b, String islem) =>
    '${_oykuler[metin.replaceAll(RegExp(r'\d+'), '#')] ?? 'Hadi bulmacayı çözelim!'} $a ${switch (islem) { '+' => 'artı', '-' => 'eksi', _ => 'çarpı' }} $b kaç eder?';

Iterable<String> get bulmacaOykuleri => _oykuler.values;

const _oykuler = {
  'Mırnav’ın # balığı vardı, # tane daha buldu. Kaç oldu?': 'Mırnav’ın balıkları vardı, birkaç tane daha buldu.',
  'Karabaş bahçeye # kemik sakladı, sonra # kemik daha. Toplam kaç kemik var?': 'Karabaş bahçeye kemik sakladı, sonra biraz daha sakladı.',
  'Pamuk sepetine # havuç koydu, üstüne # havuç ekledi. Sepette kaç havuç oldu?': 'Pamuk sepetine havuç koydu, üstüne biraz daha ekledi.',
  'Paytak # kartopu yaptı, arkadaşı # tane daha yaptı. Toplam kaç kartopu var?': 'Paytak kartopu yaptı, arkadaşı da yaptı.',
  '# kırmızı, # mavi yumak yuvarlanıyor. Mırnav kaç yumak görüyor?': 'Kırmızı ve mavi yumaklar yuvarlanıyor.',
  'Karabaş # top getirdi, koşup # top daha getirdi. Kaç top getirmiş oldu?': 'Karabaş top getirdi, koşup biraz daha getirdi.',
  'Pamuk # sarı, # beyaz kelebek saydı. Hepsi kaç eder?': 'Pamuk sarı ve beyaz kelebekleri saydı.',
  'Paytak # deniz kabuğu topladı, # tane daha buldu. Kaç kabuğu oldu?': 'Paytak deniz kabuğu topladı, birkaç tane daha buldu.',
  'Havada # balon vardı, # balon daha uçtu. Şimdi kaç balon var?': 'Havada balonlar vardı, birkaç balon daha uçtu.',
  'Tepside # kurabiye vardı, Karabaş # tane daha koydu. Kaç kurabiye oldu?': 'Tepside kurabiye vardı, Karabaş biraz daha koydu.',
  'Pamuk # lale, # papatya dikti. Bahçede kaç çiçek var?': 'Pamuk lale ve papatya dikti.',
  'Paytak # yıldız saydı, bulut çekilince # tane daha gördü. Kaç yıldız etti?': 'Paytak yıldızları saydı, bulut çekilince birkaç tane daha gördü.',
  'Trenin # vagonu vardı, arkasına # vagon daha takıldı. Kaç vagon oldu?': 'Trenin arkasına birkaç vagon daha takıldı.',
  'Karabaş’ın bir patisinde #, ötekinde # misket var. Toplam kaç misket eder?': 'Karabaş’ın iki patisinde de misket var.',
  'Tabakta # elma vardı, Pamuk # tanesini yedi. Kaç elma kaldı?': 'Tabakta elma vardı, Pamuk birazını yedi.',
  'Tezgâhta # simit vardı, # tanesi satıldı. Kaç simit kaldı?': 'Tezgâhta simit vardı, birazı satıldı.',
  'Mırnav’ın # balonu vardı, # tanesi patladı. Kaç balonu kaldı?': 'Mırnav’ın balonları vardı, birkaçı patladı.',
  '# buz parçası vardı, güneşte # tanesi eridi. Paytak’a kaç buz kaldı?': 'Buz parçaları vardı, güneşte birazı eridi.',
  'Dalda # kuş vardı, # tanesi uçtu. Dalda kaç kuş kaldı?': 'Dalda kuşlar vardı, birkaçı uçtu.',
  'Arabada # dondurma vardı, Paytak # tanesini dağıttı. Kaç dondurma kaldı?': 'Arabada dondurma vardı, Paytak birazını dağıttı.',
  'Kutuda # boya vardı, Mırnav # tanesini aldı. Kutuda kaç boya kaldı?': 'Kutuda boyalar vardı, Mırnav birkaçını aldı.',
  'Kâsede # çilek vardı, # tanesi yendi. Kaç çilek kaldı?': 'Kâsede çilek vardı, birazı yendi.',
  'İpte # çorap vardı, Karabaş # tanesini topladı. İpte kaç çorap kaldı?': 'İpte çoraplar vardı, Karabaş birkaçını topladı.',
  'Otobüste # yolcu vardı, durakta # yolcu indi. Kaç yolcu kaldı?': 'Otobüste yolcular vardı, durakta birkaçı indi.',
  '# fener yanıyordu, # tanesi söndü. Kaç fener hâlâ yanıyor?': 'Fenerler yanıyordu, birkaçı söndü.',
  'Pamuk’un # fındığı vardı, # tanesini sincaba verdi. Kaç fındığı kaldı?': 'Pamuk’un fındıkları vardı, birazını sincaba verdi.',
  '# sepet var, her sepette # havuç. Pamuk’un kaç havucu var?': 'Her sepette aynı sayıda havuç var.',
  '# roket var, her rokette # astronot. Toplam kaç astronot uçuyor?': 'Her rokette aynı sayıda astronot var.',
  '# kutu var, her kutuda # balık. Mırnav’ın kaç balığı var?': 'Her kutuda aynı sayıda balık var.',
  '# arkadaş geldi, her biri # top getirdi. Hepsi kaç top eder?': 'Her arkadaş aynı sayıda top getirdi.',
  '# sıra var, her sırada # penguen. Kaç penguen sıralanmış?': 'Her sırada aynı sayıda penguen var.',
  '# dal var, her dalda # kiraz. Mırnav kaç kiraz görüyor?': 'Her dalda aynı sayıda kiraz var.',
};

final _bosluk = RegExp(r'\s+'), _rakam = RegExp(r'\d+'), _cumleSonu = RegExp(r'(?<=[.!?…])\s+');

/// Söylenecek cümleler; sayılar henüz rakamla
List<String> cumleler(String metin) => soylenis(metin)
    .replaceAllMapped(RegExp(r'\b([1-4])\. (?=sınıf)'), (m) => '${_sira[int.parse(m[1]!)]} ')
    .replaceAll(RegExp('[‘’]'), '’')
    .replaceAll('…', '.')
    .replaceAll(_bosluk, ' ')
    .trim()
    .split(_cumleSonu)
    .where((c) => c.contains(RegExp(r'[\p{L}\d]', unicode: true)))
    .toList();

/// Cümlenin tek parça hâli: sayılar yazıyla
String tamCumle(String cumle) => cumle.replaceAllMapped(_rakam, (m) => sayiOku(int.parse(m[0]!)));

/// Arkasından söz gelecek sayının kaydı: sesi düşmeden biter. "kırk sekiz" tek başına söylenen sayıdır, "kırk sekiz ~" sürendir.
String suren(String sayi) => '$sayi ~';

/// Sayılardan bölünmüş cümlenin bir parçası. Sayının son bölümü ya ardındaki sözle birlikte ([bitisik]) ya ayrı kayıttır.
class Parca {
  const Parca(this.bitisik, [this.sayi, this.ek]);
  final String bitisik;
  final String? sayi, ek;

  List<String>? coz(bool Function(String) varMi) {
    if (varMi(bitisik)) return [bitisik];
    final l = [?sayi, ?ek];
    return l.length == 2 && l.every(varMi) ? l : null;
  }
}

List<Parca> sayidanBol(String cumle) {
  final l = <Parca>[], sayilar = _rakam.allMatches(cumle).toList();
  if (sayilar.isEmpty) return [Parca(cumle)];
  final bas = cumle.substring(0, sayilar.first.start).trim();
  if (bas.isNotEmpty) l.add(Parca(bas));
  for (final (i, m) in sayilar.indexed) {
    final b = sayiBolumleri(int.parse(m[0]!)), ek = cumle.substring(m.end, i + 1 < sayilar.length ? sayilar[i + 1].start : cumle.length).trimRight();
    l.addAll([for (final ust in b.take(b.length - 1)) Parca(suren(ust))]);
    // Yalnızca noktalama kaldıysa sayı tek başına söylenir: cümle sonunda düşerek, ortada sürerek
    if (!ek.contains(RegExp(r'\p{L}', unicode: true))) {
      l.add(Parca(i + 1 < sayilar.length ? suren(b.last) : b.last));
    } else {
      l.add(Parca('${b.last}$ek', suren(b.last), ek.trim()));
    }
  }
  return l;
}

/// [metin] için sırayla çalınacak cümleler, her biri parçalarıyla. Kaydı olmayan cümle atlanır:
/// yarım cümle ya da başka bir ses duyulmaz.
List<List<String>> konusmaPlani(String metin, bool Function(String parca) varMi) => [
      for (final c in cumleler(metin))
        if (varMi(tamCumle(c)))
          [tamCumle(c)]
        else if ([for (final p in sayidanBol(c)) p.coz(varMi)] case final l when !l.contains(null))
          [for (final p in l) ...p!],
    ];
