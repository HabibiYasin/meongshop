export class TestLabPage {
  constructor(android) {
    this.android = android;
  }

  async openMockSettings() {
    await this.android.click('nav_test_lab');
    await this.android.click('lab_mock_section');
  }

  async setDelay(milliseconds) {
    await this.android.type('lab_delay_input', milliseconds);
    await this.android.hideKeyboard();
    await this.android.click('lab_delay_save_button');
  }

  triggerCatalogError() {
    return this.android.click('lab_trigger_error_button', { scroll: 'down' });
  }

  async refreshCatalog() {
    await this.android.click('nav_home');
    await this.android.element('catalog_search_input');
    await this.android.refresh();
  }

  expectRetry() {
    return this.android.element('catalog_retry_button');
  }

  async retryCatalog() {
    await this.android.click('catalog_retry_button');
    await this.android.element('catalog_result_count');
  }

  async openStatus() {
    await this.android.toTop();
    if (!(await this.android.find('id', 'lab_active_config'))) {
      await this.android.click('lab_active_config_section');
    }
  }

  async expectDelay(milliseconds) {
    await this.openStatus();
    await this.android.expectText(`Delay: ${milliseconds} ms`, { within: 'lab_active_config' });
  }

  async resetData() {
    await this.android.click('lab_reset_section', { scroll: 'down' });
    await this.android.click('lab_reset_data_button', { scroll: 'down' });
    await this.android.click('lab_reset_confirm_button');
  }

  async expectDefaults() {
    await this.expectDelay(0);
    await this.android.expectText('Sesi: tamu', { within: 'lab_active_config' });
    await this.android.expectText('Error sekali: tidak ada', { within: 'lab_active_config' });
  }
}
