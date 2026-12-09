# language: id
@katalog
Fitur: Pencarian dan pemilihan produk

  @smoke
  Skenario: Produk dapat ditemukan berdasarkan nama
    Ketika pengguna mencari nama produk dari katalog demo
    Maka hasil pencarian hanya memuat produk demo

  Skenario: Katalog pulih setelah pencarian kosong dihapus
    Ketika pengguna mencari "meshop-bdd-tidak-ada-99999"
    Maka katalog menampilkan "Belum ada yang cocok"
    Ketika pengguna menghapus kata pencarian
    Maka produk demo muncul di hasil pencarian

  Skenario: Foto produk dapat dilihat bergantian
    Dengan pengguna membuka produk demo
    Ketika pengguna membuka foto berikutnya
    Maka galeri menampilkan foto ke-2
    Ketika pengguna membuka foto sebelumnya
    Maka galeri menampilkan foto ke-1

  @smoke
  Skenario: Varian wajib dipilih sebelum barang masuk keranjang
    Dengan pengguna membuka produk demo
    Ketika pengguna mencoba menambahkan produk tanpa memilih varian
    Maka muncul pesan "Pilih varian produk terlebih dahulu."
    Ketika pengguna memilih varian yang tersedia dan menambahkan 2 unit
    Dan pengguna membuka keranjang dari detail produk
    Maka keranjang memuat 2 unit varian yang dipilih
