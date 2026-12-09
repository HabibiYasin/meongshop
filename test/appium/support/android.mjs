import { setTimeout as pause } from 'node:timers/promises';

import { ELEMENT_KEY } from 'webdriver';

function literal(value) {
  if (!value.includes("'")) return `'${value}'`;
  if (!value.includes('"')) return `"${value}"`;
  return `concat('${value.split("'").join(`', "'", '`)}')`;
}

async function waitFor(read, message, timeout = 12_000) {
  const deadline = Date.now() + timeout;
  do {
    const value = await read();
    if (value) return value;
    if (Date.now() < deadline) await pause(200);
  } while (Date.now() < deadline);
  throw new Error(message);
}

async function retryStale(action) {
  for (let attempt = 1; ; attempt++) {
    try {
      return await action();
    } catch (error) {
      if (attempt === 4 || error.name !== 'stale element reference') throw error;
      await pause(200);
    }
  }
}

export class Android {
  constructor(driver) {
    this.driver = driver;
  }

  mobile(command, args = {}) {
    return this.driver.executeScript(`mobile: ${command}`, [args]);
  }

  async find(using, value) {
    const [element] = await this.driver.findElements(using, value);
    return element?.[ELEMENT_KEY];
  }

  async element(id, { scroll } = {}) {
    const find = () => this.find('id', id);
    if (scroll) {
      for (let gesture = 0; gesture < 12; gesture++) {
        const found = await find();
        if (found) return found;
        if (!(await this.scroll(scroll))) break;
      }
    }
    return waitFor(find, `Elemen tidak ditemukan: ${id}`);
  }

  async click(id, options) {
    await this.waitForNotice();
    await retryStale(async () => this.driver.elementClick(await this.element(id, options)));
  }

  async type(id, value) {
    await this.click(id);
    await retryStale(async () => this.driver.elementClear(await this.element(id)));
    await retryStale(async () => this.driver.elementSendKeys(await this.element(id), String(value)));
  }

  async choose(id, option, options) {
    await this.click(id, options);
    await this.click(option);
  }

  hideKeyboard() {
    return this.driver.hideKeyboard();
  }

  async waitForNotice() {
    await waitFor(async () => !(await this.find('id', 'app_notice')), 'Notifikasi app_notice masih muncul.');
  }

  async expectText(text, { within, exact = false } = {}) {
    const scope = within ? `//*[@resource-id=${literal(within)}]/descendant-or-self::*` : '//*';
    const expected = literal(String(text));
    const matches = exact
      ? `@text=${expected} or @content-desc=${expected}`
      : `contains(@text,${expected}) or contains(@content-desc,${expected})`;
    await waitFor(
      () => this.find('xpath', `${scope}[${matches}]`),
      `Teks "${text}" tidak ditemukan${within ? ` pada ${within}` : ''}.`,
    );
  }

  async generatedId(prefix, suffix, exclude) {
    const match = `starts-with(@resource-id,${literal(prefix)}) and ends-with(@resource-id,${literal(suffix)})`;
    const except = exclude ? ` and @resource-id!=${literal(exclude)}` : '';
    const element = await waitFor(
      () => this.find('xpath', `//*[${match}${except}]`),
      `ID dinamis tidak ditemukan: ${prefix}*${suffix}`,
    );
    return this.driver.getElementAttribute(element, 'resource-id');
  }

  async gesture(command, direction) {
    const { width, height } = await this.driver.getWindowRect();
    return this.mobile(command, {
      left: Math.round(width * 0.08),
      top: Math.round(height * 0.20),
      width: Math.round(width * 0.84),
      height: Math.round(height * 0.55),
      percent: 0.72,
      direction,
    });
  }

  scroll(direction) {
    return this.gesture('scrollGesture', direction);
  }

  async toTop() {
    for (let gesture = 0; gesture < 12; gesture++) {
      if (!(await this.scroll('up'))) return;
    }
  }

  refresh() {
    return this.gesture('swipeGesture', 'down');
  }

  back() {
    return this.driver.back();
  }
}
