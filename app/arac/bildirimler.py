#!/usr/bin/env python3
"""Hatırlatma metinlerini (assets/bildirimler.json) üretir. Çalıştırma: cd app && python3 arac/bildirimler.py

Yönetim panelinin hazır listesine (sunucu/database/bildirimler.json) de yazar. Sunucu o listeyi yalnızca kurulurken okur:
yayındaki sunucuya yeni metin panelden ya da yeni bir göç adımıyla eklenir.

{a} ve {b} bulmacanın sayılarıdır, sınıfa göre uygulamada seçilir. {ada}: sıradaki durak. {kalan}: çıkartma sayfasındaki boş yer.
Kural: sıcak ve kısa. Suçlama, acele ettirme, "özledim, neredesin" yok. Çocuğun adı yazılmaz.
"""
import json
import pathlib

L = []


def ekle(kod, baslik, metin, dilim='herhangi', karakter='kedi', hedef='harita', islem=None, gun=None):
    L.append({k: v for k, v in dict(kod=kod, baslik=baslik, metin=metin, dilim=dilim, karakter=karakter, hedef=hedef, islem=islem, gun=gun).items() if v is not None})


def bulmaca(kod, karakter, islem, baslik, metin, dilim='herhangi'):
    ekle('bulmaca_' + kod, baslik, metin, dilim, karakter, 'bulmaca', islem)


K, P, T, Y = 'kedi', 'kopek', 'tavsan', 'penguen'

