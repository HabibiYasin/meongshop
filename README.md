# Meongshop

<img src="assets/images/Logo%20Full.png" alt="Meongshop" width="240">

Marketplace Android lokal untuk latihan manual testing dan Appium. Akun, produk,
toko, pengiriman, dan pembayaran adalah **simulasi**. Tidak ada backend, Firebase,
HTTP server, API eksternal, rekening sungguhan, atau transaksi nyata.

Credit to **Habibi Yasin**.

## QA Automation

Suite Appium UiAutomator2 dan Cucumber.js menguji alur Android dari login
sampai penyelesaian pesanan. Skenario Gherkin, step definitions, dan page objects
ada di [suite Appium](test/appium/). Lihat [bukti eksekusi checkout](docs/qa-checkout.md)
untuk mengikuti satu skenario dari langkah Gherkin sampai hasil pemeriksaannya.

[Unduh APK demo v1.0.0](https://github.com/HabibiYasin/meongshop/releases/download/v1.0.0/meongshop-v1.0.0.apk)
untuk mencoba aplikasi. Smoke test memakai APK uji **Meongshop Appium**. Setelah
[server Appium dan APK uji siap](#appium-cucumber-di-android), jalankan dari root repo.

```powershell
Set-Location .\test\appium
npm.cmd run test:smoke
```

Smoke test mencakup login akun Normal dan VIP, pencarian, validasi varian,
dan checkout dengan voucher. Tes Flutter untuk logika bisnis, SQLite, dan widget
dibahas di [bagian pengujian](#pengujian).

## Jalankan dan build

Teruji dengan Flutter **3.47.1**, Dart **3.13.1**, emulator `Medium_Phone`.
Gunakan Android SDK/JDK yang diterima `flutter doctor`. `pubspec.lock` disertakan.
Internet diperlukan untuk dependensi/build awal; aplikasi berjalan offline.

```powershell
flutter pub get
flutter devices
flutter run -d emulator-5554
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

APK: `build/app/outputs/flutter-apk/app-debug.apk`.
Application ID: `id.meshop.meshop`; activity: `.MainActivity`.
Test Lab tersedia secara default pada mode demo. Sembunyikan dan blokir lab dengan:

```powershell
flutter run --dart-define=DEMO_MODE=false
```

Ini tetap sandbox pembayaran simulasi. Signing/release produksi tidak termasuk.
Proyek khusus Android; target web/desktop tidak disiapkan.

## Akun dan fitur

Gunakan password `pass1234` untuk ketiga akun uji.

| Skenario | Email | Hasil login |
| --- | --- | --- |
| Normal | `normal@meshop.id` | Masuk sebagai pengguna normal |
| Blocked | `blocked@meshop.id` | Pesan “Akun ini diblokir.” |
| VIP | `vipnormal@meshop.id` | Masuk dengan status VIP untuk skenario khusus |

Akun Normal mendapat alamat utama uji di Jakarta dan akun VIP di Bandung.
Pembaruan mengisi alamat utama untuk akun yang belum memiliki alamat.

Pembaruan mengalihkan akun demo lama ke akun Normal sambil mempertahankan data
belanjanya. Edit profil mengubah nama tampilan. Password disimpan sebagai SHA-256
bersalt untuk sandbox.

Sesi, keranjang, alamat, wishlist, pesanan, ulasan, stok, dan konfigurasi lab
bertahan setelah restart. Keranjang/alamat/wishlist/pesanan terisolasi per akun.
Keranjang tamu terpisah; saat login, opsi **Pindahkan keranjang tamu**
menawarkan penggabungan eksplisit dengan pemeriksaan stok. Jika stok tidak cukup,
kurangi barang tamu atau matikan pilihan itu. Logout mempertahankan data akun.

Tab Aktivitas menyediakan Pesanan saya dan daftar produk yang disimpan ke Wishlist.
Pesanan dikelompokkan menjadi Belum bayar, Dikemas, Dikirim, dan Selesai.
Kelompok Dikirim mencakup status Diproses, Dikirim, dan Sampai.
Angka pada tiap kelompok menjumlahkan kuantitas barang dalam pesanan.
Ketuk ikon Keranjang di sebelah kolom pencarian Beranda untuk membuka keranjang.

Fitur tersedia: navigasi Beranda/Aktivitas/Test Lab/Akun; katalog, pencarian,
filter, sort, detail produk/toko, galeri lokal, varian, kuantitas, wishlist;
keranjang per toko, pilih barang/semua, edit jumlah/hapus, badge kuantitas;
CRUD alamat dan alamat utama; checkout multi toko, catatan per toko,
reguler/ekspres, voucher, pembayaran simulasi; riwayat/detail/filter status,
pembatalan, beli lagi, rating dan komentar. Loading, empty, error, retry,
validasi, dan notifikasi sukses ditangani.

Filter/sort harga memakai **harga mulai** yang ditampilkan kartu (varian termurah
atau harga dasar). Filter stok memakai total stok varian. Reset filter membersihkan
kategori/rentang harga/syarat stok; kata pencarian dan sort tetap di kontrolnya.
Produk dengan varian wajib dipilih; stok habis/jumlah melebihi stok ditolak.
Varian sama digabung di keranjang, varian berbeda menjadi baris berbeda.
Total hanya menghitung yang dipilih; barang lain tetap setelah checkout.

Alamat: nama penerima, telepon 10–14 digit diawali 0, kota lokal, kode pos 5 digit,
alamat lengkap minimal 5 karakter. Kota: Jakarta, Bandung, Surabaya, Yogyakarta,
Medan. Alamat snapshot pesanan tetap ada meskipun alamat akun dihapus.

## Struktur dan penyimpanan

```text
lib/main.dart                    Bootstrap, tema, lifecycle, expiry timer
lib/domain/models.dart           Model bertipe dan serialisasi
lib/domain/rules.dart            Harga/voucher/ongkir/stok/status/quote
lib/domain/catalog_query.dart    Kombinasi pencarian/filter/sort
lib/data/local_repository.dart   Seed, SQLite, antrean commit atomik
lib/data/mock_service.dart       Delay tetap, error sekali, reservasi/expiry
lib/state/shop_controller.dart   Riverpod Notifier dan use case
lib/presentation/                Shell, katalog, akun, alamat, checkout,
                                 pembayaran, pesanan, ulasan, Test Lab
assets/seed/                     Empat file JSON yang dapat diganti
assets/images/                   Ilustrasi dan fallback lokal
test/                            Tes Flutter, fixture, dan helper
test/appium/                     E2E Android dengan Appium dan Cucumber
automation/appium_smoke.py       E2E UiAutomator2 via protokol W3C
docs/automation.md               Setup dan locator automation
artifacts/                       Log, screenshot, hierarchy native Android
```

SQLite `meshop_v1.db`, tabel `app_state`, menyimpan dokumen JSON model versi 1.
Setiap mutasi menggunakan salinan state dan antrean serial, lalu satu transaksi
SQLite. Stok, order dan cart ter-commit bersama; kegagalan membatalkan keseluruhan.
Pola ini sesuai katalog latihan kecil. Tidak ada server atau sinkronisasi cloud.
Seed dimuat hanya saat pertama membuat database atau reset.

## Mengganti data dan gambar

Bila lebih nyaman mengisi spreadsheet, gunakan
[template Excel Produk dan Toko](templates/Template_Produk_Toko_Meshop.xlsx).
Workbook berisi tepat dua sheet, dropdown, contoh produk/varian, dan petunjuk
kolom. Isi baris DATA lalu kirim kembali beserta foto/ZIP untuk dikonversi ke JSON.
Lihat [panduan pengisian](templates/PANDUAN.md).

1. Edit `assets/seed/stores.json`, `products.json`, `categories.json`, `vouchers.json`.
   Nama toko/produk tidak di-hardcode di widget atau aturan transaksi.
2. Gunakan ID unik/stabil dan relasi `storeId`/`categoryId` yang benar. Nominal harga,
   nilai diskon, dan stok adalah integer nonnegatif; persentase integer 0–100.
3. Simpan PNG/JPG dalam `assets/images/`; isikan path aset lokal pada JSON.
   Jangan hapus `placeholder.png`, yang menjadi fallback bila gambar gagal dimuat.
4. Build/install ulang untuk memasukkan seed/aset baru. Instalasi `-r` menyimpan
   database lama: perubahan seed sengaja tidak menimpa data setiap startup.
5. Test Lab → Reset sandbox → **Reset seluruh data ke seed** → konfirmasi. Reset menghapus
   akun latihan dan pesanan, lalu memuat data yang baru dikemas di APK.

Contoh item di dalam array masing-masing JSON:

```json
{"id":"store-01","name":"Toko Anda","description":"Deskripsi","logo":"assets/images/placeholder.png","city":"Bandung"}
```

```json
{"id":"category-01","name":"Kategori Anda","icon":"bag"}
```

```json
{
  "id":"product-01", "storeId":"store-01", "categoryId":"category-01",
  "store":{"id":"store-01","name":"Toko Anda"},
  "name":"Produk Anda", "description":"Deskripsi produk",
  "images":["assets/images/placeholder.png"], "price":89000, "stock":0,
  "variants":[
    {"id":"cream-m","attributes":{"warna":"Krem","ukuran":"M"},"price":89000,"stock":5}
  ]
}
```

```json
{"id":"voucher-01","code":"COBA10","type":"percent","value":10,"minimum":50000,"maximum":20000,"starts":"2026-01-01T00:00:00Z","ends":"2027-12-31T23:59:59Z"}
```

Produk tanpa varian memakai `variants: []` dan `stock`. Produk bervarian memakai
stok masing-masing varian; stok total dihitung, stok dasar diabaikan.
Ikon kategori: `bag`, `headphones`, `home`, `shirt`; lainnya memakai ikon rumah.
Gambar dapat berupa beberapa path untuk galeri. Katalog aktif berasal dari baris
DATA workbook: 8 produk, 20 varian, 3 toko, dan 24 foto produk. Contoh katalog awal
disimpan di `test/fixtures/demo_catalog.json` agar tes bisnis tetap konsisten
ketika katalog pengguna diganti. Aset merek Meongshop ada di `assets/images/`.
`Logo Full.png` dipakai di Beranda dan `Logo Black.png` dipakai di halaman Akun
serta menjadi sumber ikon launcher Android. Skrip opsional
`tool/generate_demo_art.py` memakai Pillow untuk menggambar ilustrasi demo dan
menghasilkan ulang ikon launcher.

Setiap produk demo sekarang juga memiliki objek `store` berisi `id`, `name`,
`description`, `logo`, dan `city`. Objek ini opsional: produk lama yang hanya
memiliki `storeId` tetap didukung. Saat seed dimuat, field `store` mengisi atau
menggantikan metadata toko terkait dari `stores.json`, kemudian disimpan sebagai
satu toko bersama untuk semua produknya. `store.id` harus sama dengan `storeId`.
Jika beberapa produk mendefinisikan toko yang sama, nilai field toko tersebut
harus konsisten; perbedaan ditolak dengan pesan error. Toko baru dapat ditulis
langsung di produk jika keempat field metadata tersebut lengkap.

Untuk mengimpor ulang Excel yang sudah diisi:

```powershell
python -m pip install --target .tools/spreadsheets openpyxl==3.1.5
python tool/import_catalog.py
python tool/import_catalog.py --write
```

Perintah pertama importer hanya memvalidasi; `--write` mengganti `products.json`
dan `stores.json` setelah seluruh isian lolos. Excel dibaca tanpa disimpan ulang;
baris CONTOH diabaikan. File foto harus ada di `assets/images` dengan nama/huruf
besar-kecil yang sama. Hasil validasi dan checksum workbook/foto dicatat di
`artifacts/catalog-import.json`. Setelah build/install ulang, gunakan reset Test
Lab untuk mengganti katalog pada instalasi lama. Reset menghapus data latihan.

## Aturan ongkir dan voucher

Ongkir dihitung **per toko**: kota sama Rp10.000, berbeda Rp18.000.
Ekspres menambah Rp12.000 per toko. Reguler 2–4 hari, ekspres 1 hari simulasi.

Voucher berlaku pada subtotal barang terpilih seluruh toko sebelum ongkir.
Tanggal mulai/berakhir inklusif; hanya satu kode aktif per checkout.
Ketuk voucher di daftar checkout untuk langsung menerapkannya. Voucher yang
belum memenuhi syarat tampil abu-abu dengan alasannya.
Kode yang ditolak menampilkan alasan di atas kolom Kode voucher. Checkout dapat
dilanjutkan dengan total yang berlaku saat itu.

| Kode seed | Aturan |
| --- | --- |
| `DEMO20` | Potongan Rp20.000; minimum Rp100.000 |
| `HEMAT10` | 10%; minimum Rp50.000; maksimum Rp30.000 |
| `ONGKIR` | Potongan ongkir; minimum Rp75.000; maksimum Rp25.000 |
| `VIPBOSS` | Khusus VIP; 20%; minimum Rp100.000; maksimum Rp100.000 |
| `LAMA` | Contoh kedaluwarsa; berakhir 2020 |

Konfigurasi tipe: `fixed`, `percent`, `shipping`; `maximum` dapat dihilangkan/null.
Setel `vipOnly` ke `true` untuk membatasi voucher ke akun VIP.
Waktu ISO 8601 sebaiknya UTC `Z`. Persentase dibulatkan ke bawah dengan integer.
Potongan barang maksimal subtotal, potongan ongkir maksimal ongkir; total tidak
negatif. Kode salah, minimum kurang, atau tanggal invalid menampilkan alasan.
Diskon multi toko dibagi proporsional terhadap subtotal (atau ongkir untuk voucher
ongkir); sisa pembulatan Rp1 dibagi deterministik sesuai urutan toko.

Contoh katalog aktif: dua Spizartel nomodel 3453 × Rp2.999.000, Depok → Jakarta
reguler, `DEMO20`: **Rp5.998.000 + Rp18.000 − Rp20.000 = Rp5.996.000**.

## Checkout, stok, pembayaran, pesanan

Checkout wajib login dan alamat valid. Harga/stok diperiksa ulang saat commit;
perubahan total meminta pemeriksaan ringkasan sebelum mencoba lagi. Tombol terkunci
selama proses. Request ID persisten yang sama mengembalikan pesanan yang sama,
termasuk ketika dipanggil paralel. Pembayaran ulang memakai ID pesanan lama.

Multi toko membuat pesanan per toko dengan `checkoutId` bersama. Nama produk/toko,
varian, harga, gambar, alamat, ongkir, diskon, dan catatan menjadi snapshot.
Perubahan katalog/alamat kemudian tidak mengubah riwayat.

Stok tersedia berkurang saat pesanan dibuat (reservasi). Gagal/pending tetap
menahan stok sampai dibayar/dibatalkan/expiry. Pembatalan atau expiry melepasnya
tepat sekali. Selesai mengonsumsi reservasi tanpa pengurangan kedua.
Beli lagi memeriksa stok/harga saat ini; satu item invalid membatalkan seluruh
operasi. Tidak ada stok dikurangi/dikembalikan ganda.

Checkout memilih Saldo secara bawaan. Akun Normal mulai dengan Rp10.000.000 dan
akun VIP dengan Rp100.000.000. Pembayaran mengurangi total setelah voucher dan
ongkir. Saldo kurang mencegah pesanan dibuat. Test Lab dapat mengatur saldo akun
aktif untuk menguji kondisi ini.

Transfer bank/e-wallet menawarkan hasil **berhasil, gagal, pending, kedaluwarsa**
di halaman pembayaran atau Test Lab. Pilihan dipakai sekali lalu kembali berhasil.
Gagal/pending dapat retry tanpa membuat order baru. Non-COD yang belum lunas
kedaluwarsa setelah 30 menit. Expiry diperiksa saat startup/resume, operasi,
setiap 15 detik ketika aktif, dan saat waktu lab berubah. Saat aplikasi ditutup,
expiry direkonsiliasi ketika dibuka; tidak ada service background Android.

Status pembayaran dan pemenuhan terpisah:

| Status | Transisi valid |
| --- | --- |
| Belum bayar | Dikemas setelah pembayaran berhasil, atau dibatalkan/expiry |
| Dikemas | Diproses atau Dikirim melalui Test Lab, atau dibatalkan |
| Diproses dalam pengiriman | Dikirim melalui Test Lab |
| Dikirim | Sampai melalui Test Lab, atau Selesai lewat konfirmasi diterima |
| Sampai | Selesai lewat konfirmasi diterima atau ajukan pengembalian dengan memilih alasan |
| Pengembalian diajukan | Pengembalian disetujui melalui Test Lab |
| Selesai, Dibatalkan, dan Pengembalian disetujui | Status akhir |

Pesanan COD langsung tampil sebagai Diproses di kelompok Dikirim. Pembayaran
COD dicatat lunas saat pesanan selesai.
Pembatalan setelah lunas menghasilkan refund simulasi. Setelah dikirim tidak
bisa dibatalkan. Ulasan hanya bagi item pesanan selesai: rating 1–5 dan komentar
wajib, satu ulasan per item pesanan. Produk sama dari pesanan berbeda boleh diulas.

Untuk pesanan yang dibayar dengan Saldo, pembatalan sebelum dikirim atau
persetujuan pengembalian mengembalikan total pesanan ke Saldo. Pengembalian yang
disetujui berlaku untuk total satu pesanan toko. Stok baru tersedia lagi jika
dikembalikan melalui pembatalan sebelum pengiriman atau diatur di Test Lab.

## Test Lab

Buka Test Lab dari navigasi bawah atau pintasan di detail pesanan. Konfigurasi aktif ditampilkan:

- Reset seluruh data dengan konfirmasi; reset sesi login saja tersedia terpisah.
- Delay tetap 0–5000 ms. Tidak ada hasil/delay acak.
- Error sekali pada `catalog`, `checkout`, `login`, `cart`, `address`,
  `payment`, `order`, `review`, `wishlist`, atau `profile`.
- Hasil pembayaran berikutnya, lalu kembali ke berhasil.
- Waktu simulasi ISO 8601 yang tetap; +31 menit; kembali ke waktu perangkat.
- Nonaktifkan animasi navigasi/transisi dan MediaQuery disableAnimations.
- Stok tersedia produk/varian. Reservasi lama tetap ada: pembatalannya menambahkan
  jumlah reservasi ke stok tersedia yang baru.
- Transisi pesanan akun aktif mengikuti aturan yang sama seperti alur normal.

Untuk menguji error katalog, aktifkan `catalog`, kembali ke Beranda, lalu tarik
halaman ke bawah. Halaman error menampilkan **Coba lagi**. Error telah
dikonsumsi sehingga retry bekerja. Error checkout menampilkan alasan dan tombol
coba lagi di form yang sama tanpa pesanan/stok berubah.

Reset seluruh data menghapus error, delay, waktu simulasi, hasil pembayaran,
akun/alamat/cart/wishlist/pesanan/ulasan dan mengembalikan animasi nonaktif.
Reset sesi hanya logout, mempertahankan data/config.

## Pengujian

Tes Flutter memeriksa aturan bisnis, penyimpanan SQLite, katalog, dan widget.
Suite Android di `test/appium/` menjalankan skenario Gherkin berbahasa Indonesia
dengan Cucumber.js dan Appium UiAutomator2.

### Tes Flutter

| Berkas | Cakupan |
| --- | --- |
| [commerce_test.dart](test/commerce_test.dart) | Harga, ongkir, voucher, stok, checkout, pembayaran, isolasi akun, dan persistensi SQLite |
| [catalog_seed_test.dart](test/catalog_seed_test.dart) | Konsistensi katalog aktif, nama aset, alamat demo, dan checkout lintas toko |
| [seed_stores_test.dart](test/seed_stores_test.dart) | Resolusi metadata toko dari seed produk dan toko |
| [layout_test.dart](test/layout_test.dart) | Galeri, login, katalog, alamat, checkout, aktivitas, dan Test Lab pada layar kecil |

Jalankan dari root `Meshop`. Gunakan perintah terakhir untuk menjalankan tes katalog saja.

```powershell
flutter pub get
flutter test --reporter expanded
flutter test test/catalog_seed_test.dart
```

### Appium Cucumber di Android

Cucumber membaca perilaku pengguna dari `test/appium/features/`. Step
definitions di `steps/` memanggil aksi dan pemeriksaan UI di `pages/`.
Locator memakai `resource-id` yang diekspor Flutter dari
`Semantics(identifier: ...)`. Fixture membaca produk, varian, toko, dan voucher
dari `assets/seed/` untuk memilih barang yang dapat dibeli dan menghitung total
checkout yang diharapkan.

| Skenario | Yang diperiksa |
| --- | --- |
| [Login](test/appium/features/login.feature) | Akun Normal dan VIP beserta saldo awal, akun terblokir, dan kata sandi salah |
| [Katalog](test/appium/features/catalog.feature) | Hasil pencarian, pemulihan hasil kosong, galeri, pilihan varian wajib, dan jumlah di keranjang |
| [Checkout](test/appium/features/checkout.feature) | Alamat, voucher, total, percobaan ulang pembayaran, penyelesaian pesanan, ulasan, dan riwayat setelah restart |
| [Test Lab](test/appium/features/test-lab.feature) | Gangguan katalog satu kali, pemulihan melalui **Coba lagi**, delay, dan reset |

Gunakan Flutter, Node.js 24 LTS, npm 10 atau lebih baru, JDK 17, Android SDK,
dan emulator Android aktif. Suite mereset data APK uji **Meongshop Appium**
(`id.meshop.meshop.appium`) sebelum setiap skenario. Jalankan satu proses tes
per emulator.

#### Terminal 1 · Jalankan server Appium

Mulai dari root `Meshop`. Sesuaikan lokasi Android SDK dan JDK dengan instalasi
di komputer Anda. Instalasi driver cukup sekali untuk direktori `APPIUM_HOME`.

```powershell
Set-Location .\test\appium
npm.cmd ci

$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot'
$env:APPIUM_HOME = Join-Path (Get-Location) '.appium'

npm.cmd run appium:setup
npm.cmd run appium:doctor
npm.cmd run appium
```

Server memakai `http://127.0.0.1:4725`. Biarkan terminal ini berjalan selama tes.

#### Terminal 2 · Pasang APK uji dan jalankan tes

Mulai dari root `Meshop` di terminal kedua. Pilih serial dari hasil
`adb devices -l`. Bangun ulang APK saat sumber aplikasi atau seed berubah.

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$adb = Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe'
& $adb devices -l
$env:ANDROID_SERIAL = 'emulator-5554'

$env:MESHOP_APPIUM_BUILD = 'true'
try {
    flutter build apk --debug --target-platform android-x64
    if ($LASTEXITCODE -ne 0) { throw 'Build APK Meongshop Appium gagal.' }

    & $adb -s $env:ANDROID_SERIAL install -r 'build/app/outputs/flutter-apk/app-debug.apk'
    if ($LASTEXITCODE -ne 0) { throw 'Instalasi APK Meongshop Appium gagal.' }
} finally {
    Remove-Item Env:MESHOP_APPIUM_BUILD
}
```

Gunakan `--target-platform android-arm64` untuk perangkat ARM64. Dari root
`Meshop`, masuk ke folder runner dan pilih perintah sesuai pengujian yang dibutuhkan.

```powershell
Set-Location .\test\appium
npm.cmd run test:dry              # Periksa Gherkin dan step definitions
npm.cmd run test:smoke            # Jalankan lima skenario utama
npm.cmd test                      # Jalankan semua skenario Appium
npm.cmd test -- --tags '@checkout'  # Jalankan skenario checkout
```

Laporan hasil tersimpan di `test/appium/reports/cucumber.html` dan
`test/appium/reports/cucumber.json`. Jika skenario gagal dan sesi perangkat
tersedia, laporan melampirkan screenshot dan XML tampilan.

## Verifikasi dan automation

Revisi **19 November 2026**: workbook pengguna sudah diimpor menjadi 8 produk,
20 varian, 3 toko, dan 24 foto. **32 tes Flutter dan 4 tes importer lulus**;
static analysis bersih; APK debug berhasil dibangun dan dipasang di emulator.
Isi JSON dan checksum seluruh foto di dalam APK sesuai sumber. Galeri portrait
memakai contain agar gambar terlihat utuh. Appium UiAutomator2 dengan katalog
ini lulus sampai checkout Rp5.996.000, retry pembayaran, pengiriman, ulasan,
persistensi setelah restart, error/retry katalog, dan reset Test Lab.
Laporan: `artifacts/catalog-verification.json`, `artifacts/catalog-import.json`,
dan `artifacts/catalog-appium/result.json`. Log: `artifacts/catalog-tests.log`,
`catalog-import-tests.log`, `catalog-analyze.log`, dan `catalog-build.log`.
Excel asli tidak ditulis ulang oleh importer; logo toko masih placeholder sesuai
isian workbook. Nama/ukuran/harga/deskripsi dipertahankan dari baris DATA.

Revisi **12 November 2026**: mendukung objek `store` langsung di JSON produk.
**28 tes lulus**, static analysis bersih, dan APK debug berhasil dibangun.
Log revisi ini: `artifacts/store-inline-tests.log`, `store-inline-analyze.log`,
dan `store-inline-build.log`. Appium belum dijalankan ulang untuk revisi ini;
hasil Appium dan checksum dalam laporan 11 November di bawah adalah historis.

```powershell
dart format lib --output none --set-exit-if-changed
flutter analyze
flutter build apk --debug
```

Verifikasi **11 November 2026**: static analysis bersih; **25 tes lulus**
(21 domain/repository dan 4 widget layar kecil); APK debug berhasil dibangun dan
dipasang di emulator. Tes SQLite disk menutup/membuka kembali database dan
memeriksa sesi, cart, alamat, wishlist, pesanan/reservasi, request ID, serta seed
tidak dimuat ulang. Checkout paralel, isolasi akun, voucher, stok dan transisi diuji.

Appium **UiAutomator2 8.7.3 / Appium 3.9.0** berhasil menjalankan alur login
(termasuk password salah), varian/kuantitas, cart, alamat, voucher invalid/valid,
checkout, pembayaran gagal/retry berhasil, kirim, selesai, ulasan, restart dengan
sesi/riwayat tetap ada. Semantics diuji pada hierarchy Android asli; input berupa
`android.widget.EditText`, bukan hanya Flutter Key.

Appium juga menguji konfigurasi delay Test Lab, error katalog sekali beserta
retry, dan reset dengan konfirmasi yang mengembalikan sesi/config ke seed.

Lihat [setup dan daftar locator](docs/automation.md), bukti XML/screenshot pada
`artifacts/appium/`, laporan `artifacts/appium/result.json`, log
`artifacts/flutter-test.log`, `flutter-analyze.log`, dan `build-debug.log`.

Batas verifikasi: satu emulator, belum perangkat fisik/berbagai versi Android.
E2E belanja memakai transfer satu toko; multi toko, COD, expiry, account isolation,
cancel, perubahan harga, dan checkout paralel diuji di domain/repository.
Belum audit TalkBack manual penuh. Manifest locator membedakan yang telah diamati
atau dipakai dari pola tambahan yang hanya diimplementasikan.

## Contoh skenario latihan

**Happy path:** login demo → cari Spizartel nomodel 3453 → Midnight Navy → jumlah 2 → tambah cart →
checkout → alamat fiktif Jakarta → `DEMO20` → transfer → buat pesanan → berhasil →
Test Lab: dikirim → diterima → ulasan → restart → riwayat/sesi tetap ada.

**Negative:** format email, password salah, akun diblokir, stok habis;
varian kosong; jumlah > stok; filter tanpa hasil; telepon/kode pos invalid;
checkout tanpa alamat; voucher minimum kurang/kedaluwarsa/kode salah; stok berubah;
double tap checkout; pembayaran gagal/pending/expired; cancel dua kali/setelah
dikirim; lompat diproses → selesai; ulasan sebelum selesai/dua kali; login akun
kedua dan cek isolasi; error sekali/retry; reset dan cek kondisi seed.
