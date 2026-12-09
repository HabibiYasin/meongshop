import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const androidHome = process.env.ANDROID_HOME || process.env.ANDROID_SDK_ROOT
  || (process.env.LOCALAPPDATA && join(process.env.LOCALAPPDATA, 'Android', 'Sdk'));
const adbName = process.platform === 'win32' ? 'adb.exe' : 'adb';
const serverUrl = new URL(process.env.APPIUM_SERVER || 'http://127.0.0.1:4725');
serverUrl.pathname = serverUrl.pathname.replace(/\/*$/, '/');

export const config = {
  serverUrl,
  serial: process.env.ANDROID_SERIAL || 'emulator-5554',
  adb: androidHome ? join(androidHome, 'platform-tools', adbName) : adbName,
  appPackage: 'id.meshop.meshop.appium',
  appActivity: 'id.meshop.meshop.MainActivity',
  source: process.env.MESHOP_SOURCE || fileURLToPath(new URL('../../../', import.meta.url)),
};