# Toplama
bulmaca('balik', K, '+', 'Mırnav’ın mini bulmacası', 'Mırnav’ın {a} balığı vardı, {b} tane daha buldu. Kaç oldu?')
bulmaca('kemik', P, '+', 'Karabaş saymaya başladı', 'Karabaş bahçeye {a} kemik sakladı, sonra {b} kemik daha. Toplam kaç kemik var?')
bulmaca('havuc', T, '+', 'Pamuk’un havuç bulmacası', 'Pamuk sepetine {a} havuç koydu, üstüne {b} havuç ekledi. Sepette kaç havuç oldu?')
bulmaca('kartopu', Y, '+', 'Paytak kartopu yapıyor', 'Paytak {a} kartopu yaptı, arkadaşı {b} tane daha yaptı. Toplam kaç kartopu var?')
bulmaca('yumak', K, '+', 'Yumaklar ortalıkta', '{a} kırmızı, {b} mavi yumak yuvarlanıyor. Mırnav kaç yumak görüyor?')
bulmaca('top', P, '+', 'Karabaş’ın topları', 'Karabaş {a} top getirdi, koşup {b} top daha getirdi. Kaç top getirmiş oldu?')
bulmaca('kelebek', T, '+', 'Çayırda kelebekler', 'Pamuk {a} sarı, {b} beyaz kelebek saydı. Hepsi kaç eder?', 'ogleden_sonra')
bulmaca('deniz', Y, '+', 'Paytak sahilde', 'Paytak {a} deniz kabuğu topladı, {b} tane daha buldu. Kaç kabuğu oldu?')
bulmaca('balon', K, '+', 'Gökyüzünde balonlar', 'Havada {a} balon vardı, {b} balon daha uçtu. Şimdi kaç balon var?')
bulmaca('kurabiye', P, '+', 'Mis gibi kurabiye', 'Tepside {a} kurabiye vardı, Karabaş {b} tane daha koydu. Kaç kurabiye oldu?', 'ogleden_sonra')
bulmaca('cicek', T, '+', 'Pamuk çiçek dikti', 'Pamuk {a} lale, {b} papatya dikti. Bahçede kaç çiçek var?')
bulmaca('yildiz', Y, '+', 'Yıldız sayma zamanı', 'Paytak {a} yıldız saydı, bulut çekilince {b} tane daha gördü. Kaç yıldız etti?', 'aksam')
bulmaca('vagon', K, '+', 'Tren uzuyor', 'Trenin {a} vagonu vardı, arkasına {b} vagon daha takıldı. Kaç vagon oldu?')
bulmaca('misket', P, '+', 'Renkli misketler', 'Karabaş’ın bir patisinde {a}, ötekinde {b} misket var. Toplam kaç misket eder?')
# Çıkarma
bulmaca('elma', T, '-', 'Elmalar azaldı', 'Tabakta {a} elma vardı, Pamuk {b} tanesini yedi. Kaç elma kaldı?', 'ogleden_sonra')
bulmaca('simit', P, '-', 'Karabaş’ın simit tezgâhı', 'Tezgâhta {a} simit vardı, {b} tanesi satıldı. Kaç simit kaldı?')
bulmaca('pat', K, '-', 'Pat pat pat', 'Mırnav’ın {a} balonu vardı, {b} tanesi patladı. Kaç balonu kaldı?')
bulmaca('buz', Y, '-', 'Buzlar eriyor', '{a} buz parçası vardı, güneşte {b} tanesi eridi. Paytak’a kaç buz kaldı?')
bulmaca('kus', T, '-', 'Daldaki kuşlar', 'Dalda {a} kuş vardı, {b} tanesi uçtu. Dalda kaç kuş kaldı?')
bulmaca('dondurma', Y, '-', 'Dondurma arabası', 'Arabada {a} dondurma vardı, Paytak {b} tanesini dağıttı. Kaç dondurma kaldı?')
bulmaca('kalem', K, '-', 'Mırnav resim yapıyor', 'Kutuda {a} boya vardı, Mırnav {b} tanesini aldı. Kutuda kaç boya kaldı?', 'aksam')
bulmaca('cilek', T, '-', 'Çilekler nereye gitti', 'Kâsede {a} çilek vardı, {b} tanesi yendi. Kaç çilek kaldı?')
bulmaca('coraplar', P, '-', 'Karabaş çorap topluyor', 'İpte {a} çorap vardı, Karabaş {b} tanesini topladı. İpte kaç çorap kaldı?')
bulmaca('yolcu', Y, '-', 'Otobüs durdu', 'Otobüste {a} yolcu vardı, durakta {b} yolcu indi. Kaç yolcu kaldı?')
bulmaca('fener', K, '-', 'Fenerler sönüyor', '{a} fener yanıyordu, {b} tanesi söndü. Kaç fener hâlâ yanıyor?', 'aksam')
bulmaca('findik', T, '-', 'Fındık hesabı', 'Pamuk’un {a} fındığı vardı, {b} tanesini sincaba verdi. Kaç fındığı kaldı?')
# Çarpma (2. sınıf ve sonrası)
bulmaca('sepet', T, 'x', 'Sepet sepet havuç', '{a} sepet var, her sepette {b} havuç. Pamuk’un kaç havucu var?')
bulmaca('roket', Y, 'x', 'Roketler kalkıyor', '{a} roket var, her rokette {b} astronot. Toplam kaç astronot uçuyor?')
bulmaca('kutu', K, 'x', 'Kutu kutu balık', '{a} kutu var, her kutuda {b} balık. Mırnav’ın kaç balığı var?')
bulmaca('pati', P, 'x', 'Karabaş’ın arkadaşları', '{a} arkadaş geldi, her biri {b} top getirdi. Hepsi kaç top eder?')
bulmaca('sira', Y, 'x', 'Penguenler sıralandı', '{a} sıra var, her sırada {b} penguen. Kaç penguen sıralanmış?')
bulmaca('dal', K, 'x', 'Kiraz zamanı', '{a} dal var, her dalda {b} kiraz. Mırnav kaç kiraz görüyor?')

