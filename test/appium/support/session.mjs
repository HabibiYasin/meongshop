import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import WebDriver from 'webdriver';
import { config } from './config.mjs';

const exec = promisify(execFile);

async function adb(...args) {
  try {
    const { stdout } = await exec(config.adb, ['-s', config.serial, ...args], { timeout: 20_000 });
    return stdout.trim();
  } catch (error) {
    throw new Error(`Perintah ADB gagal untuk ${config.serial}: ${args.join(' ')}. ${error.stderr?.trim() || error.message}`, { cause: error });
  }
}

export async function verifyEnvironment() {
  try {
    const result = await fetch(new URL('status', config.serverUrl), { signal: AbortSignal.timeout(5_000) });
    if (!result.ok || !(await result.json()).value?.ready) {
      throw new Error(`Status HTTP ${result.status}, server belum siap.`);
    }
  } catch (error) {
    throw new Error(`Appium tidak siap di ${config.serverUrl.href}. Jalankan npm run appium.`, { cause: error });
  }

  const state = await adb('get-state');
  if (state !== 'device') throw new Error(`${config.serial} belum siap: ${state}`);

  const apk = await adb('shell', 'pm', 'path', config.appPackage);
  if (!apk.startsWith('package:')) {
    throw new Error(`Pasang APK ${config.appPackage} di ${config.serial} terlebih dahulu.`);
  }
}

export async function resetTestApp() {
  const result = await adb('shell', 'pm', 'clear', config.appPackage);
  if (result !== 'Success') throw new Error(`Reset data APK pengujian gagal: ${result}`);
}

export function openSession() {
  const { serverUrl, serial, appPackage, appActivity } = config;
  return WebDriver.newSession({
    protocol: serverUrl.protocol === 'https:' ? 'https' : 'http',
    hostname: serverUrl.hostname,
    port: Number(serverUrl.port || (serverUrl.protocol === 'https:' ? 443 : 80)),
    path: serverUrl.pathname,
    logLevel: 'error',
    connectionRetryCount: 0,
    connectionRetryTimeout: 60_000,
    capabilities: {
      platformName: 'Android',
      'appium:automationName': 'UiAutomator2',
      'appium:udid': serial,
      'appium:appPackage': appPackage,
      'appium:appActivity': appActivity,
      'appium:noReset': true,
      'appium:newCommandTimeout': 180,
      'appium:disableWindowAnimation': true,
      'appium:settings[disableIdLocatorAutocompletion]': true,
      'appium:settings[waitForIdleTimeout]': 300,
    },
  });
}
