"""Native UiAutomator2 E2E using the W3C protocol (Python standard library only).

Start Appium on 4725, install the debug APK, then run this file. This intentionally
resets Meshop via Android pm clear before creating a session. Use a test device.
All primary locators are Semantics resource IDs, not text or Flutter Keys.
"""
import base64
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time
import urllib.request
import urllib.error
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'artifacts' / 'appium'
OUT.mkdir(parents=True, exist_ok=True)
SERVER = os.environ.get('APPIUM_SERVER', 'http://127.0.0.1:4725')
PACKAGE = 'id.meshop.meshop'
ELEMENT = 'element-6066-11e4-a52e-4f735466cecf'


class Client:
    def __init__(self):
        self.sid = None
        self.seen = {}
        self.located = set()

    def request(self, method, route, data=None, session=True):
        url = SERVER + (f'/session/{self.sid}' if session else '') + route
        req = urllib.request.Request(url, data=None if data is None else json.dumps(data).encode(), method=method, headers={'Content-Type': 'application/json'})
        try:
            with urllib.request.urlopen(req, timeout=90) as response:
                value = json.load(response)['value']
        except urllib.error.HTTPError as error:
            raise RuntimeError(error.read().decode()) from error
        if isinstance(value, dict) and 'error' in value:
            raise RuntimeError(value)
        return value

    def start(self):
        value = self.request('POST', '/session', {'capabilities': {'alwaysMatch': {
            'platformName': 'Android', 'appium:automationName': 'UiAutomator2',
            'appium:udid': os.environ.get('ANDROID_SERIAL', 'emulator-5554'),
            'appium:appPackage': PACKAGE, 'appium:appActivity': '.MainActivity',
            'appium:noReset': True, 'appium:newCommandTimeout': 180,
            'appium:disableWindowAnimation': True,
        }}}, session=False)
        self.sid = value['sessionId']
        self.request('POST', '/appium/settings', {'settings': {'disableIdLocatorAutocompletion': True, 'waitForIdleTimeout': 300}})

    def scroll(self, direction='down'):
        r = self.request('GET', '/window/rect')
        self.request('POST', '/execute/sync', {'script': 'mobile: scrollGesture', 'args': [{
            'left': int(r['width'] * .08), 'top': int(r['height'] * .2),
            'width': int(r['width'] * .84), 'height': int(r['height'] * .55),
            'direction': direction, 'percent': .7,
        }]})

    def find(self, identifier, scroll=False, attempts=12):
        for attempt in range(attempts):
            try:
                el = self.request('POST', '/element', {'using': 'id', 'value': identifier})[ELEMENT]
                self.located.add(identifier)
                return el
            except RuntimeError:
                if scroll and attempt > 0:
                    self.scroll()
                time.sleep(.25)
        self.capture('failure')
        raise AssertionError(f'Identifier unavailable: {identifier}')

    def click(self, identifier, scroll=False):
        print(f'Click {identifier}', flush=True)
        self.wait_gone('resource-id="app_notice"')
        el = self.find(identifier, scroll=scroll)
        self.request('POST', f'/element/{el}/click', {})
        time.sleep(.25)

    def type(self, identifier, value):
        print(f'Type {identifier}', flush=True)
        el = self.find(identifier)
        self.request('POST', f'/element/{el}/click', {})
        self.request('POST', f'/element/{el}/clear', {})
        self.request('POST', f'/element/{el}/value', {'text': value})

    def back(self):
        self.request('POST', '/back', {})

    def hide_keyboard(self):
        try:
            self.request('POST', '/appium/device/hide_keyboard', {})
        except RuntimeError:
            pass

    def source(self):
        return self.request('GET', '/source')

    def capture(self, name):
        source = self.source()
        (OUT / f'{name}.xml').write_text(source, encoding='utf-8')
        (OUT / f'{name}.png').write_bytes(base64.b64decode(self.request('GET', '/screenshot')))
        for node in ET.fromstring(source).iter():
            identifier = node.get('resource-id', '')
            if identifier and not identifier.startswith('android:'):
                self.seen[identifier] = {'class': node.get('class'), 'label': node.get('content-desc'), 'text': node.get('text'), 'screen': name}
        (OUT / 'verified_locators.json').write_text(json.dumps(self.seen, indent=2, ensure_ascii=False), encoding='utf-8')
        return source

    def expect_text(self, text):
        for _ in range(20):
            if text in self.source():
                return
            time.sleep(.25)
        self.capture('failure')
        raise AssertionError(f'Expected text: {text}')

    def wait_gone(self, text):
        for _ in range(30):
            if text not in self.source():
                return
            time.sleep(.25)
        raise AssertionError(f'Overlay did not dismiss: {text}')

    def choose(self, field, option):
        self.click(field)
        self.click(option)


