# Mengisi template Produk dan Toko

Gunakan `Template_Produk_Toko_Meshop.xlsx`, yang memiliki tepat dua sheet:

- **Toko**: satu baris per toko. Isi ID toko, nama, deskripsi, logo (opsional), kota.
- **Produk**: satu baris per produk tanpa varian, atau satu baris per varian.
  Isi ID produk, ID toko, nama, deskripsi, kategori, foto (opsional), harga dan stok.
  Kolom ID varian/warna/ukuran digunakan untuk produk bervarian.

Isi baris berlabel **DATA**. Baris **CONTOH** hanya panduan dan akan diabaikan saat
konversi. Baris tanpa ID juga diabaikan. Jangan mengubah nama kolom. Boleh menambah
baris; pastikan jenis barisnya DATA. Catatan pada header menjelaskan setiap kolom.

1. Isi sheet **Toko** terlebih dahulu. ID seperti `toko-001` harus unik dan stabil.
2. Di sheet **Produk**, gunakan ID toko yang sama. Metadata toko akan diambil dari
   sheet Toko, dimasukkan ke `stores.json`, dan disertakan pada `store` di produk.
3. Harga ditulis angka bulat, misalnya `150000`, tanpa Rp/titik. Stok angka bulat
   0 atau lebih; 0 berarti habis. Tampilan Rupiah Excel hanya format sel.
4. Pilih kategori dari dropdown: Keseharian → `daily`, Elektronik → `tech`, Rumah
   → `home`, Gaya → `style`. Jika perlu kategori lain, sertakan permintaannya.
5. Tanpa varian: satu baris, kosongkan ID varian/warna/ukuran.
6. Dengan varian: ulangi ID, toko, nama, deskripsi, kategori, dan daftar foto produk
   pada setiap baris. ID varian harus unik dalam produk dan memiliki warna/ukuran.
   Isi harga/stok **masing-masing varian**, tanpa baris stok/harga total tambahan.
   Saat konversi, harga dasar diambil dari varian termurah dan stok mengikuti varian.
7. Foto/logo diisi **nama file**, misalnya `sepatu.jpg`. Beberapa foto ditulis
   `sepatu.jpg | sepatu-samping.jpg`. Kirim foto asli terpisah atau dalam ZIP dengan
   nama yang sama. Tidak perlu menyisipkan gambar ke sel atau memakai URL internet.
   Jika belum ada gambar, kolom boleh kosong untuk memakai placeholder lokal.
8. Simpan dan kirim workbook beserta file foto/ZIP kembali di chat. Saya akan
   memeriksa relasi/ID/data, mengubahnya menjadi JSON, dan menyiapkan aset lokal.

Template dapat diedit di Excel. Jika memakai Google Sheets, impor workbook lalu
ekspor kembali sebagai `.xlsx` untuk dikirim. Tidak ada makro atau koneksi data.
