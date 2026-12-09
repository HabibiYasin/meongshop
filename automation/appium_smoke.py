"""Native UiAutomator2 E2E using the W3C protocol (Python standard library only).

Start Appium on 4725 and install the debug APK. The smoke test starts from a
clean seed and requires --reset-data before clearing the selected package.
All primary locators are Semantics resource IDs, not text or Flutter Keys.
"""
import argparse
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
OUT = ROOT / os.environ.get('APPIUM_OUTPUT', 'artifacts/appium')
SERVER = os.environ.get('APPIUM_SERVER', 'http://127.0.0.1:4725').rstrip('/')
PACKAGE = os.environ.get('APPIUM_PACKAGE', 'id.meshop.meshop')
SERIAL = os.environ.get('ANDROID_SERIAL', 'emulator-5554')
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
        except urllib.error.URLError as error:
            raise RuntimeError(f'Appium request failed for {method} {url}: {error.reason}') from error
        if isinstance(value, dict) and 'error' in value:
            raise RuntimeError(value)
        return value

    def start(self):
        value = self.request('POST', '/session', {'capabilities': {'alwaysMatch': {
            'platformName': 'Android', 'appium:automationName': 'UiAutomator2',
            'appium:udid': SERIAL,
            'appium:appPackage': PACKAGE, 'appium:appActivity': 'id.meshop.meshop.MainActivity',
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

    def pull_to_refresh(self):
        r = self.request('GET', '/window/rect')
        self.request('POST', '/execute/sync', {'script': 'mobile: swipeGesture', 'args': [{
            'left': int(r['width'] * .1), 'top': int(r['height'] * .13),
            'width': int(r['width'] * .8), 'height': int(r['height'] * .6),
            'direction': 'down', 'percent': .75,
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
        if self.request('GET', '/appium/device/is_keyboard_shown'):
            self.request('POST', '/execute/sync', {
                'script': 'mobile: performEditorAction', 'args': [{'action': 'done'}],
            })

    def source(self):
        return self.request('GET', '/source')

    def capture(self, name):
        source = self.source().replace('\r\n', '\n').replace('\r', '\n')
        (OUT / f'{name}.xml').write_text(source, encoding='utf-8', newline='\n')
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

    def wait_identifier_suffix(self, suffix):
        # Wait for the resulting screen, rather than assuming async SQLite
        # commits finish within the click helper's short settling interval.
        for _ in range(80):
            ids = [n.get('resource-id', '') for n in ET.fromstring(self.source()).iter()]
            identifier = next((value for value in ids if value.endswith(suffix)), None)
            if identifier:
                self.located.add(identifier)
                return identifier
            time.sleep(.25)
        self.capture('failure')
        raise AssertionError(f'Result screen unavailable: {suffix}')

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
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'result.json').unlink(missing_ok=True)
    products = json.loads((ROOT / 'assets/seed/products.json').read_text(encoding='utf-8'))
    stores = {s['id']: s for s in json.loads((ROOT / 'assets/seed/stores.json').read_text(encoding='utf-8'))}
    vouchers = json.loads((ROOT / 'assets/seed/vouchers.json').read_text(encoding='utf-8'))
    voucher = next(v for v in vouchers if v['code'] == 'DEMO20' and v['type'] == 'fixed')
    candidate = next((
        (p, v) for p in products for v in p.get('variants', [])
        if v['stock'] >= 2 and v['price'] * 2 >= voucher['minimum']
    ), None)
    if candidate is None:
        raise RuntimeError('Smoke test needs a seeded variant with 2 units and a subtotal eligible for DEMO20.')
    product, variant = candidate
    product_id, variant_id = product['id'], variant['id']
    line_id = f'{product_id}_{variant_id}'
    subtotal = variant['price'] * 2
    shipping_cost = 10000 if stores[product['storeId']]['city'] == 'Jakarta' else 18000
    discount = min(voucher['value'], voucher.get('maximum') or voucher['value'], subtotal)
    expected_total = subtotal + shipping_cost - discount
    expected_rupiah = 'Rp' + f'{expected_total:,}'.replace(',', '.')
    print(f'Catalog scenario: {product_id}/{variant_id}; expected total {expected_rupiah}', flush=True)
    adb = Path(os.environ.get('ANDROID_HOME', Path.home() / 'AppData/Local/Android/Sdk')) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
    c = Client()
    server_status = c.request('GET', '/status', session=False)
    if not server_status.get('ready'):
        raise RuntimeError(f'Appium is not ready at {SERVER}')
    device = [str(adb), '-s', SERIAL]
    installed = subprocess.run([*device, 'shell', 'pm', 'path', PACKAGE], capture_output=True, text=True, timeout=30)
    if installed.returncode or not installed.stdout.startswith('package:'):
        raise RuntimeError(f'{PACKAGE} is not installed or {SERIAL} is unavailable. Check adb devices and APPIUM_PACKAGE.')
    print(f'Resetting {PACKAGE} on {SERIAL}', flush=True)
    reset = subprocess.run([*device, 'shell', 'pm', 'clear', PACKAGE], capture_output=True, text=True, timeout=30)
    if reset.returncode or reset.stdout.strip() != 'Success':
        raise RuntimeError(f'Unable to reset {PACKAGE}: {reset.stderr.strip() or reset.stdout.strip()}')
    try:
        c.start()
        c.find('catalog_search_input')
        c.capture('01_home')
        c.click('nav_account')
        c.click('account_login_button')
        c.capture('02_login')
        c.click('login_demo-blocked_button', scroll=True)
        c.click('login_submit_button')
        c.find('login_error')
        c.expect_text('Akun ini diblokir.')
        c.click('login_demo-vip_button', scroll=True)
        c.click('login_submit_button')
        c.find('account_orders_button')
        c.expect_text('Pengguna VIP')
        c.find('account_balance_amount')
        c.expect_text('Rp100.000.000')
        c.click('account_logout_button', scroll=True)
        c.click('account_login_button')
        c.type('login_email_input', 'normal@meshop.id')
        c.type('login_password_input', 'wrong')
        c.hide_keyboard()
        c.click('login_submit_button')
        c.expect_text('Email atau password salah.')
        c.type('login_password_input', 'pass1234')
        c.hide_keyboard()
        c.click('login_submit_button')
        c.find('account_orders_button')
        c.find('account_balance_amount')
        c.expect_text('Rp10.000.000')
        c.click('nav_home')
        c.type('catalog_search_input', product['name'])
        c.hide_keyboard()
        c.click(f'product_{product_id}_card', scroll=True)
        if len(product['images']) > 1:
            photo_count = len(product['images'])
            c.click('product_gallery_next')
            c.expect_text(f'Foto 2 dari {photo_count}')
            c.capture('03_product_gallery')
            c.click('product_gallery_previous')
            c.expect_text(f'Foto 1 dari {photo_count}')
        c.click(f'product_{product_id}_add_cart_button')
        confirm_purchase = f'product_{product_id}_purchase_confirm_button'
        c.click(confirm_purchase)
        c.expect_text('Pilih varian produk terlebih dahulu.')
        c.capture('03_required_variant')
        c.click(f'product_{product_id}_variant_{variant_id}', scroll=True)
        c.click(f'product_{product_id}_quantity_increase', scroll=True)
        c.click(confirm_purchase)
        c.expect_text('Ditambahkan ke keranjang.')
        c.back()
        c.click('nav_cart')
        c.capture('04_cart')
        c.click('cart_checkout_button')
        c.click('checkout_address_button')
        default_address = 'address_demo-normal-address_select_button'
        c.find(default_address)
        c.click('address_add_button')
        c.type('address_recipient_input', 'Penerima Demo')
        c.type('address_phone_input', '081234567890')
        c.type('address_postal_input', '12345')
        c.type('address_detail_input', 'Jalan Pengujian 12')
        c.hide_keyboard()
        c.click('address_save_button', scroll=True)
        c.capture('05_address')
        # Address IDs are generated deterministically from the local sequence.
        source = c.source()
        selected = next(
            identifier for node in ET.fromstring(source).iter()
            if (identifier := node.get('resource-id', '')).startswith('address_')
            and identifier.endswith('_select_button') and identifier != default_address
        )
        c.click(selected)
        c.find('checkout_voucher_input', scroll=True)
        c.type('checkout_voucher_input', 'LAMA')
        c.hide_keyboard()
        c.click('checkout_apply_voucher_button')
        c.find('checkout_voucher_error')
        c.expect_text('kedaluwarsa')
        for _ in range(3): c.scroll('up')
        c.find('checkout_voucher_input', scroll=True)
        c.click('checkout_list_vouchers_button', scroll=True)
        c.click('voucher_DEMO20_card')
        c.find('checkout_active_voucher', scroll=True)
        c.expect_text('Kode aktif: DEMO20')
        c.find('checkout_payment_input', scroll=True)
        c.choose('checkout_payment_input', 'payment_method_bank_option')
        c.find('checkout_submit_button', scroll=True)
        c.capture('06_checkout')
        c.expect_text(expected_rupiah)
        c.click('checkout_submit_button')
        status_id = c.wait_identifier_suffix('_fulfillment_status')
        c.capture('07_order_created')
        order = status_id.removeprefix('order_').removesuffix('_fulfillment_status')
        c.choose('payment_next_result_input', 'payment_result_failed_option')
        c.click(f'order_{order}_pay_button')
        c.expect_text('Pembayaran gagal')
        c.capture('08_payment_failed')
        c.click(f'order_{order}_pay_button')
        c.expect_text('Dikemas')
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
        c.click(f'order_{order}_{line_id}_review_button', scroll=True)
        c.type('review_comment_input', 'Alur simulasi berjalan dengan baik.')
        c.hide_keyboard()
        c.click('review_submit_button')
        c.find(f'order_{order}_{line_id}_reviewed', scroll=True)
        c.capture('11_review_saved')
        c.request('POST', '/execute/sync', {'script': 'mobile: terminateApp', 'args': [{'appId': PACKAGE}]})
        c.request('POST', '/execute/sync', {'script': 'mobile: activateApp', 'args': [{'appId': PACKAGE}]})
        c.click('nav_activity')
        c.expect_text('Selesai (1)')
        c.click('activity_orders_completed_button')
        c.find(f'order_{order}_card')
        c.expect_text('Selesai')
        c.capture('12_restart_history')
        c.back()
        c.click('nav_test_lab')
        c.click('lab_mock_section')
        c.type('lab_delay_input', '100')
        c.hide_keyboard()
        c.click('lab_delay_save_button')
        c.click('lab_trigger_error_button', scroll=True)
        for _ in range(4): c.scroll('up')
        c.click('lab_active_config_section')
        c.capture('13_test_lab')
        c.expect_text('Delay: 100 ms')
        c.click('nav_home')
        c.pull_to_refresh()
        c.find('catalog_retry_button')
        c.capture('14_catalog_error')
        c.click('catalog_retry_button')
        c.find('catalog_search_input')
        c.capture('15_catalog_retry')
        c.click('nav_test_lab')
        c.click('lab_reset_section', scroll=True)
        c.click('lab_reset_data_button', scroll=True)
        c.capture('16_reset_confirmation')
        c.click('lab_reset_confirm_button')
        for _ in range(12): c.scroll('up')
        if 'resource-id="lab_active_config"' not in c.source():
            c.click('lab_active_config_section')
        c.expect_text('Sesi: tamu')
        c.expect_text('Delay: 0 ms')
        c.expect_text('Error sekali: tidak ada')
        c.capture('17_reset_seed')
        c.click('nav_account')
        c.find('account_login_button')
        (OUT / 'located_ids.json').write_text(json.dumps(sorted(c.located), indent=2), encoding='utf-8')
        apk = ROOT / 'build/app/outputs/flutter-apk/app-debug.apk'
        report = {
            'result': 'passed',
            'driver': 'UiAutomator2',
            'appiumVersion': server_status.get('build', {}).get('version'),
            'appPackage': PACKAGE,
            'device': SERIAL,
            'productId': product_id,
            'variantId': variant_id,
            'expectedTotal': expected_total,
            'apkSha256': hashlib.sha256(apk.read_bytes()).hexdigest() if apk.exists() else None,
            'orderId': order,
            'verifiedResourceIds': len(c.seen),
            'locatedIds': len(c.located),
            'scenarios': [
                'blocked login', 'VIP login', 'invalid login', 'normal login',
                'test account autofill', 'initial balances', 'gallery arrows',
                'required variant', 'quantity', 'cart', 'address',
                'expired voucher', 'valid voucher', 'checkout',
                'failed payment and retry', 'shipping', 'completion', 'review',
                'restart session and history', 'Activity shipment count',
                'Test Lab fixed delay', 'one-shot catalog error and retry',
                'confirmed reset to seed',
            ],
        }
        (OUT / 'result.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
        print(json.dumps(report), flush=True)
    finally:
        if c.sid:
            c.request('DELETE', '', {})


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--reset-data', action='store_true', help=f'Clear {PACKAGE} data on {SERIAL} before running.')
    if not parser.parse_args().reset_data:
        parser.error('The smoke test requires --reset-data. Use an isolated test APK or a dedicated emulator.')
    run()