def run():
    adb = Path(os.environ.get('ANDROID_HOME', Path.home() / 'AppData/Local/Android/Sdk')) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
    subprocess.run([str(adb), '-s', os.environ.get('ANDROID_SERIAL', 'emulator-5554'), 'shell', 'pm', 'clear', PACKAGE], check=True, capture_output=True)
    c = Client()
    (OUT / 'result.json').unlink(missing_ok=True)
    try:
        c.start()
        c.find('catalog_search_input')
        c.capture('01_home')
        c.click('nav_account')
        c.click('account_login_button')
        c.capture('02_login')
        c.type('login_email_input', 'demo@meshop.test')
        c.type('login_password_input', 'wrong')
        c.hide_keyboard()
        c.click('login_submit_button')
        c.expect_text('Email atau password salah.')
        c.type('login_password_input', 'Demo123!')
        c.hide_keyboard()
        c.click('login_submit_button')
        c.find('account_orders_button')
        c.click('nav_home')
        c.type('catalog_search_input', 'Tas harian')
        c.hide_keyboard()
        c.click('product_demo-bag_card', scroll=True)
        c.click('product_demo-bag_add_cart_button', scroll=True)
        c.expect_text('Pilih varian produk terlebih dahulu.')
        c.capture('03_required_variant')
        c.wait_gone('Pilih varian produk terlebih dahulu.')
        c.click('product_demo-bag_variant_sand')
        c.click('product_demo-bag_quantity_increase')
        c.click('product_demo-bag_add_cart_button')
        c.expect_text('Ditambahkan ke keranjang.')
        c.click('product_cart_button')
        c.capture('04_cart')
        c.click('cart_checkout_button')
        c.click('checkout_address_button')
        c.click('address_empty_add_button')
        c.type('address_recipient_input', 'Penerima Demo')
        c.type('address_phone_input', '081234567890')
        c.type('address_postal_input', '12345')
        c.type('address_detail_input', 'Jalan Pengujian 12')
        c.hide_keyboard()
        c.click('address_save_button', scroll=True)
        c.capture('05_address')
        # Address IDs are generated deterministically from the local sequence.
        source = c.source()
        selected = next(n.get('resource-id') for n in ET.fromstring(source).iter() if n.get('resource-id', '').startswith('address_') and n.get('resource-id', '').endswith('_select_button'))
        c.click(selected)
        c.find('checkout_voucher_input', scroll=True)
        c.type('checkout_voucher_input', 'LAMA')
        c.hide_keyboard()
        c.click('checkout_apply_voucher_button')
        c.find('checkout_validation_error', scroll=True)
        c.expect_text('kedaluwarsa')
        for _ in range(3): c.scroll('up')
        c.find('checkout_voucher_input', scroll=True)
        c.type('checkout_voucher_input', 'DEMO20')
        c.hide_keyboard()
        c.click('checkout_apply_voucher_button')
        c.find('checkout_submit_button', scroll=True)
        c.capture('06_checkout')
        c.expect_text('Rp176.000')
        c.click('checkout_submit_button')
        c.capture('07_order_created')
        source = c.source()
        status_id = next(n.get('resource-id') for n in ET.fromstring(source).iter() if n.get('resource-id', '').endswith('_fulfillment_status'))
        order = status_id.removeprefix('order_').removesuffix('_fulfillment_status')
        c.choose('payment_next_result_input', 'payment_result_failed_option')
        c.click(f'order_{order}_pay_button')
        c.expect_text('Pembayaran gagal')
        c.capture('08_payment_failed')
        c.click(f'order_{order}_pay_button')
        c.expect_text('Diproses')
        c.capture('09_paid')
        c.click(f'order_{order}_lab_button', scroll=True)
        c.click('lab_order_transition_button', scroll=True)
        c.expect_text('Status diperbarui sesuai aturan transisi.')
        c.back()
        c.find(f'order_{order}_complete_button', scroll=True)
        c.click(f'order_{order}_complete_button')
        for _ in range(6): c.scroll('up')
        c.capture('10_completed')
        c.expect_text('Selesai')
        c.click(f'order_{order}_demo-bag_sand_review_button', scroll=True)
        c.type('review_comment_input', 'Alur simulasi berjalan dengan baik.')
        c.hide_keyboard()
        c.click('review_submit_button')
        c.find(f'order_{order}_demo-bag_sand_reviewed', scroll=True)
        c.capture('11_review_saved')
        c.request('POST', '/execute/sync', {'script': 'mobile: terminateApp', 'args': [{'appId': PACKAGE}]})
        c.request('POST', '/execute/sync', {'script': 'mobile: activateApp', 'args': [{'appId': PACKAGE}]})
        c.click('nav_account')
        c.find('account_orders_button')
        c.click('account_orders_button')
        c.find(f'order_{order}_card')
        c.expect_text('Selesai')
        c.capture('12_restart_history')
        c.back()
        c.click('account_test_lab_button', scroll=True)
        c.type('lab_delay_input', '100')
        c.hide_keyboard()
        c.click('lab_delay_save_button')
        c.click('lab_trigger_error_button', scroll=True)
        for _ in range(4): c.scroll('up')
        c.capture('13_test_lab')
        c.expect_text('Delay: 100 ms')
        c.back()
        c.click('nav_home')
        c.click('catalog_refresh_button')
        c.find('catalog_retry_button')
        c.capture('14_catalog_error')
        c.click('catalog_retry_button')
        c.find('catalog_search_input')
        c.capture('15_catalog_retry')
        c.click('nav_account')
        c.click('account_test_lab_button', scroll=True)
        c.click('lab_reset_data_button', scroll=True)
        c.capture('16_reset_confirmation')
        c.click('lab_reset_confirm_button')
        for _ in range(12): c.scroll('up')
        c.expect_text('Sesi: tamu')
        c.expect_text('Delay: 0 ms')
        c.expect_text('Error sekali: tidak ada')
        c.capture('17_reset_seed')
        c.back()
        c.find('account_login_button')
        (OUT / 'located_ids.json').write_text(json.dumps(sorted(c.located), indent=2), encoding='utf-8')
        apk = ROOT / 'build/app/outputs/flutter-apk/app-debug.apk'
        report = {'result': 'passed', 'driver': 'UiAutomator2', 'apkSha256': hashlib.sha256(apk.read_bytes()).hexdigest() if apk.exists() else None, 'orderId': order, 'verifiedResourceIds': len(c.seen), 'locatedIds': len(c.located), 'scenarios': ['invalid login', 'login', 'required variant', 'quantity', 'cart', 'address', 'expired voucher', 'valid voucher', 'checkout', 'failed payment and retry', 'shipping', 'completion', 'review', 'restart session and history', 'Test Lab fixed delay', 'one-shot catalog error and retry', 'confirmed reset to seed']}
        (OUT / 'result.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
        print(json.dumps(report), flush=True)
    finally:
        if c.sid:
            c.request('DELETE', '', {})


if __name__ == '__main__':
    run()
