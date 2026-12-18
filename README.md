# Eska Yapı – Proje Yönetim Sistemi (v2)

İnşaat proje yönetimi için masaüstü/mobil uygulama. Eski Replit tabanlı web
uygulamasının (`Eskapm/ProjeYonetimim`) yerini alacak şekilde sıfırdan
yazılmaktadır.

## Mimari

- **İstemci** (`client/`): Flutter (Dart) — Windows, Android ve iOS için tek
  kod tabanından native uygulama. Oturum, çerez tabanlı (session cookie).
- **Sunucu** (`server/`): Node.js + Express + TypeScript, PostgreSQL + Drizzle
  ORM. Saf JSON REST API — HTML/istemci sunmaz.
- **Veritabanı**: Merkezi PostgreSQL (tüm cihazlar aynı veriyi görür).

## Sunucuyu çalıştırma

```bash
cd server
cp .env.example .env   # DATABASE_URL, SESSION_SECRET, REGISTRATION_SECRET doldurun
npm install
npm run db:push        # şemayı veritabanına uygular
npm run dev             # http://localhost:5000
```

Yeni hesap açmak için `/api/register` isteğinde `REGISTRATION_SECRET` ile
eşleşen bir `invitationCode` göndermek gerekir.

## İstemciyi çalıştırma

```bash
cd client
flutter pub get
flutter run -d windows   # veya android / ios / chrome (geliştirme için)
```

Sunucu adresini değiştirmek için:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000
```

## Windows'ta hazır kurulum dosyasıyla deneme

`client/` içinde bir değişiklik `main`'e her push edildiğinde, GitHub Actions
otomatik olarak gerçek bir Windows derlemesi üretir (GitHub'ın kendi Windows
makinesinde derlenir; bu proje Linux üzerinden Windows .exe üretemez).

İndirmek için:

1. GitHub'da depoyu açın → **Actions** sekmesi.
2. En üstteki **"Windows istemci derlemesi"** çalışmasına tıklayın (yeşil tik
   olana kadar birkaç dakika sürebilir).
3. Sayfanın altındaki **Artifacts** bölümünden indirin:
   - **EskaYapiKurulum-exe** → çift tıklayıp kuracağınız normal kurulum
     dosyası (önerilen).
   - **EskaYapi-Windows-zip** → kurulum gerektirmeyen, klasöre çıkarıp
     doğrudan çalıştırabileceğiniz taşınabilir sürüm (yedek seçenek).

Uygulama varsayılan olarak `http://localhost:5000` adresindeki sunucuya
bağlanır. Yani aynı Windows PC'de sunucuyu da çalıştırmanız gerekir:

1. [Node.js](https://nodejs.org) (LTS sürüm) ve
   [PostgreSQL](https://www.postgresql.org/download/windows/) kurun.
2. PowerShell'de:
   ```powershell
   cd server
   copy .env.example .env   # DATABASE_URL, SESSION_SECRET, REGISTRATION_SECRET doldurun
   npm install
   npm run db:push
   npm run dev
   ```
3. Sunucu çalışırken kurduğunuz Eska Yapı uygulamasını açıp davet kodunuzla
   (`.env`'deki `REGISTRATION_SECRET`) kayıt olun.

### Sunucuyu Windows servisi olarak çalıştırma (önerilen)

`npm run dev` komutunu her seferinde elle çalıştırmak yerine, sunucuyu
PostgreSQL gibi PC açıldığında kendiliğinden başlayan kalıcı bir Windows
servisi yapabilirsiniz. Yönetici (Administrator) olarak açılmış bir
PowerShell'de, `server` klasöründe:

```powershell
npm install
npm run build
npm run service:install
```

Bu, `EskaYapiSunucusu` adında bir Windows servisi kurar ve başlatır. Durumunu
kontrol etmek için:

```powershell
Get-Service EskaYapiSunucusu
```

Servisi kaldırmak isterseniz (yine Yönetici PowerShell'de):

```powershell
npm run service:uninstall
```

Sunucu farklı bir makinede/adreste çalışacaksa, derlemeyi
`flutter build windows --dart-define=API_BASE_URL=http://<sunucu-ip>:5000`
ile yeniden almak gerekir (CI'daki workflow dosyasına bu parametre
eklenebilir).

## Durum

Tüm modüller uçtan uca çalışır durumda: kimlik doğrulama (davet kodlu kayıt +
giriş), sol menü kabuğu, gösterge paneli, Projeler, Müşteriler, Taşeronlar,
İşlemler, Hakediş, Puantaj, Şantiye Defteri, Faturalar, Bütçe, İş Programı ve
Raporlar. Hakediş hesaplamaları (brüt tutar, avans kesintisi, net ödeme) ve
Raporlar ekranındaki vergi özetleri sunucu tarafında yeniden hesaplanır;
istemci yalnızca önizleme/gösterim amaçlı aynı formülleri kullanır.
