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

## Durum

Tüm modüller uçtan uca çalışır durumda: kimlik doğrulama (davet kodlu kayıt +
giriş), sol menü kabuğu, gösterge paneli, Projeler, Müşteriler, Taşeronlar,
İşlemler, Hakediş, Puantaj, Şantiye Defteri, Faturalar, Bütçe, İş Programı ve
Raporlar. Hakediş hesaplamaları (brüt tutar, avans kesintisi, net ödeme) ve
Raporlar ekranındaki vergi özetleri sunucu tarafında yeniden hesaplanır;
istemci yalnızca önizleme/gösterim amaçlı aynı formülleri kullanır.