# Oyuna davet
ekle('balon_sec', 'Balonlar hazır', 'Mırnav balonları şişirdi. Doğru balonu birlikte bulalım mı?')
ekle('tren_dumani', 'Düt düüüt!', 'Sayı treni istasyona geldi. Boş vagona hangi sayı yakışır?', karakter=P)
ekle('roket_yakit', 'Üç, iki, bir!', 'Paytak roketi hazırladı. Biraz yıldız yükleyip kalkalım mı?', karakter=Y)
ekle('elma_bahcesi', 'Bahçede elmalar', 'Pamuk elmaları sayıyor. Canın isterse sen de katıl.', karakter=T)
ekle('simit_dukkani', 'Simitler fırından çıktı', 'Karabaş dükkânı açtı. Bugün kasiyer sen olur musun?', karakter=P)
ekle('pizza_dilim', 'Kim kaç dilim alacak?', 'Paytak pizzayı böldü. Gel, dilimleri birlikte paylaştıralım.', 'aksam', Y)
ekle('tahterevalli', 'Kim daha ağır?', 'Mırnav ile Karabaş tahterevalliye bindi. Büyük sayı hangi tarafta?')
ekle('sekil_bahcesi', 'Bahçede şekiller açtı', 'Üçgenler, kareler gülümsüyor. Pamuk hepsini bulmak istiyor.', karakter=T)
ekle('guguk', 'Guguk, guguk!', 'Saat kulesindeki kuş uyandı. Kolları çevirip saati kuralım mı?', karakter=Y)
ekle('mini_mola', 'Küçük bir oyun molası', 'Beş dakikan varsa Mırnav’ın sana güzel bir sorusu var.', 'ogleden_sonra')
ekle('parmak_say', 'Parmak hesabı', 'Karabaş patileriyle saymayı öğreniyor. Ona gösterir misin?', karakter=P)
ekle('okul_sonrasi', 'Merhaba!', 'Günün nasıl geçti? Mırnav haritada yeni bir oyun açtı.', 'ogleden_sonra', gun='hafta_ici')
ekle('kucuk_adim', 'Küçük adımlar', 'Her gün azıcık oyun, kocaman bir maceraya dönüşür.', karakter=T)
ekle('pamuk_zipladi', 'Hop hop hop', 'Pamuk sayı doğrusunda zıplıyor. Kaça kadar zıplar dersin?', karakter=T)
ekle('paytak_dans', 'Paytak dans ediyor', 'Doğru cevapta birlikte dans edelim. Hazır olunca gel.', karakter=Y)
ekle('dolap_sus', 'Bugün ne giysem?', 'Mırnav aynanın karşısında. Yıldızlarınla ona yeni bir süs seçebilirsin.')
ekle('karabas_kuyruk', 'Kuyruk sallanıyor', 'Karabaş seninle oynamayı çok seviyor. İstersen bir tur atalım.', karakter=P)
ekle('sayi_avi', 'Sayı avı', 'Evde kaç tane yuvarlak şey bulabilirsin? Say, sonra oyunda devam edelim.', karakter=Y)
ekle('basamak', 'Merdiven bilmecesi', 'Evinizdeki basamakları hiç saydın mı? Karabaş merak ediyor.', karakter=P)
ekle('kitap_sayfa', 'Sessiz bir akşam', 'Önce biraz kitap, sonra minik bir bulmaca. Pamuk’un en sevdiği akşam.', 'aksam', T)
ekle('tabak_kesir', 'Sofrada matematik', 'Ekmeği ikiye bölersen ne olur? Yarım! Kesir oyununda daha çoğu var.', 'aksam')
ekle('saat_kac', 'Tik tak', 'Mırnav saatlere bakıyor. Bugün güzel bir oyun saati seçtiniz mi?', 'aksam')
ekle('hata_guzel', 'Deneye deneye', 'Yanlış yapmak da öğrenmektir. Karabaş bile üçüncü denemede buldu.', karakter=P)
ekle('anlat_bana', 'Öğretmen sensin', 'Bugün öğrendiğin bir şeyi evdekilere anlatmaya ne dersin?', 'aksam', Y)
ekle('su_molasi', 'Bir bardak su', 'Paytak su içti, tazelendi. Sen de iç, sonra istersen oynayalım.', karakter=Y)

