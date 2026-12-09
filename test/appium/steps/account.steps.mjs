import { Given, Then, When } from '@cucumber/cucumber';

Given('pengguna berada di layar login', async function () {
  await this.account.openLogin();
});

Given('pengguna sudah masuk dengan akun demo {string}', async function (account) {
  await this.account.openLogin();
  await this.account.loginDemo(account);
  await this.account.expectSignedIn();
});

When('pengguna masuk dengan akun demo {string}', async function (account) {
  await this.account.loginDemo(account);
});

When('pengguna mencoba masuk sebagai {string} dengan kata sandi {string}', async function (email, password) {
  await this.account.loginWithPassword(email, password);
});

Then('halaman Akun menampilkan {string}', async function (name) {
  await this.account.expectSignedIn();
  await this.android.expectText(name);
});

Then('saldo awal yang ditampilkan adalah {string}', async function (balance) {
  await this.account.expectBalance(balance);
});

Then('login ditolak dengan pesan {string}', async function (message) {
  await this.account.expectLoginError(message);
});

Then('halaman Akun menyediakan tombol masuk', async function () {
  await this.account.expectGuest();
});
