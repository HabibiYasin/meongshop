# meshop

Marketplace Android lokal untuk latihan manual testing dan Appium. Akun, produk,
toko, pengiriman, dan pembayaran adalah **simulasi**. Tidak ada backend, Firebase,
HTTP server, API eksternal, rekening sungguhan, atau transaksi nyata.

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

**Email demo:** `demo@meshop.test` — **password:** `Demo123!`.
Gunakan data fiktif. Registrasi membuat akun lokal dengan email unik, password
minimal 8 karakter berisi huruf dan angka, dan konfirmasi yang sama. Edit profil
mengubah nama tampilan. Password disimpan sebagai SHA-256 bersalt untuk sandbox.

Sesi, keranjang, alamat, wishlist, pesanan, ulasan, stok, dan konfigurasi lab
bertahan setelah restart. Keranjang/alamat/wishlist/pesanan terisolasi per akun.
Keranjang tamu terpisah; saat login/registrasi, opsi **Pindahkan keranjang tamu**
menawarkan penggabungan eksplisit dengan pemeriksaan stok. Jika stok tidak cukup,
kurangi barang tamu atau matikan pilihan itu. Logout mempertahankan data akun.

Fitur tersedia: navigasi Beranda/Kategori/Keranjang/Akun; katalog, pencarian,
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
test/                            Tes bisnis/repository/persistensi/layout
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
5. Akun → Test Lab → **Reset seluruh data ke seed** → konfirmasi. Reset menghapus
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
Gambar dapat berupa beberapa path untuk galeri. Dua toko/empat produk awal jelas
ditandai Demo. Ilustrasi dan logo Meshop dibuat lokal; script opsional
`tool/generate_demo_art.py` (Python + Pillow) menggambar ulang aset.
Pillow tidak diperlukan untuk menjalankan/build aplikasi.

Setiap produk demo sekarang juga memiliki objek `store` berisi `id`, `name`,
`description`, `logo`, dan `city`. Objek ini opsional: produk lama yang hanya
memiliki `storeId` tetap didukung. Saat seed dimuat, field `store` mengisi atau
menggantikan metadata toko terkait dari `stores.json`, kemudian disimpan sebagai
satu toko bersama untuk semua produknya. `store.id` harus sama dengan `storeId`.
Jika beberapa produk mendefinisikan toko yang sama, nilai field toko tersebut
harus konsisten; perbedaan ditolak dengan pesan error. Toko baru dapat ditulis
langsung di produk jika keempat field metadata tersebut lengkap.

## Aturan ongkir dan voucher

Ongkir dihitung **per toko**: kota sama Rp10.000, berbeda Rp18.000.
Ekspres menambah Rp12.000 per toko. Reguler 2–4 hari, ekspres 1 hari simulasi.

Voucher berlaku pada subtotal barang terpilih seluruh toko sebelum ongkir.
Tanggal mulai/berakhir inklusif; hanya satu kode aktif per checkout.

| Kode seed | Aturan |
| --- | --- |
| `DEMO20` | Potongan Rp20.000; minimum Rp100.000 |
| `HEMAT10` | 10%; minimum Rp50.000; maksimum Rp30.000 |
| `ONGKIR` | Potongan ongkir; minimum Rp75.000; maksimum Rp25.000 |
| `LAMA` | Contoh kedaluwarsa; berakhir 2020 |

Konfigurasi tipe: `fixed`, `percent`, `shipping`; `maximum` dapat dihilangkan/null.
Waktu ISO 8601 sebaiknya UTC `Z`. Persentase dibulatkan ke bawah dengan integer.
Potongan barang maksimal subtotal, potongan ongkir maksimal ongkir; total tidak
negatif. Kode salah, minimum kurang, atau tanggal invalid menampilkan alasan.
Diskon multi toko dibagi proporsional terhadap subtotal (atau ongkir untuk voucher
ongkir); sisa pembulatan Rp1 dibagi deterministik sesuai urutan toko.

Contoh: dua tas Pasir × Rp89.000, Bandung → Jakarta reguler, `DEMO20`:
**Rp178.000 + Rp18.000 − Rp20.000 = Rp176.000**.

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

