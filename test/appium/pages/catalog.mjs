export class CatalogPage {
  constructor(android, { product, variant, lineId }) {
    this.android = android;
    this.product = product;
    this.variant = variant;
    this.lineId = lineId;
    this.productId = `product_${product.id}`;
  }

  async search(query) {
    await this.android.type('catalog_search_input', query);
    await this.android.hideKeyboard();
  }

  searchForProduct() {
    return this.search(this.product.name);
  }

  clearSearch() {
    return this.android.click('catalog_clear_search_button');
  }

  expectProduct() {
    return this.android.element(`${this.productId}_card`, { scroll: 'down' });
  }

  async expectMatchingProduct() {
    await this.android.expectText('1 produk', { within: 'catalog_result_count', exact: true });
    await this.expectProduct();
  }

  async openProduct() {
    await this.searchForProduct();
    await this.android.click(`${this.productId}_card`, { scroll: 'down' });
  }

  nextPhoto() {
    return this.android.click('product_gallery_next');
  }

  previousPhoto() {
    return this.android.click('product_gallery_previous');
  }

  expectPhoto(number) {
    return this.android.expectText(`Foto ${number} dari ${this.product.images.length}`);
  }

  openPurchase() {
    return this.android.click(`${this.productId}_add_cart_button`);
  }

  confirmPurchase() {
    return this.android.click(`${this.productId}_purchase_confirm_button`);
  }

  expectVariantError(message) {
    return this.android.expectText(message, { within: `${this.productId}_purchase_error`, exact: true });
  }

  async addAvailableUnits(quantity) {
    await this.android.click(`${this.productId}_variant_${this.variant.id}`, { scroll: 'down' });
    for (let unit = 1; unit < quantity; unit++) {
      await this.android.click(`${this.productId}_quantity_increase`, { scroll: 'down' });
    }
    await this.confirmPurchase();
    await this.android.expectText('Ditambahkan ke keranjang.', { within: 'app_notice', exact: true });
  }

  openCart() {
    return this.android.click('product_cart_button');
  }

  expectCartQuantity(quantity) {
    return this.android.expectText(quantity, { within: `cart_${this.lineId}_quantity`, exact: true });
  }

  async openCheckout(quantity) {
    await this.android.click('nav_home');
    await this.openProduct();
    await this.openPurchase();
    await this.addAvailableUnits(quantity);
    await this.openCart();
    await this.android.click('cart_checkout_button');
  }
}
