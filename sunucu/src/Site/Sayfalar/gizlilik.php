<?php
declare(strict_types=1);

use Matematik\Cekirdek\Ayar;
use Matematik\Hizmet\Ayarlar;
use Matematik\Hizmet\Silme;
use Matematik\Site\Duzen;

// Bu metin sunucunun gerçek davranışını anlatır. Davranış değişirse metin ve sürümü de değişmelidir.
$ad = Duzen::e(Ayar::metin('yasal.ad'));
$adres = Duzen::e(Ayar::metin('yasal.adres'));
$eposta = Duzen::e(Ayar::metin('yasal.eposta'));
$ay = Ayarlar::saklamaAy();
$deneme = Silme::DENEME_GUN;

$govde = <<<HTML
<h1>Gizlilik ve KVKK aydınlatma metni</h1>
<p class="ozet">Çocuğunuzun takma adı kullanım kayıtlarına yazılmaz. Reklam, reklam kimliği ve üçüncü taraf izleme aracı yoktur. Uygulama hesapsız ve internetsiz oynanır.</p>
<p>Metin sürümü: 2027-01-01</p>

<h2>Veri sorumlusu</h2>
<p>$ad<br>$adres<br><a href="mailto:$eposta">$eposta</a></p>

<h2>Cihazda kalan bilgiler</h2>
<p>Çocuğun takma adı, seçtiği karakter, sınıfı, yıldızları, çıkartmaları ve ilerlemesi cihazda tutulur. Takma ad gerçek ad olmak zorunda değildir. Hesap açıp yedeklemeyi kullanmadığınız sürece bu bilgiler sunucumuza gelmez. Sorular uygulamanın içindeki hazır kayıtlarla seslendirilir, seslendirme için hiçbir bilgi cihazdan çıkmaz; hatırlatma bildirimlerini cihazın kendisi planlar.</p>

<h2>Uygulamadan sunucuya gelen kullanım kayıtları</h2>
<div class="tablo-kap"><table>
<thead><tr><th>Ne</th><th>Neden</th></tr></thead>
<tbody>
<tr><td>Uygulamanın kendi ürettiği rastgele kurulum numarası. Cihaz ya da reklam kimliği değildir.</td><td>Kaç kurulumun etkin olduğunu saymak, aynı kaydı iki kez saymamak</td></tr>
<tr><td>Platform (Android, iOS, web), uygulama sürümü, işletim sisteminin ana sürümü, telefon ya da tablet olduğu, dil</td><td>Hataları ayırmak, hangi sürümlerin desteklenmesi gerektiğini bilmek</td></tr>
<tr><td>Açılışlar, oturum süresi, açılan ekran (harita, çıkartmalar, dolap, ebeveyn)</td><td>Uygulamanın kullanılıp kullanılmadığını görmek</td></tr>
<tr><td>Oynanan oyun, ada, sınıf, yıldız, doğru ve yanlış sayısı, süre, oyunun bırakıldığı soru</td><td>Zor ya da sıkıcı gelen yerleri bulup düzeltmek</td></tr>
<tr><td>Eklenen profilin yalnızca sınıfı ve karakteri; bildirim izninin durumu ve hangi hatırlatmanın açıldığı</td><td>İçeriği sınıflara göre dengelemek, işe yaramayan hatırlatmaları kaldırmak</td></tr>
<tr><td>Kayıt sırasında ebeveyn hesabına giriş yapılmış olup olmadığı, yapılmışsa hangi hesap olduğu</td><td>Üyeli ve üyesiz kullanımı ayırmak, hesabınızı silince bağlı kayıtları da silebilmek</td></tr>
</tbody></table></div>
<p>Takma ad, konum, rehber, fotoğraf ve serbest metin bu kayıtlarda yer almaz. Kayıtlara IP adresi yazılmaz. Gönderimi uygulamanın ebeveyn bölümünden kapatabilirsiniz; oyunlar aynı şekilde çalışır.</p>

<h2>Ebeveyn hesabı</h2>
<p>Hesap isteğe bağlıdır ve ebeveyne aittir; ebeveyn kilidinin arkasından açılır. E-posta adresiniz, şifrenizin geri çevrilemeyen özeti, onayladığınız metin sürümü, oturumlarınız ve varsa Pro üyeliğinizin bitiş tarihi tutulur. Size yalnızca hesabınızla ilgili e-postalar gönderilir: doğrulama, şifre sıfırlama, şifre değişikliği ve silme onayı.</p>

<h2>Üyelik satın alma</h2>
<p>Haftalık, aylık ve yıllık üyelikler App Store ya da Google Play üzerinden alınır. Ödeme bilgilerinizi yalnızca mağaza işler; kart bilgisi ve satın alma kaydı bize gelmez, üyeliğin sürüp sürmediği cihazınızda mağazaya sorulur.</p>

