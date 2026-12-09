# language: id
@checkout
Fitur: Checkout dan penyelesaian pesanan

  Dasar:
    Dengan pengguna sudah masuk dengan akun demo "normal"

  @smoke
  Skenario: Checkout menghitung total berdasarkan alamat baru dan voucher valid
    Dengan pengguna membuka checkout untuk 2 unit produk demo
    Ketika pengguna menambahkan dan memilih alamat pengiriman baru
    Maka checkout menampilkan nama penerima baru
    Ketika pengguna menerapkan voucher "LAMA"
    Maka voucher ditolak dengan pesan "Voucher sudah kedaluwarsa."
    Ketika pengguna memilih voucher "DEMO20" dari daftar
    Maka checkout menampilkan voucher aktif "DEMO20"
    Dan total pembayaran sesuai harga, ongkir, dan diskon
    Ketika pengguna membuat pesanan dengan metode transfer bank
    Maka status pesanan adalah "Belum bayar"

  Skenario: Pembayaran yang gagal dapat dicoba kembali
    Dengan pengguna memiliki pesanan transfer bank yang belum dibayar
    Ketika pengguna mensimulasikan pembayaran gagal
    Maka status pembayaran adalah "Pembayaran gagal"
    Dan status pesanan adalah "Belum bayar"
    Ketika pengguna membayar kembali
    Maka status pembayaran adalah "Lunas (simulasi)"
    Dan status pesanan adalah "Dikemas"

  Skenario: Pesanan yang selesai dapat diulas dan tetap ada setelah aplikasi dibuka ulang
    Dengan pengguna memiliki pesanan transfer bank yang belum dibayar
    Ketika pengguna membayar pesanan
    Dan pengguna mensimulasikan pengiriman melalui Test Lab
    Dan pengguna menyelesaikan pesanan
    Maka status pesanan adalah "Selesai"
    Ketika pengguna mengirim ulasan untuk produk yang dibeli
    Maka ulasan muncul di detail pesanan
    Ketika pengguna membuka ulang aplikasi dan melihat daftar pesanan selesai
    Maka pesanan yang sama tetap tampil dengan status "Selesai"