Transfer bank/e-wallet menawarkan hasil **berhasil, gagal, pending, kedaluwarsa**
di halaman pembayaran atau Test Lab. Pilihan dipakai sekali lalu kembali berhasil.
Gagal/pending dapat retry tanpa membuat order baru. Non-COD yang belum lunas
kedaluwarsa setelah 30 menit. Expiry diperiksa saat startup/resume, operasi,
setiap 15 detik ketika aktif, dan saat waktu lab berubah. Saat aplikasi ditutup,
expiry direkonsiliasi ketika dibuka; tidak ada service background Android.

Status pembayaran dan pemenuhan terpisah:

| Status | Transisi valid |
| --- | --- |
| Belum bayar | Diproses lewat pembayaran berhasil, atau dibatalkan/expiry |
| Diproses | Dikirim melalui Test Lab, atau dibatalkan |
| Dikirim | Selesai lewat konfirmasi diterima/Test Lab |
| Selesai/Dibatalkan | Terminal; perpindahan lain ditolak |

COD langsung diproses dengan pembayaran belum dibayar; lunas saat selesai.
Pembatalan setelah lunas menghasilkan refund simulasi. Setelah dikirim tidak
bisa dibatalkan. Ulasan hanya bagi item pesanan selesai: rating 1–5 dan komentar
wajib, satu ulasan per item pesanan. Produk sama dari pesanan berbeda boleh diulas.

## Test Lab

Akun → Test Lab, atau pintasan dari pesanan diproses. Konfigurasi aktif ditampilkan:

- Reset seluruh data dengan konfirmasi; reset sesi login saja tersedia terpisah.
- Delay tetap 0–5000 ms. Tidak ada hasil/delay acak.
- Error sekali pada `catalog`, `checkout`, `login`, `register`, `cart`, `address`,
  `payment`, `order`, `review`, `wishlist`, atau `profile`.
- Hasil pembayaran berikutnya, lalu kembali ke berhasil.
- Waktu simulasi ISO 8601 yang tetap; +31 menit; kembali ke waktu perangkat.
- Nonaktifkan animasi navigasi/transisi dan MediaQuery disableAnimations.
- Stok tersedia produk/varian. Reservasi lama tetap ada: pembatalannya menambahkan
  jumlah reservasi ke stok tersedia yang baru.
- Transisi pesanan akun aktif mengikuti aturan yang sama seperti alur normal.

Untuk error katalog: aktifkan `catalog`, kembali Beranda, tekan ikon muat ulang
atau pull-to-refresh. Halaman error menampilkan **Coba lagi**; error telah
dikonsumsi sehingga retry bekerja. Error checkout menampilkan alasan dan tombol
coba lagi di form yang sama tanpa pesanan/stok berubah.

Reset seluruh data menghapus error, delay, waktu simulasi, hasil pembayaran,
akun/alamat/cart/wishlist/pesanan/ulasan dan mengembalikan animasi nonaktif.
Reset sesi hanya logout, mempertahankan data/config.

## Verifikasi dan automation

Revisi **12 November 2026**: mendukung objek `store` langsung di JSON produk.
**28 tes lulus**, static analysis bersih, dan APK debug berhasil dibangun.
Log revisi ini: `artifacts/store-inline-tests.log`, `store-inline-analyze.log`,
dan `store-inline-build.log`. Appium belum dijalankan ulang untuk revisi ini;
hasil Appium dan checksum dalam laporan 11 November di bawah adalah historis.

```powershell
dart format lib test --output none --set-exit-if-changed
flutter analyze
flutter test --reporter expanded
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

**Happy path:** login demo → cari Tas harian → Pasir → jumlah 2 → tambah cart →
checkout → alamat fiktif Jakarta → `DEMO20` → transfer → buat pesanan → berhasil →
Test Lab: dikirim → diterima → ulasan → restart → riwayat/sesi tetap ada.

**Negative:** format email/password/konfirmasi; email duplikat; stok habis;
varian kosong; jumlah > stok; filter tanpa hasil; telepon/kode pos invalid;
checkout tanpa alamat; voucher minimum kurang/kedaluwarsa/kode salah; stok berubah;
double tap checkout; pembayaran gagal/pending/expired; cancel dua kali/setelah
dikirim; lompat diproses → selesai; ulasan sebelum selesai/dua kali; login akun
kedua dan cek isolasi; error sekali/retry; reset dan cek kondisi seed.