<h2>İlerleme yedeği</h2>
<p>Hesapla giriş yapıp yedeklemeyi kullanırsanız ilerleme kaydı sunucuya kopyalanır. <strong>Bu yedek çocuklarınızın takma adlarını da içerir.</strong> Sunucuda şifreli durur, yönetim ekranlarında içeriği gösterilmez; yalnızca sizin cihazlarınıza geri yüklemek için kullanılır.</p>

<h2>Web sitesi ziyaretleri</h2>
<p>Site çerez kullanmaz. Açılan sayfa, geldiğiniz sitenin alan adı, cihaz türü ve tarayıcı adı kaydedilir. Aynı ziyaretçiyi aynı gün içinde iki kez saymamak için IP adresi ve tarayıcı bilgisinden, her gün değişen rastgele bir anahtarla özet çıkarılır; anahtar gün bitince silinir, özetten IP adresine dönülemez. Tarayıcınız “Do Not Track” ya da “Global Privacy Control” gönderiyorsa bu kayıt hiç yapılmaz.</p>
<p>Bunlardan ayrı olarak, her web sunucusu gibi sunucumuzun bağlantı günlüğü de güvenlik amacıyla bağlanan IP adresini ve istenen adresi kısa süreyle tutar. Art arda yapılan deneme ve saldırıları durdurmak için adresin geri çevrilemeyen bir özeti de en çok bir gün tutulur. Sitenin yönetim girişinde yapılan başarısız denemeler IP adresiyle kaydedilir ve $deneme gün sonra silinir; yöneticilerin kendi işlemleri de IP adresleriyle tutulur. Bunların hiçbiri kullanım kayıtlarıyla birleştirilmez. Yönetim ekranında uygulama kayıtlarının yanında IP adresi görünmez.</p>

<h2>Hukuki sebepler</h2>
<ul>
<li>Hesap, yedek ve Pro üyelik: sözleşmenin kurulması ve ifası (KVKK m. 5/2-c).</li>
<li>Kullanım kayıtları, site ziyaretleri ve güvenlik: temel haklarınıza zarar vermeden uygulamayı çalışır ve güvenli tutmaya yönelik meşru menfaat (KVKK m. 5/2-f). Kullanım kayıtlarını ebeveyn bölümünden kapatarak itiraz edebilirsiniz.</li>
</ul>

<h2>Saklama süreleri</h2>
<ul>
<li>Ayrıntılı kullanım ve ziyaret kayıtları $ay ay saklanır, sonra silinir. Geriye kişiye ya da kuruluma bağlanamayan günlük toplamlar kalır.</li>
<li>$ay ay boyunca kullanılmayan kurulumun kaydı silinir.</li>
<li>Yönetim girişindeki başarısız denemeler $deneme gün, yöneticilerin işlem kayıtları $ay ay saklanır.</li>
<li>Hesap ve yedek, siz silene kadar saklanır.</li>
</ul>

<h2>Kiminle paylaşılır</h2>
<p>Kayıtlar kendi sunucumuzda tutulur; satılmaz, reklam ya da analiz şirketlerine verilmez. Yalnızca yasal zorunluluk hâlinde yetkili kurumlara verilir. Uygulamayı indirdiğiniz App Store ya da Google Play'in kendi kayıtları o şirketlerin gizlilik koşullarına bağlıdır.</p>

<h2>Silme ve haklarınız</h2>
<p>Hesabınızı uygulamanın ebeveyn bölümünden ya da <a href="/hesap-silme">hesap silme sayfasından</a> silebilirsiniz. Hesapla birlikte yedek, oturumlar ve bağlı cihazların ayrıntılı kullanım kayıtları da silinir.</p>
<p>KVKK m. 11 uyarınca verilerinizin işlenip işlenmediğini öğrenme, bilgi isteme, düzeltme, silme ve itiraz haklarınız vardır. Ebeveyn olarak bu hakları çocuğunuz adına da kullanabilirsiniz. Başvurunuzu <a href="mailto:$eposta">$eposta</a> adresine gönderin; en geç 30 gün içinde yanıtlanır. Yanıtı yetersiz bulursanız Kişisel Verileri Koruma Kurulu'na şikâyette bulunabilirsiniz.</p>

<h2>Değişiklikler</h2>
<p>Bu metin değişirse yeni sürümü burada yayımlanır. Toplanan bilgileri genişleten bir değişiklik uygulamada ayrıca duyurulur.</p>
HTML;

return ['baslik' => 'Gizlilik ve KVKK', 'tanim' => 'Matematik Maceram hangi bilgileri, neden ve ne kadar süre tutar; çocukların gizliliği nasıl korunur.', 'govde' => $govde];
