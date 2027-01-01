<# : Matematik Macerasi guncelleyici. Cift tiklayin. (Toplu is + PowerShell karmasi: alttaki kod PowerShell'dir.)
@echo off
setlocal
set "MM_DIZIN=%~dp0"
set "MM_BAT=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = Get-Content -LiteralPath $env:MM_BAT -Encoding UTF8 -Raw; Invoke-Expression $s"
set "KOD=%ERRORLEVEL%"
if not defined MM_SESSIZ pause
exit /b %KOD%
#>

# Bu dosyanın durduğu klasöre indirir:
#   kaynak\                 kaynak kod (git varsa clone/pull, yoksa zip)
#   sunucu\public_html\     sunucuya yüklenecek son paket (zip'i de yanındadır)
#   android\                son Android demo APK'sı
# Dosyayı depo içindeki araclar\ klasöründen değil, kendi klasörüne kopyalayıp çalıştırın.
#
# Dal: çalışma dalı aşağıdaki $varsayilanDal satırındadır. Değiştirmek için bu dosyanın yanına
# dal.txt koyup ilk satırına dalın adını yazın (ör. main).
#
# Depo gizli olduğundan GitHub girişi gerekir. İki yol vardır:
#   1. github-anahtari.txt: bu dosyanın yanına konur, ilk satırında erişim anahtarı durur.
#      github.com > Settings > Developer settings > Fine-grained tokens: yalnızca bu depo,
#      izinler Contents: Read-only ve Actions: Read-only. En dar yetkili yol budur.
#   2. Git for Windows'un kendi girişi: ilk çalıştırmada tarayıcı açılıp GitHub girişi istenir.
#      Paketleri indirmek için aynı giriş kullanılır.
# Anahtar ekrana, komut satırına ve ayar dosyalarına yazılmaz; yalnızca GitHub'a gönderilir.
# github-anahtari.txt dosyasını kimseyle paylaşmayın.
#
# Deneme için ortam değişkenleri: MM_DEPO, MM_DAL, MM_GITHUB_ANAHTAR, MM_KAYNAK_URL, MM_API
# (MM_API yalnızca https ya da 127.0.0.1 olabilir), MM_SESSIZ (sonda beklemez).

