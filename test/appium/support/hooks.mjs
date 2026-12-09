import { After, Before, BeforeAll, Status, setDefaultTimeout } from '@cucumber/cucumber';
import { mkdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { loadCatalogFixture } from '../fixtures/catalog.mjs';
import { AccountPage } from '../pages/account.mjs';
import { CatalogPage } from '../pages/catalog.mjs';
import { CheckoutPage } from '../pages/checkout.mjs';
import { TestLabPage } from '../pages/test-lab.mjs';
import { Android } from './android.mjs';
import { openSession, resetTestApp, verifyEnvironment } from './session.mjs';

setDefaultTimeout(90_000);

let fixture;

BeforeAll(async () => {
  await verifyEnvironment();
  fixture = await loadCatalogFixture();
});

Before(async function () {
  await resetTestApp();
  this.driver = await openSession();
  this.android = new Android(this.driver);
  this.account = new AccountPage(this.android);
  this.catalog = new CatalogPage(this.android, fixture);
  this.checkout = new CheckoutPage(this.android, fixture);
  this.lab = new TestLabPage(this.android);
  await this.android.element('catalog_result_count');
});

After({ timeout: 180_000 }, async function ({ result, testCaseStartedId }) {
  if (!this.driver) return;

  try {
    if (result?.status === Status.PASSED) return;
    const directory = 'reports/failures';
    await mkdir(directory, { recursive: true });

    const captures = [
      { extension: 'png', mime: 'image/png', read: async () => Buffer.from(await this.driver.takeScreenshot(), 'base64') },
      { extension: 'xml', mime: 'application/xml', read: async () => Buffer.from(await this.driver.getPageSource(), 'utf8') },
    ];
    for (const { extension, mime, read } of captures) {
      try {
        const data = await read();
        const filename = `${testCaseStartedId}.${extension}`;
        await writeFile(join(directory, filename), data);
        await this.attach(data, { mediaType: mime, fileName: filename });
      } catch (error) {
        await this.attach(`Lampiran ${extension} gagal: ${error.message}`, 'text/plain');
      }
    }
  } finally {
    await this.driver.deleteSession();
  }
});
