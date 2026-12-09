# language: id
@test-lab
Fitur: Simulasi gangguan dan reset data uji

  Skenario: Katalog dapat dimuat ulang setelah gangguan satu kali
    Dengan pengguna berada di pengaturan mock Test Lab
    Ketika pengguna mengatur delay 100 ms dan memicu satu gangguan katalog
    Dan pengguna menyegarkan katalog
    Maka katalog menampilkan tombol coba lagi
    Ketika pengguna mencoba memuat ulang katalog
    Maka produk demo muncul di hasil pencarian

  Skenario: Konfirmasi reset mengembalikan sesi dan pengaturan awal
    Dengan pengguna sudah masuk dengan akun demo "normal"
    Dan pengguna berada di pengaturan mock Test Lab
    Ketika pengguna mengatur delay 100 ms
    Maka Test Lab menampilkan delay 100 ms
    Ketika pengguna mengonfirmasi reset data
    Maka Test Lab menampilkan sesi tamu tanpa delay atau gangguan
    Dan halaman Akun menyediakan tombol masuk