$varsayilanDal = 'claude/epic-gauss-sqsw9f'

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$kok = ($env:MM_DIZIN).TrimEnd('\', '/')
$depo = if ($env:MM_DEPO) { $env:MM_DEPO } else { 'mrbalkay/Matematik-App-ilkokul' }
$kaynakAdres = if ($env:MM_KAYNAK_URL) { $env:MM_KAYNAK_URL } else { "https://github.com/$depo.git" }
$api = if ($env:MM_API) { $env:MM_API.TrimEnd('/') } else { 'https://api.github.com' }
$kaynak = Join-Path $kok 'kaynak'
$sunucu = Join-Path $kok 'sunucu'
$android = Join-Path $kok 'android'
# Geçici klasör aynı sürücüde olmalı: PowerShell 5.1 klasörü sürücüler arasında taşıyamaz
$gecici = Join-Path $kok ('.gecici-' + [guid]::NewGuid().ToString('N'))
# Zip ile indirilen kaynak kopyasının işareti: bu varsa klasör bizimdir, yedeklemeden yenilenir
$zipIsareti = '.guncelle-zip'
$sonKod = 0

function Baslik($metin) { Write-Host ''; Write-Host "== $metin ==" -ForegroundColor Cyan }
function Sil($yol) { if (Test-Path -LiteralPath $yol) { Remove-Item -LiteralPath $yol -Recurse -Force } }

# Dosyanın boş olmayan ilk satırı; ReadAllLines Not Defteri'nin BOM'unu tanır ve atar
function IlkSatir($dosya) {
    if (-not (Test-Path -LiteralPath $dosya)) { return $null }
    $satir = @([IO.File]::ReadAllLines($dosya) | Where-Object { $_.Trim() }) | Select-Object -First 1
    if ($satir) { return ([string]$satir).Trim() }
    return $null
}

function AnahtarBul {
    if ($env:MM_GITHUB_ANAHTAR -and $env:MM_GITHUB_ANAHTAR.Trim()) { return $env:MM_GITHUB_ANAHTAR.Trim(), 'MM_GITHUB_ANAHTAR' }
    $a = IlkSatir (Join-Path $kok 'github-anahtari.txt')
    if ($a) { return $a, 'github-anahtari.txt' }
    return $null, $null
}

# git'in kayıtlı GitHub girişi (Git Credential Manager). Soru sormaz; kayıt yoksa boş döner.
function GitGirisi {
    if (-not $git -or $kaynakAdres -notmatch '^https://([^/]+)/') { return $null }
    $sunucuAdi = $Matches[1]
    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'never'
    # PowerShell 5.1 git'in uyarı satırını hata saymasın (yalnızca bu işlev içinde geçerlidir)
    $ErrorActionPreference = 'Continue'
    try {
        $satirlar = @('protocol=https', "host=$sunucuAdi", "path=$depo.git", '') | git credential fill 2>$null
        foreach ($s in @($satirlar)) { if ($s -match '^password=(.+)$') { return $Matches[1].Trim() } }
    } catch { } finally { GitAnahtarKaldir }
    return $null
}

function ApiGuvenliMi($adres) {
    return ($adres -match '^https://[^/]+(/|$)') -or ($adres -match '^http://(127\.0\.0\.1|localhost)(:\d+)?(/|$)')
}

# GitHub API isteği; $hedef verilmezse yanıtın metnini, verilirse dosyaya yazıp $true döndürür. 404'te $null.
# Yönlendirme elle izlenir: PowerShell 5.1 Authorization başlığını yönlendirilen adrese de gönderir.
# Bu hem anahtarı indirme sunucusuna sızdırır hem de isteğin reddedilmesine yol açar.
function ApiIstegi($yol, $tur, $hedef) {
    $adres = "$api/$yol"
    $basliklar = @{ Accept = $tur; 'X-GitHub-Api-Version' = '2022-11-28' }
    if ($anahtar) { $basliklar.Authorization = "Bearer $anahtar" }
    try {
        # 5.1'de 3xx yanıt döner ve yalnızca "en çok yönlendirme sayısı aşıldı" uyarısı yazılır (susturulur)
        $yanit = Invoke-WebRequest -Uri $adres -Headers $basliklar -MaximumRedirection 0 -UseBasicParsing -ErrorAction SilentlyContinue
    } catch {
        # 4xx/5xx (PowerShell 7'de 3xx de) hata olarak gelir; yanıt hatanın içindedir
        $yanit = $_.Exception.Response
        if (-not $yanit) { throw }
    }
    $kod = [int]$yanit.StatusCode
    $script:sonKod = $kod
    if ($kod -ge 300 -and $kod -lt 400) {
        $yer = $yanit.Headers.Location
        if (-not $yer) { try { $yer = $yanit.Headers['Location'] } catch { } }
        $yer = [string](@($yer)[0])
        if (-not $yer) { throw "GitHub yönlendirme adresi vermedi: $yol" }
        if ($yer -notmatch '^[a-z][a-z0-9+.-]*://') { $yer = [Uri]::new([Uri]$adres, $yer).AbsoluteUri }
        Invoke-WebRequest -Uri $yer -OutFile $hedef -UseBasicParsing
        return $true
    }
    if ($kod -ge 200 -and $kod -lt 300) {
        if (-not $hedef) {
            # Tür belirtilmemişse 5.1 bayt dizisi verir
            if ($yanit.Content -is [byte[]]) { return [Text.Encoding]::UTF8.GetString($yanit.Content) }
            return $yanit.Content
        }
        [IO.File]::WriteAllBytes($hedef, $yanit.RawContentStream.ToArray())
        return $true
    }
    if ($kod -eq 404) { return $null }
    if ($kod -in 401, 403) {
        $nereden = if ($anahtar) { "anahtar: $anahtarKaynagi" } else { 'anahtar yok' }
        throw ("GitHub girişi kabul edilmedi (HTTP $kod; $nereden). Anahtar yanlış ya da süresi dolmuş olabilir veya " +
            "bu depo için 'Contents' ve 'Actions' okuma izni yoktur. Yenisini oluşturun (guncelle.bat dosyasının başındaki açıklama).")
    }
    throw "GitHub isteği başarısız: HTTP $kod ($yol)"
}

# Anahtarı git'e ortam değişkenleriyle verir (git 2.31+). Yalnızca https adresinin kendi sunucusuna gönderilir.
function GitAnahtarVer($adres) {
    if (-not $anahtar) { return }   # git'in kendi girişi: gerekirse tarayıcıda sorar
    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'never'
    if ($adres -notmatch '^(https://[^/]+/)') { return }
    $kapsam = $Matches[1]
    $b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$anahtar"))
    $env:GIT_CONFIG_COUNT = '1'
    $env:GIT_CONFIG_KEY_0 = "http.$kapsam.extraheader"
    $env:GIT_CONFIG_VALUE_0 = "AUTHORIZATION: basic $b64"
}
function GitAnahtarKaldir {
    foreach ($ad in 'GIT_CONFIG_COUNT', 'GIT_CONFIG_KEY_0', 'GIT_CONFIG_VALUE_0', 'GIT_TERMINAL_PROMPT', 'GCM_INTERACTIVE') {
        Remove-Item -LiteralPath "Env:$ad" -ErrorAction SilentlyContinue
    }
}

# git çalıştırır, çıkış kodunu döndürür. Çıktısı ekrana gider; PowerShell 5.1 git'in bilgi satırını hata saymasın
function Git-Calistir([string[]]$p) {
    $eskiTercih = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & git @p | Out-Host; return $LASTEXITCODE } finally { $ErrorActionPreference = $eskiTercih }
}

