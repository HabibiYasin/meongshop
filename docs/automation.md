# Appium Android / UiAutomator2

Implementasi memakai `Semantics(identifier: ...)`, diekspor ke `resource-id`
Android. Label/hint pembaca layar tetap berbahasa Indonesia. Referensi:
[Flutter Semantics identifier](https://api.flutter.dev/flutter/semantics/SemanticsProperties/identifier.html).

Input login terverifikasi sebagai `android.widget.EditText`, dapat diisi native.
Sebagian tombol memiliki ID pada `android.view.View` pembungkus, dengan Button
berlabel manusia sebagai child. Klik berdasarkan batas view itu berhasil diuji;
jangan mensyaratkan semua locator memiliki class Button. Status/total biasanya
memakai content-desc, sedangkan input memakai text/hint.

Flutter menggunakan ID tanpa prefix package. Aktifkan setting UiAutomator2
`disableIdLocatorAutocompletion: true`. Referensi:
[setting driver resmi](https://github.com/appium/appium-uiautomator2-driver/blob/master/docs/reference/settings.md).
`accessibility id` mencari content-desc dan berbeda dari identifier ini.

## Setup smoke test

`automation/appium_smoke.py` menggunakan protokol W3C lewat standard library
Python; tidak memerlukan Python Client tambahan. Script **menghapus data Meshop**
dengan `pm clear` agar mulai dari seed; gunakan perangkat pengujian.

PowerShell, terminal pertama:

```powershell
npm install --prefix .tools/appium appium@3.9.0 --no-audit --no-fund
$env:APPIUM_HOME = Join-Path (Get-Location) '.tools/appium-home'
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
# Sesuaikan lokasi JDK Anda.
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot'
& '.tools/appium/node_modules/.bin/appium.cmd' driver install uiautomator2@8.7.3
& '.tools/appium/node_modules/.bin/appium.cmd' --address 127.0.0.1 --port 4725
```

Terminal kedua, emulator aktif dan APK sudah dipasang:

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:ANDROID_SERIAL = 'emulator-5554'
$env:APPIUM_SERVER = 'http://127.0.0.1:4725'
python automation/appium_smoke.py
```

Script memeriksa login invalid/valid, varian wajib, cart/alamat, voucher expired
dan valid, total Rp176.000, pembayaran gagal/retry, kirim/selesai/ulasan, restart,
Test Lab delay/error katalog sekali/retry, serta konfirmasi reset. Screenshot dan
XML native di `artifacts/appium/`; `result.json` ditulis hanya setelah semua
assertion berhasil. `located_ids.json` mencatat ID yang berhasil ditemukan;
`verified_locators.json` mencatat ID/class/label/text pada checkpoint XML.

Contoh jika memilih memakai Appium Python Client:

```python
driver.update_settings({'disableIdLocatorAutocompletion': True})
driver.find_element(AppiumBy.ID, 'login_email_input').send_keys('demo@meshop.test')
driver.find_element(AppiumBy.ID, 'login_password_input').send_keys('Demo123!')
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
| Navigasi | `nav_home`, `nav_categories`, `nav_cart`, `nav_account` |
| Akun | `account_login_button`, `account_orders_button`, `account_addresses_button`, `account_wishlist_button`, `account_edit_profile_button`, `account_logout_button`, `account_test_lab_button` |
| Login | `login_email_input`, `login_password_input`, `login_submit_button`, `login_error`, `login_toggle_register_button`, `login_import_guest_checkbox` |
| Registrasi/profil | `register_name_input`, `register_confirm_password_input`, `register_submit_button`, `profile_name_input`, `profile_save_button` |
| Katalog | `catalog_search_input`, `catalog_clear_search_button`, `catalog_refresh_button`, `catalog_retry_button`, `catalog_sort_input`, `catalog_filter_button`, `catalog_result_count`, `catalog_reset_filter_button` |
| Filter | `filter_category_input`, `filter_min_price_input`, `filter_max_price_input`, `filter_stock_switch`, `filter_apply_button` |
| Kategori | `category_{id}_button` (beranda), `category_{id}_card` (tab) |
| Produk | `product_{id}_card`, `product_{id}_price`, `product_{id}_stock`, `product_{id}_variant_{variantId}`, `product_{id}_quantity` |
| Aksi produk | `product_{id}_add_cart_button`, `_buy_now_button`, `_wishlist_button`, `_store_button`; `product_cart_button`, `product_gallery_previous`, `product_gallery_next` |
| Kuantitas | Setiap ID kuantitas punya suffix `_increase` dan `_decrease` untuk tombol |
| Toko/wishlist | `store_{id}_products_button`, `store_product_{id}_button`, `wishlist_{id}_item`, `wishlist_{id}_remove_button` |
| Keranjang | `cart_select_all_checkbox`, `cart_store_{storeId}_button`, `cart_{lineId}_selected_checkbox`, `cart_{lineId}_quantity`, `cart_{lineId}_remove_button`, `cart_selected_total`, `cart_checkout_button` |
| Alamat | `address_add_button`, `address_empty_add_button`, `address_recipient_input`, `address_phone_input`, `address_city_input`, `address_postal_input`, `address_detail_input`, `address_save_button` |
| Aksi alamat | `address_{id}_select_button`, `_edit_button`, `_primary_button`, `_delete_button`, `address_delete_confirm_button` |
| Checkout | `checkout_address_button`, `checkout_selected_address`, `checkout_{storeId}_note_input`, `checkout_shipping_input`, `checkout_payment_input`, `checkout_final_total`, `checkout_submit_button` |
| Voucher checkout | `checkout_voucher_input`, `checkout_apply_voucher_button`, `checkout_remove_voucher_button`, `checkout_list_vouchers_button`, `checkout_active_voucher` |
| Error checkout | `checkout_validation_error`, `checkout_submit_error` |
| Pembayaran | `payment_next_result_input`, `payment_result_{success/failed/pending/expired}_option`, `payment_method_{bank/wallet/cod}_option`, `order_{id}_pay_button` |
| Pesanan | `orders_refresh_button`, `orders_status_filter`, `order_{id}_card`, `order_{id}_refresh_button`, `order_{id}_fulfillment_status`, `order_{id}_payment_status` |
| Aksi pesanan | `order_{id}_cancel_button`, `_complete_button`, `_reorder_button`, `_lab_button`, `order_cancel_confirm_button` |
| Ulasan | `order_{orderId}_{lineId}_review_button`, `order_{orderId}_{lineId}_reviewed`, `review_rating_{1..5}_button`, `review_comment_input`, `review_submit_button` |
| Lab | `lab_active_config`, `lab_delay_input`, `lab_delay_save_button`, `lab_error_operation_input`, `lab_trigger_error_button`, `lab_clear_error_button`, `lab_payment_result_input` |
| Waktu/animasi | `lab_clock_input`, `lab_clock_save_button`, `lab_clock_advance_button`, `lab_clock_reset_button`, `lab_disable_animations_switch` |
| Stok lab | `lab_stock_product_input`, `lab_stock_variant_input`, `lab_stock_quantity_input`, `lab_stock_save_button` |
| Pesanan lab | `lab_order_input`, `lab_order_status_input`, `lab_order_transition_button` |
| Reset lab | `lab_reset_session_button`, `lab_reset_data_button`, `lab_reset_confirm_button` |
| Notifikasi | `app_notice` |

Tabel adalah seluruh pola implementasi, **bukan klaim setiap ID telah diuji di
perangkat**. Manifest hasil run menunjukkan yang benar-benar terlihat/dipakai.
Belum diuji pada perangkat fisik dan belum audit TalkBack menyeluruh.
