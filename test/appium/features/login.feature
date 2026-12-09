# language: id
@akun
Fitur: Login akun demo
  Pengguna dapat masuk sesuai status akunnya.

  Dasar:
    Dengan pengguna berada di layar login

  @smoke
  Skenario konsep: Akun aktif melihat saldo awalnya
    Ketika pengguna masuk dengan akun demo "<akun>"
    Maka halaman Akun menampilkan "<nama>"
    Dan saldo awal yang ditampilkan adalah "<saldo>"

    Contoh:
      | akun   | nama            | saldo         |
      | normal | Pengguna Normal | Rp10.000.000  |
      | vip    | Pengguna VIP    | Rp100.000.000 |

  Skenario: Akun terblokir ditolak
    Ketika pengguna masuk dengan akun demo "terblokir"
    Maka login ditolak dengan pesan "Akun ini diblokir."

  Skenario: Kata sandi yang salah ditolak
    Ketika pengguna mencoba masuk sebagai "normal@meshop.id" dengan kata sandi "salah"
    Maka login ditolak dengan pesan "Email atau password salah."