function SonCommit($klasor) { return [string](git -C $klasor log -1 --format='%h %s') }

function GirisYok {
    if ($anahtar) { return "Depoya ya da '$dal' dalına erişilemedi." }
    return "Depoya erişilemedi. Depo gizli: github-anahtari.txt koyun ya da git'e GitHub girişi yapın (guncelle.bat dosyasının başındaki açıklama)."
}

function KaynakZip($yeni) {
    $zip = Join-Path $gecici 'kaynak.zip'
    if (-not (ApiIstegi "repos/$depo/zipball/$dal" 'application/vnd.github+json' $zip)) { throw (GirisYok) }
    $acik = Join-Path $gecici 'kaynak-zip'
    Expand-Archive -LiteralPath $zip -DestinationPath $acik -Force
    $ic = Get-ChildItem -LiteralPath $acik -Directory | Select-Object -First 1
    Move-Item -LiteralPath $ic.FullName -Destination $yeni
    Set-Content -LiteralPath (Join-Path $yeni $zipIsareti) -Value 'guncelle.bat bu klasörü her çalıştırmada yeniden indirir; buradaki değişiklikler silinir.' -Encoding UTF8
}

# Yeni klasörü yerine koyar; eskisi ancak yenisi yerleştikten sonra silinir
function Yerlestir($yeni, $hedef) {
    $eski = "$hedef.eski"
    Sil $eski
    if (Test-Path -LiteralPath $hedef) { Rename-Item -LiteralPath $hedef -NewName (Split-Path $eski -Leaf) }
    Move-Item -LiteralPath $yeni -Destination $hedef
    Sil $eski
}

# Yarıda kesilmiş bir önceki çalıştırmanın artıkları
function Toparla($hedef) {
    $eski = "$hedef.eski"
    if ((Test-Path -LiteralPath $eski) -and -not (Test-Path -LiteralPath $hedef)) {
        Rename-Item -LiteralPath $eski -NewName (Split-Path $hedef -Leaf)
    }
    Sil $eski
}

# Çalışma dalında GitHub Actions'ın ürettiği, süresi dolmamış en yeni çıktı; yoksa $null
function SonCikti($ad) {
    $y = ApiIstegi "repos/$depo/actions/artifacts?name=$ad&per_page=50" 'application/vnd.github+json' $null
    if (-not $y) { return $null }
    return @((ConvertFrom-Json $y).artifacts | Where-Object { -not $_.expired -and $_.workflow_run.head_branch -eq $dal } |
        Sort-Object { [long]$_.id } -Descending) | Select-Object -First 1
}

