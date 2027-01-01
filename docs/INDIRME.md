# Dosyaları bilgisayara indirme

Hazırlayan: Mehmet BALKAY

Depo gizlidir; ilk indirmede GitHub girişi istenir. Çalışma dalı: `claude/epic-gauss-sqsw9f`. Dal değişirse
aşağıdaki kodlarda yalnızca bu ad değişir.

## Windows: ilk indirme

[Git for Windows](https://git-scm.com/download/win) kurulu olmalı. **PowerShell**'i açıp yapıştırın:

```powershell
$klasor = "$HOME\Documents\Matematik"
New-Item -ItemType Directory -Force $klasor | Out-Null
git clone --branch claude/epic-gauss-sqsw9f https://github.com/mrbalkay/Matematik-App-ilkokul.git "$klasor\kaynak"
Copy-Item "$klasor\kaynak\araclar\guncelle.bat" $klasor
explorer $klasor
```

Tarayıcıda açılan GitHub girişini onaylayın. Açılan klasördeki `guncelle.bat` dosyasına çift tıklayınca son sunucu
paketi ve Android demosu da iner.

## Windows: sonraki güncellemeler

`guncelle.bat` dosyasına çift tıklayın ya da PowerShell'e yapıştırın:

```powershell
cd "$HOME\Documents\Matematik\kaynak"
git fetch origin
git checkout claude/epic-gauss-sqsw9f
git pull --ff-only
Copy-Item araclar\guncelle.bat ..
```

| Klasör | İçerik |
|---|---|
| `kaynak` | Kaynak kod |
| `sunucu` | Sunucuya yüklenecek `public_html` klasörü ve zip'i |
| `android` | Son Android demosu (APK) |

## Mac ve Linux: ilk indirme

```bash
mkdir -p ~/Matematik && cd ~/Matematik
git clone --branch claude/epic-gauss-sqsw9f https://github.com/mrbalkay/Matematik-App-ilkokul.git kaynak
```

## Mac ve Linux: sonraki güncellemeler

```bash
cd ~/Matematik/kaynak
git fetch origin && git checkout claude/epic-gauss-sqsw9f && git pull --ff-only
```

Parola sorarsa GitHub parolanızı değil, aşağıdaki erişim anahtarını yazın. Sunucu paketi ve APK için GitHub'da
**Actions** sekmesinde son başarılı çalışmaya girip **Artifacts** bölümünden indirin.

## Erişim anahtarı (isteğe bağlı)

Git yoksa ya da paketler inmiyorsa gerekir.

1. github.com > Settings > Developer settings > Personal access tokens > **Fine-grained tokens** > Generate new token.
2. Repository access: **Only select repositories** > `Matematik-App-ilkokul`.
3. Permissions: **Contents** ve **Actions**, ikisi de **Read-only**.
4. Anahtarı `guncelle.bat` dosyasının yanına `github-anahtari.txt` adıyla kaydedin. Kimseyle paylaşmayın.

## Takılırsa

- **"kaydedilmemiş değişiklik"** ya da **"ayrılan yerel değişiklikler"**: `kaynak` içinde değişiklik yapılmış. Gerekliyse
  başka yere kopyalayın, `kaynak` klasörünün adını değiştirip `guncelle.bat` dosyasını yeniden çalıştırın.
- **Başka dal:** `guncelle.bat` dosyasının yanına `dal.txt` koyup ilk satırına dalın adını yazın.
