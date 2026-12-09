import { Given, Then, When } from '@cucumber/cucumber';

Given('pengguna membuka checkout untuk {int} unit produk demo', async function (quantity) {
  await this.catalog.openCheckout(quantity);
});

Given('pengguna memiliki pesanan transfer bank yang belum dibayar', async function () {
  await this.catalog.openCheckout(1);
  await this.checkout.createBankOrder();
  await this.checkout.expectOrderStatus('Belum bayar');
});

When('pengguna menambahkan dan memilih alamat pengiriman baru', async function () {
  await this.checkout.addAndSelectAddress();
});

When('pengguna menerapkan voucher {string}', async function (code) {
  await this.checkout.applyVoucher(code);
});

When('pengguna memilih voucher {string} dari daftar', async function (code) {
  await this.checkout.selectVoucher(code);
});

When('pengguna membuat pesanan dengan metode transfer bank', async function () {
  await this.checkout.createBankOrder();
});

When('pengguna mensimulasikan pembayaran gagal', async function () {
  await this.checkout.payWithFailure();
});

When('pengguna membayar pesanan', async function () {
  await this.checkout.pay();
});

When('pengguna membayar kembali', async function () {
  await this.checkout.pay();
});

When('pengguna mensimulasikan pengiriman melalui Test Lab', async function () {
  await this.checkout.simulateDelivery();
});

When('pengguna menyelesaikan pesanan', async function () {
  await this.checkout.completeOrder();
});

When('pengguna mengirim ulasan untuk produk yang dibeli', async function () {
  await this.checkout.submitReview();
});

When('pengguna membuka ulang aplikasi dan melihat daftar pesanan selesai', async function () {
  await this.checkout.reopenCompletedOrders();
});

Then('checkout menampilkan nama penerima baru', async function () {
  await this.checkout.expectNewAddress();
});

Then('voucher ditolak dengan pesan {string}', async function (message) {
  await this.checkout.expectVoucherError(message);
});

Then('checkout menampilkan voucher aktif {string}', async function (code) {
  await this.checkout.expectActiveVoucher(code);
});

Then('total pembayaran sesuai harga, ongkir, dan diskon', async function () {
  await this.checkout.expectTotal();
});

Then('status pesanan adalah {string}', async function (status) {
  await this.checkout.expectOrderStatus(status);
});

Then('status pembayaran adalah {string}', async function (status) {
  await this.checkout.expectPaymentStatus(status);
});

Then('ulasan muncul di detail pesanan', async function () {
  await this.checkout.expectSavedReview();
});

Then('pesanan yang sama tetap tampil dengan status {string}', async function (status) {
  await this.checkout.expectOrderInHistory(status);
});
