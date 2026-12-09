# Appium Android / UiAutomator2

Implementasi memakai `Semantics(identifier: ...)`, diekspor ke `resource-id`
Android. Label/hint pembaca layar tetap berbahasa Indonesia. Referensi:
[Flutter Semantics identifier](https://api.flutter.dev/flutter/semantics/SemanticsProperties/identifier.html).

Input login terverifikasi sebagai `android.widget.EditText`, dapat diisi native.
Smoke test memakai aksi editor `done` untuk menutup keyboard saat tampil. Ini
menjaga form tetap terbuka pada emulator yang diuji.
Sebagian tombol memiliki ID pada `android.view.View` pembungkus, dengan Button
berlabel manusia sebagai child. Klik berdasarkan batas view itu berhasil diuji;
jangan mensyaratkan semua locator memiliki class Button. Status/total biasanya
memakai content-desc, sedangkan input memakai text/hint.

Flutter menggunakan ID tanpa prefix package. Aktifkan setting UiAutomator2
`disableIdLocatorAutocompletion: true`. Referensi:
[setting driver resmi](https://github.com/appium/appium-uiautomator2-driver/blob/master/docs/reference/settings.md).
`accessibility id` mencari content-desc dan berbeda dari identifier ini.

Suite Gherkin dan Cucumber tersedia di `test/appium/`. Petunjuk instalasi dan eksekusi ada di [README Meongshop](../README.md#appium-cucumber-di-android).

## Setup smoke test

`automation/appium_smoke.py` menggunakan protokol W3C lewat standard library
Python. APK uji **Meongshop Appium** (`id.meshop.meshop.appium`) bisa dipasang berdampingan dengan APK
utama. Gunakan `--reset-data` untuk memulai smoke test dari seed bersih pada
paket yang dipilih di `APPIUM_PACKAGE`.

PowerShell, terminal pertama. Jalankan instalasi Appium dan driver sekali saat
menyiapkan workspace:

```powershell
npm install --prefix .tools/appium appium@3.9.0 --no-audit --no-fund
$env:APPIUM_HOME = Join-Path (Get-Location) '.tools/appium-home'
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
# Sesuaikan lokasi JDK Anda.
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot'
& '.tools/appium/node_modules/.bin/appium.cmd' driver install uiautomator2@8.7.3
& '.tools/appium/node_modules/.bin/appium.cmd' driver doctor uiautomator2
& '.tools/appium/node_modules/.bin/appium.cmd' --address 127.0.0.1 --port 4725
```

Terminal kedua, jalankan dari root proyek dengan emulator x86_64 aktif:

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:ANDROID_SERIAL = 'emulator-5554'
$env:APPIUM_SERVER = 'http://127.0.0.1:4725'
$env:APPIUM_PACKAGE = 'id.meshop.meshop.appium'
$env:MESHOP_APPIUM_BUILD = 'true'
try {
    flutter build apk --debug --target-platform android-x64
    if ($LASTEXITCODE -ne 0) { throw 'Build APK Appium gagal.' }
} finally {
    Remove-Item Env:MESHOP_APPIUM_BUILD
}
& "$env:ANDROID_HOME\platform-tools\adb.exe" -s $env:ANDROID_SERIAL install -r build/app/outputs/flutter-apk/app-debug.apk
if ($LASTEXITCODE -ne 0) { throw 'Instalasi APK Appium gagal.' }
python automation/appium_smoke.py --reset-data
```

Untuk APK utama pada emulator khusus pengujian, set `APPIUM_PACKAGE` menjadi
`id.meshop.meshop`. `--reset-data` akan menghapus data paket tersebut pada
emulator yang dipilih. Gunakan `adb devices` untuk memeriksa serial emulator.

Script memilih produk/varian tersedia dari seed aktif, lalu memeriksa login
Blocked, VIP, Normal, dan password salah, autofill akun uji, saldo awal, galeri,
varian wajib, cart/alamat, voucher kedaluwarsa dan valid, total berdasarkan
harga/ongkir/voucher seed, pembayaran gagal/retry, kirim/selesai/ulasan, hitungan
pengiriman di Aktivitas, restart,
Test Lab delay/error katalog sekali/retry, serta konfirmasi reset. Screenshot dan
XML native di `artifacts/appium/`; `result.json` ditulis hanya setelah semua
assertion berhasil. `located_ids.json` mencatat ID yang berhasil ditemukan;
`verified_locators.json` mencatat ID/class/label/text pada checkpoint XML.

Untuk menyimpan hasil pengujian katalog yang baru terpisah dari bukti lama:

```powershell
$env:APPIUM_OUTPUT = 'artifacts/catalog-appium'
python automation/appium_smoke.py --reset-data
```

Dengan workbook 19 November, produk uji adalah `hp` / `spnm-navy` dan total yang
diharapkan Rp5.996.000. Fixture unit test bisnis tetap memakai katalog demo lama;
`test/catalog_seed_test.dart` menguji seed pengguna yang benar-benar dikemas.

Contoh jika memilih memakai Appium Python Client:

```python
driver.update_settings({'disableIdLocatorAutocompletion': True})
driver.find_element(AppiumBy.ID, 'login_email_input').send_keys('normal@meshop.id')
driver.find_element(AppiumBy.ID, 'login_password_input').send_keys('pass1234')
driver.find_element(AppiumBy.ID, 'login_submit_button').click()
```

Alternatif: Android UIAutomator `new UiSelector().resourceId("login_email_input")`
atau XPath `//*[@resource-id='login_email_input']`. Client W3C yang disertakan
adalah client yang dijalankan saat verifikasi. Scroll ke elemen yang belum dibangun
ListView/SliverGrid; tunggu notifikasi `app_notice` hilang agar tidak menutupi aksi.

## Locator stabil

ID produk/varian/toko berasal dari seed. Alamat/pesanan menggunakan ID domain
yang dibuat saat operasi, bukan index daftar. Temukan ID tersebut dari hasil
checkout/hierarchy. Produk tanpa varian menggunakan `base` pada baris keranjang.
`{lineId}` = `{productId}_{variantId atau base}`.

| Area | Identifier / pola |
| --- | --- |
| Navigasi bawah | `nav_home`, `nav_activity`, `nav_test_lab`, `nav_account` |
| Aktivitas | `activity_orders_button`, `activity_orders_{unpaid/packing/shipping/completed}_button`, `activity_login_button` |
| Akun | `account_login_button`, `account_orders_button`, `account_addresses_button`, `account_wishlist_button`, `account_edit_profile_button`, `account_logout_button` |
| Login | `login_email_input`, `login_password_input`, `login_submit_button`, `login_error`, `login_import_guest_checkbox`, `login_demo-{user/blocked/vip}_button` |
| Profil | `profile_name_input`, `profile_save_button` |
| Katalog | `nav_cart` (Beranda), `catalog_search_input`, `catalog_clear_search_button`, `catalog_refresh_button` (katalog toko), `catalog_retry_button`, `catalog_sort_input`, `catalog_filter_button`, `catalog_result_count`, `catalog_reset_filter_button` |
| Filter | `filter_category_input`, `filter_min_price_input`, `filter_max_price_input`, `filter_stock_switch`, `filter_apply_button` |
| Kategori | `category_{id}_button` (beranda) |
| Produk | `product_{id}_card`, `product_{id}_price`, `product_{id}_stock` |
| Aksi produk | `product_{id}_add_cart_button`, `_buy_now_button`, `_wishlist_button`, `_store_button`; `product_cart_button`, `product_gallery_previous`, `product_gallery_next` |
| Panel varian dan jumlah | `product_{id}_variant_{variantId}`, `product_{id}_quantity`, `product_{id}_purchase_confirm_button`, `product_{id}_purchase_close_button`, `product_{id}_purchase_error` |
| Kuantitas | Setiap ID kuantitas punya suffix `_increase` dan `_decrease` untuk tombol |
| Toko/wishlist | `store_{id}_products_button`, `store_product_{id}_button`, `wishlist_{id}_item`, `wishlist_{id}_remove_button` |
| Keranjang | `cart_select_all_checkbox`, `cart_store_{storeId}_button`, `cart_{lineId}_selected_checkbox`, `cart_{lineId}_quantity`, `cart_{lineId}_remove_button`, `cart_selected_total`, `cart_checkout_button` |
| Alamat | `address_add_button`, `address_empty_add_button`, `address_recipient_input`, `address_phone_input`, `address_city_input`, `address_postal_input`, `address_detail_input`, `address_save_button` |
| Aksi alamat | `address_{id}_select_button`, `_edit_button`, `_primary_button`, `_delete_button`, `address_delete_confirm_button` |
| Checkout | `checkout_address_button`, `checkout_selected_address`, `checkout_{storeId}_note_input`, `checkout_shipping_input`, `checkout_payment_input`, `checkout_final_total`, `checkout_submit_button` |
| Voucher checkout | `checkout_voucher_input`, `checkout_apply_voucher_button`, `checkout_remove_voucher_button`, `checkout_list_vouchers_button`, `checkout_active_voucher` |
| Daftar voucher | `voucher_{code}_card` |
| Error checkout | `checkout_voucher_error`, `checkout_validation_error`, `checkout_submit_error` |
| Pembayaran | `payment_next_result_input`, `payment_result_{success/failed/pending/expired}_option`, `payment_method_{bank/wallet/cod}_option`, `order_{id}_pay_button` |
| Pesanan | `orders_refresh_button`, `orders_status_filter`, `order_{id}_card`, `order_{id}_refresh_button`, `order_{id}_fulfillment_status`, `order_{id}_payment_status` |
| Aksi pesanan | `order_{id}_cancel_button`, `_complete_button`, `_reorder_button`, `_lab_button`, `order_cancel_confirm_button` |
| Pengembalian | `order_{id}_return_button`, `return_reason_{damaged/missing}_option`, `return_submit_button`, `order_{id}_return_reason` |
| Saldo | `account_balance_amount`, `checkout_balance_amount`, `payment_method_balance_option`, `lab_balance_input`, `lab_balance_save_button` |
| Ulasan | `order_{orderId}_{lineId}_review_button`, `order_{orderId}_{lineId}_reviewed`, `review_rating_{1..5}_button`, `review_comment_input`, `review_submit_button` |
| Lab | `lab_active_config`, `lab_delay_input`, `lab_delay_save_button`, `lab_error_operation_input`, `lab_trigger_error_button`, `lab_clear_error_button`, `lab_payment_result_input` |
| Bagian Test Lab | `lab_order_section`, `lab_active_config_section`, `lab_mock_section`, `lab_payment_section`, `lab_clock_section`, `lab_stock_section`, `lab_reset_section` |
| Waktu/animasi | `lab_clock_input`, `lab_clock_save_button`, `lab_clock_advance_button`, `lab_clock_reset_button`, `lab_disable_animations_switch` |
| Stok lab | `lab_stock_product_input`, `lab_stock_variant_input`, `lab_stock_quantity_input`, `lab_stock_save_button` |
| Pesanan lab | `lab_order_input`, `lab_order_status_input`, `lab_order_transition_button` |
| Reset lab | `lab_reset_session_button`, `lab_reset_data_button`, `lab_reset_confirm_button` |
| Notifikasi | `app_notice` |

Tabel adalah seluruh pola implementasi, **bukan klaim setiap ID telah diuji di
perangkat**. Manifest hasil run menunjukkan yang benar-benar terlihat/dipakai.
Belum diuji pada perangkat fisik dan belum audit TalkBack menyeluruh.