function KaynakAl {
    Toparla $kaynak
    if ($git -and (Test-Path -LiteralPath (Join-Path $kaynak '.git'))) {
        GitAnahtarVer ([string](git -C $kaynak remote get-url origin))
        try { $k = Git-Calistir @('-C', $kaynak, 'fetch', '--quiet', 'origin', "+refs/heads/${dal}:refs/remotes/origin/$dal") } finally { GitAnahtarKaldir }
        if ($k -ne 0) { throw (GirisYok) }
        if ((Git-Calistir @('-C', $kaynak, 'checkout', '--quiet', $dal, '--')) -ne 0) { throw "$dal dalına geçilemedi (kaynak klasöründe kaydedilmemiş değişiklik olabilir)." }
        if ((Git-Calistir @('-C', $kaynak, 'merge', '--ff-only', '--quiet', "origin/$dal")) -ne 0) { throw 'kaynak klasöründe daldan ayrılan yerel değişiklikler var; üzerine yazılmadı.' }
        Write-Host ('kaynak güncel: ' + (SonCommit $kaynak)) -ForegroundColor Green
        return
    }
    $yeni = Join-Path $gecici 'kaynak'
    $gitIle = $false
    if ($git) {
        GitAnahtarVer $kaynakAdres
        try { $k = Git-Calistir @('clone', '--quiet', '--no-single-branch', '--branch', $dal, $kaynakAdres, $yeni) } finally { GitAnahtarKaldir }
        if ($k -eq 0) { $gitIle = $true }
        elseif ($anahtar) {
            Write-Host 'git clone başarısız; kaynak kod zip olarak indiriliyor.' -ForegroundColor Yellow
            Sil $yeni
        } else { throw (GirisYok) }
    }
    if (-not $gitIle) { KaynakZip $yeni }
    if ((Test-Path -LiteralPath $kaynak) -and -not (Test-Path -LiteralPath (Join-Path $kaynak $zipIsareti))) {
        # Bizim indirmediğimiz ya da git ile alınmış bir klasör: içindekiler kaybolmasın
        $yedek = 'kaynak-yedek-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
        Rename-Item -LiteralPath $kaynak -NewName $yedek
        Write-Host "Önceki kaynak klasörü yedeklendi: $yedek"
    }
    Yerlestir $yeni $kaynak
    if ($gitIle) { Write-Host ('kaynak indirildi: ' + (SonCommit $kaynak)) -ForegroundColor Green }
    else { Write-Host 'kaynak indirildi (zip olarak; her çalıştırmada yenilenir).' -ForegroundColor Green }
}

# Sunucu paketi: "sunucu-son" sürümünden (public_html.zip + SURUM.txt); yoksa dalın son "sunucu-paketi" çıktısından
function SunucuAl {
    $hedef = Join-Path $sunucu 'public_html'
    $surumDosya = Join-Path $sunucu 'SURUM.txt'
    Toparla $hedef
    $zip = Join-Path $gecici 'sunucu.zip'
    $yeniSurum = Join-Path $gecici 'SURUM.txt'
    $indir = $null
    $y = ApiIstegi "repos/$depo/releases/tags/sunucu-son" 'application/vnd.github+json' $null
    if ($y) {
        $varlik = @{}
        foreach ($v in @((ConvertFrom-Json $y).assets)) { $varlik[$v.name] = $v.id }
        if ($varlik.ContainsKey('public_html.zip') -and $varlik.ContainsKey('SURUM.txt')) {
            [void](ApiIstegi "repos/$depo/releases/assets/$($varlik['SURUM.txt'])" 'application/octet-stream' $yeniSurum)
            $indir = "repos/$depo/releases/assets/$($varlik['public_html.zip'])"
        }
    }
    if (-not $indir) {
        $c = SonCikti 'sunucu-paketi'
        if (-not $c) { Write-Host 'Henüz hazır sunucu paketi yok.' -ForegroundColor Yellow; return }
        Set-Content -LiteralPath $yeniSurum -Value "$dal $($c.workflow_run.head_sha) ($($c.id))" -Encoding UTF8
        $indir = "repos/$depo/actions/artifacts/$($c.id)/zip"
    }
    $surum = IlkSatir $yeniSurum
    if ($surum -eq (IlkSatir $surumDosya) -and (Test-Path -LiteralPath $hedef)) {
        Write-Host "Sunucu paketi değişmedi: $surum" -ForegroundColor Green
        return
    }
    if (-not (ApiIstegi $indir 'application/octet-stream' $zip)) { throw 'Sunucu paketi indirilemedi.' }
    $acik = Join-Path $gecici 'sunucu'
    Expand-Archive -LiteralPath $zip -DestinationPath $acik -Force
    $icZip = Join-Path $acik 'public_html.zip'
    if (Test-Path -LiteralPath $icZip) { $zip = $icZip; $acik = Join-Path $gecici 'sunucu-ic'; Expand-Archive -LiteralPath $zip -DestinationPath $acik -Force }
    $paket = Join-Path $acik 'public_html'
    if (-not (Test-Path -LiteralPath (Join-Path $paket 'index.php'))) { throw 'İndirilen sunucu paketi beklenen yapıda değil.' }
    New-Item -ItemType Directory -Force -Path $sunucu | Out-Null
    Copy-Item -LiteralPath $zip -Destination (Join-Path $sunucu 'public_html.zip') -Force
    Yerlestir $paket $hedef
    # Sürüm en son yazılır: yarıda kalırsa bir sonraki çalıştırma paketi yeniden indirir
    Copy-Item -LiteralPath $yeniSurum -Destination $surumDosya -Force
    Write-Host "Yeni sunucu paketi: $surum" -ForegroundColor Green
    Write-Host "  Yüklenecek klasör: $hedef"
    Write-Host '  Yükleme adımları kaynak\docs içindeki sunucu kurulum belgesindedir.'
}