# Sıradaki ada ve çıkartma sayfası
ekle('ada_sirada', 'Haritada yeni bir durak', 'Sıradaki durak: {ada}. Hazır olduğunda birlikte gidelim.')
ekle('ada_bayrak', 'Karabaş yolu açtı', '{ada} durağında bir bayrak dalgalanıyor. Bakmaya gidelim mi?', karakter=P)
ekle('ada_pusula', 'Pusula ne diyor?', 'Pamuk’un pusulası {ada} durağını gösteriyor.', karakter=T)
ekle('cikartma_az', 'Çıkartma sayfan dolmak üzere', 'Bu sayfada yalnızca {kalan} boş yer var. Gölgedeki ne olabilir?', hedef='cikartma')
ekle('cikartma_album', 'Albümüne baktın mı?', 'Sayfanın tamamlanmasına {kalan} çıkartma var. Topladıklarına göz atalım.', karakter=Y, hedef='cikartma')

# Hafta sonu
ekle('hs_gunaydin', 'Günaydın!', 'Hafta sonu geldi. Kahvaltıdan sonra küçük bir macera ister misin?', 'sabah', gun='hafta_sonu')
ekle('hs_kahvalti', 'Kahvaltıda kaç zeytin?', 'Karabaş tabağındaki zeytinleri sayıyor. Sende kaç tane var?', 'sabah', P, gun='hafta_sonu')
ekle('hs_park', 'Güneşli bir gün', 'Parkta kaç salıncak var? Say, dönünce Pamuk’a söyle.', 'sabah', T, gun='hafta_sonu')
ekle('hs_pijama', 'Pijamalı matematik', 'Paytak hâlâ pijamalı. Onunla yatakta minik bir tur oynar mısın?', 'sabah', Y, gun='hafta_sonu')
ekle('hs_aile', 'Birlikte oynayalım', 'Bugün bir soruyu sen çöz, bir soruyu evden biri çözsün.', gun='hafta_sonu')
ekle('hs_serbest', 'Hafta sonu keyfi', 'Resim yap, koş, oyna. Canın isteyince Mırnav haritada.', 'ogleden_sonra', gun='hafta_sonu')
ekle('hs_mutfak', 'Mutfakta ölçü zamanı', 'Kek için kaç yumurta gerekir? Sor bakalım, sonra pizza oyununa uğra.', 'ogleden_sonra', P, gun='hafta_sonu')
ekle('hs_gece', 'Güzel bir gündü', 'Bugün en çok neye güldün? Pamuk bir soruyla günü kapatmak istiyor.', 'aksam', T, gun='hafta_sonu')
ekle('hs_plan', 'Yeni hafta, yeni ada', 'Gelecek hafta hangi durağa gidelim? Haritaya birlikte bakalım.', 'aksam', Y, gun='hafta_sonu')

assert len({x['kod'] for x in L}) == len(L) and len({x['metin'] for x in L}) == len(L)
yer = pathlib.Path(__file__).resolve().parent.parent / 'assets' / 'bildirimler.json'


def yaz(dosya, liste):
    dosya.write_text('[\n' + ',\n'.join('  ' + json.dumps(x, ensure_ascii=False) for x in liste) + '\n]\n', encoding='utf-8')


yaz(yer, L)
panel = yer.parents[2] / 'sunucu' / 'database' / 'bildirimler.json'
kodlar = {x['kod'] for x in L}
yaz(panel, [{k: x[k] for k in ('kod', 'baslik', 'metin', 'dilim')} for x in L] + [x for x in json.loads(panel.read_text(encoding='utf-8')) if x['kod'] not in kodlar])
print(len(L), 'metin')
