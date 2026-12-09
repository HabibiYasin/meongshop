import { Given, Then, When } from '@cucumber/cucumber';

Given('pengguna berada di pengaturan mock Test Lab', async function () {
  await this.lab.openMockSettings();
});

When('pengguna mengatur delay {int} ms', async function (milliseconds) {
  await this.lab.setDelay(milliseconds);
});

When('pengguna mengatur delay {int} ms dan memicu satu gangguan katalog', async function (milliseconds) {
  await this.lab.setDelay(milliseconds);
  await this.lab.triggerCatalogError();
});

When('pengguna menyegarkan katalog', async function () {
  await this.lab.refreshCatalog();
});

When('pengguna mencoba memuat ulang katalog', async function () {
  await this.lab.retryCatalog();
});

When('pengguna mengonfirmasi reset data', async function () {
  await this.lab.resetData();
});

Then('katalog menampilkan tombol coba lagi', async function () {
  await this.lab.expectRetry();
});

Then('Test Lab menampilkan delay {int} ms', async function (milliseconds) {
  await this.lab.expectDelay(milliseconds);
});

Then('Test Lab menampilkan sesi tamu tanpa delay atau gangguan', async function () {
  await this.lab.expectDefaults();
});
