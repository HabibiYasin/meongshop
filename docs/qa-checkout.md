# Bukti QA Automation · Checkout dengan voucher

Skenario [`@checkout` dan `@smoke`](../test/appium/features/checkout.feature#L9)
memeriksa alamat baru, penolakan voucher kedaluwarsa, perhitungan total, dan
pembuatan pesanan transfer bank. Tes berjalan di Android Emulator 17 (API 37)
dengan Appium 3.9.0 dan UiAutomator2 8.7.3. APK **Meongshop Appium** dibangun
dari [commit `cb4b220`](https://github.com/HabibiYasin/meongshop/commit/cb4b2204917416a95ca81a82370404583c97f23f).

## Hasil

**1 skenario lulus.** [Laporan JSON Cucumber](../artifacts/qa-checkout/cucumber.json)
mencatat hasil tiap langkah.

| Pemeriksaan | Hasil pada aplikasi |
| --- | --- |
| Pilih alamat baru | Checkout menampilkan penerima baru di Jakarta |
| Terapkan `LAMA` | Pesan **Voucher sudah kedaluwarsa.** muncul |
| Pilih `DEMO20` | Voucher aktif dan potongan Rp20.000 tampil |
| Hitung total | Rp5.998.000 untuk dua unit Midnight Navy + ongkir Rp18.000 − diskon Rp20.000 = **Rp5.996.000** |
| Buat pesanan transfer bank | Detail pesanan menampilkan status **Belum bayar** |

Step definition checkout memanggil page object yang memeriksa `checkout_final_total`
melalui `resource-id` Android. Nilai yang diharapkan dihitung dari
[fixture katalog](../test/appium/fixtures/catalog.mjs) dan dibandingkan dengan total
yang ditampilkan aplikasi. Lihat [step definitions](../test/appium/steps/checkout.steps.mjs)
dan [page object checkout](../test/appium/pages/checkout.mjs).

Tangkapan layar diambil setelah pemeriksaan total lulus, sebelum tes memilih
metode transfer bank.

<img src="../artifacts/qa-checkout/checkout-total.png" alt="Checkout dengan voucher DEMO20 dan total pembayaran Rp5.996.000" width="320">

## Jalankan ulang

Setelah [server Appium dan APK uji siap](../README.md#appium-cucumber-di-android),
jalankan dari root repo.

```powershell
Set-Location .\test\appium
npm.cmd test -- --tags '@checkout and @smoke'
```

Laporan eksekusi baru tersedia di `test/appium/reports/cucumber.html` dan
`test/appium/reports/cucumber.json`.