function AndroidAl {
    $surumDosya = Join-Path $android 'SURUM.txt'
    $c = SonCikti 'android-demo-apk'
    if (-not $c) { Write-Host "Bu dalda indirilebilir Android demosu yok (GitHub çıktıları 90 gün saklar)." -ForegroundColor Yellow; return }
    $apk = Join-Path $android 'MatematikMacerasi-demo.apk'
    $surum = "$dal $($c.workflow_run.head_sha) ($($c.id))"
    if ($surum -eq (IlkSatir $surumDosya) -and (Test-Path -LiteralPath $apk)) { Write-Host "Android demosu değişmedi: $apk" -ForegroundColor Green; return }
    $zip = Join-Path $gecici 'android.zip'
    if (-not (ApiIstegi "repos/$depo/actions/artifacts/$($c.id)/zip" 'application/vnd.github+json' $zip)) { throw 'Android demosu indirilemedi.' }
    $acik = Join-Path $gecici 'android'
    Expand-Archive -LiteralPath $zip -DestinationPath $acik -Force
    $yeni = Get-ChildItem -LiteralPath $acik -Filter *.apk -Recurse | Select-Object -First 1
    if (-not $yeni) { throw 'İndirilen çıktıda APK yok.' }
    New-Item -ItemType Directory -Force -Path $android | Out-Null
    Move-Item -LiteralPath $yeni.FullName -Destination $apk -Force
    Set-Content -LiteralPath $surumDosya -Value $surum -Encoding UTF8
    Write-Host "Yeni Android demosu: $apk" -ForegroundColor Green
}

$hatali = $false
function Adim($ad, $is) {
    Baslik $ad
    try { & $is } catch {
        $script:hatali = $true
        Write-Host "HATA: $($_.Exception.Message)" -ForegroundColor Red
    }
}

try {
    $ust = Split-Path $kok -Parent
    if ((Split-Path $kok -Leaf) -eq 'araclar' -and $ust -and (Test-Path -LiteralPath (Join-Path $ust '.git'))) {
        Write-Host 'HATA: guncelle.bat depo içindeki araclar klasöründen çalıştırıldı.' -ForegroundColor Red
        Write-Host 'Dosyayı ayrı bir klasöre (ör. Belgeler\Matematik) kopyalayıp oradan çalıştırın.'
        exit 1
    }
    $dal = if ($env:MM_DAL) { $env:MM_DAL } else { IlkSatir (Join-Path $kok 'dal.txt') }
    if (-not $dal) { $dal = $varsayilanDal }
    if ($dal -notmatch '^[A-Za-z0-9][A-Za-z0-9._/-]*$') { throw "Dal adı geçersiz: $dal" }
    if (-not (ApiGuvenliMi $api)) { throw "MM_API güvenli bir adres değil ($api)." }
    Get-ChildItem -LiteralPath $kok -Directory -Filter '.gecici-*' -Force -ErrorAction SilentlyContinue | ForEach-Object { Sil $_.FullName }
    New-Item -ItemType Directory -Force -Path $gecici | Out-Null

    $git = Get-Command git -ErrorAction SilentlyContinue
    $anahtar, $anahtarKaynagi = AnahtarBul
    if ($anahtar) { Write-Host "GitHub erişim anahtarı: $anahtarKaynagi" }

    Adim "Kaynak kod ($dal)" { KaynakAl }
    if (-not $anahtar) {
        $anahtar = GitGirisi
        $anahtarKaynagi = "git'in GitHub girişi"
    }
    if ($anahtar -or $env:MM_API) {
        Adim 'Sunucu paketi (public_html)' { SunucuAl }
        Adim 'Android demosu' { AndroidAl }
    } else {
        Write-Host ''
        Write-Host 'Sunucu paketi ve Android demosu için github-anahtari.txt gerekir (dosyanın başındaki açıklama).' -ForegroundColor Yellow
    }

    Write-Host ''
    if ($hatali) { Write-Host 'Bazı adımlar tamamlanamadı (yukarıdaki HATA satırları).' -ForegroundColor Red; exit 1 }
    Write-Host "Tamam. Klasör: $kok" -ForegroundColor Green
    exit 0
} catch {
    Write-Host ('HATA: ' + $_.Exception.Message) -ForegroundColor Red
    exit 1
} finally {
    try { Sil $gecici } catch { }
}
