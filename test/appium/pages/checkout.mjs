import { checkoutAddress } from '../fixtures/catalog.mjs';
import { config } from '../support/config.mjs';

export class CheckoutPage {
  constructor(android, fixture) {
    this.android = android;
    this.fixture = fixture;
  }

  async addAndSelectAddress() {
    await this.android.click('checkout_address_button');
    await this.android.click('address_add_button');
    await this.android.type('address_recipient_input', checkoutAddress.recipient);
    await this.android.type('address_phone_input', checkoutAddress.phone);
    await this.android.type('address_postal_input', checkoutAddress.postalCode);
    await this.android.type('address_detail_input', checkoutAddress.detail);
    await this.android.hideKeyboard();
    await this.android.click('address_save_button', { scroll: 'down' });

    const address = await this.android.generatedId('address_', '_select_button', 'address_demo-normal-address_select_button');
    await this.android.click(address);
  }

  async expectNewAddress() {
    const within = 'checkout_selected_address';
    await this.android.expectText(checkoutAddress.recipient, { within });
    await this.android.expectText(checkoutAddress.city, { within });
  }

  async applyVoucher(code) {
    await this.android.toTop();
    await this.android.element('checkout_voucher_input', { scroll: 'down' });
    await this.android.type('checkout_voucher_input', code);
    await this.android.hideKeyboard();
    await this.android.click('checkout_apply_voucher_button', { scroll: 'down' });
  }

  async selectVoucher(code) {
    await this.android.toTop();
    await this.android.click('checkout_list_vouchers_button', { scroll: 'down' });
    await this.android.click(`voucher_${code}_card`, { scroll: 'down' });
  }

  async expectVoucherError(message) {
    const within = 'checkout_voucher_error';
    await this.android.element(within, { scroll: 'down' });
    await this.android.expectText(message, { within, exact: true });
  }

  async expectActiveVoucher(code) {
    const within = 'checkout_active_voucher';
    await this.android.element(within, { scroll: 'down' });
    await this.android.expectText(`Kode aktif: ${code}`, { within, exact: true });
  }

  async expectTotal() {
    await this.android.element('checkout_final_total', { scroll: 'down' });
    await this.android.expectText(this.fixture.checkoutTotal, { within: 'checkout_final_total' });
  }

  async createBankOrder() {
    await this.android.toTop();
    await this.android.choose('checkout_payment_input', 'payment_method_bank_option', { scroll: 'down' });
    await this.android.click('checkout_submit_button', { scroll: 'down' });
    const statusId = await this.android.generatedId('order_', '_fulfillment_status');
    this.orderId = statusId.slice('order_'.length, -'_fulfillment_status'.length);
  }

  async expectOrderStatus(status) {
    const within = `order_${this.orderId}_fulfillment_status`;
    await this.android.element(within, { scroll: 'up' });
    await this.android.expectText(status, { within, exact: true });
  }

  async expectPaymentStatus(status) {
    const within = `order_${this.orderId}_payment_status`;
    await this.android.element(within, { scroll: 'up' });
    await this.android.expectText(status, { within, exact: true });
  }

  async payWithFailure() {
    await this.android.choose('payment_next_result_input', 'payment_result_failed_option');
    await this.pay();
  }

  pay() {
    return this.android.click(`order_${this.orderId}_pay_button`, { scroll: 'down' });
  }

  async simulateDelivery() {
    await this.android.click(`order_${this.orderId}_lab_button`, { scroll: 'down' });
    await this.android.click('lab_order_transition_button', { scroll: 'down' });
    await this.android.expectText('Status diperbarui sesuai aturan transisi.', { within: 'app_notice', exact: true });
    await this.android.back();
    await this.android.toTop();
    await this.expectOrderStatus('Dikirim');
  }

  async completeOrder() {
    await this.android.click(`order_${this.orderId}_complete_button`, { scroll: 'down' });
    await this.android.toTop();
  }

  async submitReview() {
    await this.android.click(`order_${this.orderId}_${this.fixture.lineId}_review_button`, { scroll: 'down' });
    await this.android.click('review_rating_5_button');
    await this.android.type('review_comment_input', 'Pesanan demo diterima dengan baik.');
    await this.android.hideKeyboard();
    await this.android.click('review_submit_button');
  }

  async expectSavedReview() {
    const reviewed = `order_${this.orderId}_${this.fixture.lineId}_reviewed`;
    await this.android.element(reviewed, { scroll: 'down' });
    await this.android.expectText('Ulasan tersimpan', { within: reviewed });
  }

  async reopenCompletedOrders() {
    const app = { appId: config.appPackage };
    await this.android.mobile('terminateApp', app);
    await this.android.mobile('activateApp', app);
    await this.android.click('nav_activity');
    await this.android.click('activity_orders_completed_button');
  }

  async expectOrderInHistory(status) {
    const card = `order_${this.orderId}_card`;
    await this.android.element(card);
    await this.android.expectText(status, { within: card });
  }
}
