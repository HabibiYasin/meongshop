const demoButtons = {
  normal: 'login_demo-user_button',
  vip: 'login_demo-vip_button',
  terblokir: 'login_demo-blocked_button',
};

export class AccountPage {
  constructor(android) {
    this.android = android;
  }

  async openLogin() {
    await this.android.click('nav_account');
    await this.android.click('account_login_button');
  }

  async loginDemo(account) {
    const button = demoButtons[account];
    if (!button) throw new Error(`Akun demo tidak dikenal: ${account}`);

    await this.android.click(button, { scroll: 'down' });
    await this.android.click('login_submit_button', { scroll: 'up' });
  }

  async loginWithPassword(email, password) {
    await this.android.type('login_email_input', email);
    await this.android.type('login_password_input', password);
    await this.android.hideKeyboard();
    await this.android.click('login_submit_button');
  }

  async expectSignedIn() {
    await this.android.element('account_orders_button');
  }

  expectBalance(balance) {
    return this.android.expectText(`Saldo ${balance}`, { within: 'account_balance_amount', exact: true });
  }

  expectLoginError(message) {
    return this.android.expectText(message, { within: 'login_error', exact: true });
  }

  async expectGuest() {
    await this.android.click('nav_account');
    await this.android.element('account_login_button');
  }
}
