"""Validation tests for the workbook importer; never modifies the user's workbook."""
import hashlib
import tempfile
import unittest
from pathlib import Path
from import_catalog import HEADERS, ROOT, convert
from openpyxl import Workbook


class ImportCatalogTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='meshop-catalog-')
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / 'catalog.xlsx'
        self.store = ['DATA', 'store-test', 'Toko Uji', 'Deskripsi toko uji', None, 'Depok']
        self.product = ['DATA', 'jeans-test', 'store-test', 'Jeans Uji', 'Deskripsi produk uji', 'Gaya', 'placeholder.png', 150000, 3, 'jeans-m', 'Biru', 'M']

    def save(self, products, stores=None):
        book = Workbook()
        book.remove(book.active)
        for title, rows in [('Produk', products), ('Toko', stores if stores is not None else [self.store])]:
            sheet = book.create_sheet(title)
            for col, name in enumerate(HEADERS[title], start=1):
                sheet.cell(7, col, name)
            for number, row in enumerate(rows, start=8):
                for col, value in enumerate(row, start=1):
                    sheet.cell(number, col, value)
        book.save(self.path)

    def test_variants_grouped_and_example_rows_ignored_without_modifying_workbook(self):
        second = self.product.copy()
        second[7:12] = [175000, 2, 'jeans-l', 'Biru', 'L']
        self.save([self.product, second, ['CONTOH', 'ignored']], [self.store, ['CONTOH', 'ignored']])
        original_hash = hashlib.sha256(self.path.read_bytes()).hexdigest()
        stores, products, report = convert(self.path)
        self.assertEqual(len(stores), 1)
        self.assertEqual(len(products), 1)
        self.assertEqual(products[0]['store']['name'], 'Toko Uji')
        self.assertEqual(products[0]['price'], 150000)
        self.assertEqual(products[0]['stock'], 0)
        self.assertEqual([v['stock'] for v in products[0]['variants']], [3, 2])
        self.assertEqual(report['variants'], 2)
        self.assertEqual(hashlib.sha256(self.path.read_bytes()).hexdigest(), original_hash)

    def test_multiple_photos_and_product_without_variant(self):
        product = self.product.copy()
        product[6] = 'bag.png | bag_detail.png'
        product[9:12] = [None, None, None]
        self.save([product])
        _, products, _ = convert(self.path)
        self.assertEqual(products[0]['images'], ['assets/images/bag.png', 'assets/images/bag_detail.png'])
        self.assertEqual(products[0]['variants'], [])
        self.assertEqual(products[0]['stock'], 3)

    def test_invalid_values_assets_and_relations_are_rejected(self):
        for column, value in [(2, 'missing-store'), (6, 'missing-photo.png'), (7, 'Rp150.000'), (7, 1.5), (8, -1), (9, None)]:
            with self.subTest(column=column, value=value):
                product = self.product.copy()
                product[column] = value
                self.save([product])
                with self.assertRaises(ValueError):
                    convert(self.path)

    def test_duplicate_variant_and_inconsistent_product_metadata_are_rejected(self):
        for column, value in [(9, 'jeans-m'), (3, 'Nama berbeda')]:
            with self.subTest(column=column):
                second = self.product.copy()
                second[9:12] = ['jeans-l', 'Biru', 'L']
                second[column] = value
                self.save([self.product, second])
                with self.assertRaises(ValueError):
                    convert(self.path)


if __name__ == '__main__':
    unittest.main(verbosity=2)
