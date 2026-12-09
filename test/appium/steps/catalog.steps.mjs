import { Given, Then, When } from '@cucumber/cucumber';

Given('pengguna membuka produk demo', async function () {
  await this.catalog.openProduct();
});

When('pengguna mencari nama produk dari katalog demo', async function () {
  await this.catalog.searchForProduct();
});

When('pengguna mencari {string}', async function (query) {
  await this.catalog.search(query);
});

When('pengguna menghapus kata pencarian', async function () {
  await this.catalog.clearSearch();
});

When('pengguna membuka foto berikutnya', async function () {
  await this.catalog.nextPhoto();
});

When('pengguna membuka foto sebelumnya', async function () {
  await this.catalog.previousPhoto();
});

When('pengguna mencoba menambahkan produk tanpa memilih varian', async function () {
  await this.catalog.openPurchase();
  await this.catalog.confirmPurchase();
});

When('pengguna memilih varian yang tersedia dan menambahkan {int} unit', async function (quantity) {
  await this.catalog.addAvailableUnits(quantity);
});

When('pengguna membuka keranjang dari detail produk', async function () {
  await this.catalog.openCart();
});

Then('hasil pencarian hanya memuat produk demo', async function () {
  await this.catalog.expectMatchingProduct();
});

Then('produk demo muncul di hasil pencarian', async function () {
  await this.catalog.expectProduct();
});

Then('katalog menampilkan {string}', async function (message) {
  await this.android.expectText(message, { exact: true });
});

Then('galeri menampilkan foto ke-{int}', async function (photo) {
  await this.catalog.expectPhoto(photo);
});

Then('muncul pesan {string}', async function (message) {
  await this.catalog.expectVariantError(message);
});

Then('keranjang memuat {int} unit varian yang dipilih', async function (quantity) {
  await this.catalog.expectCartQuantity(quantity);
});
