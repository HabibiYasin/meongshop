"""Read the filled workbook without modifying it; validate before updating seeds.

python tool/import_catalog.py [--write]
Dependency: python -m pip install --target .tools/spreadsheets openpyxl==3.1.5
"""
import argparse
import hashlib
import json
import math
import sys
import warnings
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / '.tools/spreadsheets'))
from openpyxl import load_workbook

HEADERS = {
    'Produk': ['Jenis baris', 'ID produk', 'ID toko', 'Nama produk', 'Deskripsi', 'Kategori', 'Foto', 'Harga (Rp)', 'Stok', 'ID varian', 'Warna', 'Ukuran'],
    'Toko': ['Jenis baris', 'ID toko', 'Nama toko', 'Deskripsi', 'Logo', 'Kota'],
}


def text(value):
    return '' if value is None else str(value).strip()


def required(value, location):
    value = text(value)
    if not value:
        raise ValueError(f'{location}: wajib diisi.')
    return value


def integer(value, location):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) or value < 0 or value != int(value):
        raise ValueError(f'{location}: harus angka bulat 0 atau lebih, tanpa Rp atau pemisah ribuan.')
    return int(value)


def asset(value, location, *, multiple=False):
    values = [v.strip() for v in text(value).split('|') if v.strip()]
    if not values:
        values = ['placeholder.png']
    if not multiple and len(values) != 1:
        raise ValueError(f'{location}: hanya satu file logo yang diperbolehkan.')
    paths = []
    for value in values:
        normalized = value.replace('\\', '/')
        if not normalized.startswith('assets/images/'):
            normalized = f'assets/images/{normalized}'
        path = ROOT / normalized
        if '..' in Path(normalized).parts or path.resolve().parent != (ROOT / 'assets/images').resolve():
            raise ValueError(f'{location}: gunakan nama file di assets/images.')
        if path.suffix.lower() not in {'.png', '.jpg', '.jpeg', '.webp'} or not path.is_file():
            raise ValueError(f'{location}: gambar tidak ditemukan/tidak didukung: {value}')
        if path.name not in {p.name for p in path.parent.iterdir()}:
            raise ValueError(f'{location}: huruf besar/kecil nama file harus sama: {value}')
        if normalized in paths:
            raise ValueError(f'{location}: gambar duplikat: {value}')
        paths.append(normalized)
    return paths if multiple else paths[0]


def data_rows(sheet):
    headers = HEADERS[sheet.title]
    if [c.value for c in sheet[7]][:len(headers)] != headers:
        raise ValueError(f'Sheet {sheet.title}: header baris 7 tidak sesuai template.')
    for cells in sheet.iter_rows(min_row=8, max_col=len(headers)):
        row = [c.value for c in cells]
        kind = text(row[0]).upper()
        if kind == 'CONTOH' or not any(text(v) for v in row[1:]):
            continue
        if kind != 'DATA':
            raise ValueError(f'{sheet.title} baris {cells[0].row}: Jenis baris harus DATA atau CONTOH.')
        if not text(row[1]):
            raise ValueError(f'{sheet.title} baris {cells[0].row}: ID wajib diisi untuk baris yang sudah berisi data.')
        yield cells[0].row, row


def convert(workbook):
    with warnings.catch_warnings(record=True) as notices:
        book = load_workbook(workbook, data_only=True)
    if not all(sheet in book.sheetnames for sheet in HEADERS):
        raise ValueError('Workbook harus memiliki sheet Produk dan Toko.')
    stores = {}
    for number, row in data_rows(book['Toko']):
        where = f'Toko baris {number}'
        store_id = required(row[1], f'{where}, ID toko')
        if store_id in stores:
            raise ValueError(f'{where}: ID toko duplikat {store_id}.')
        stores[store_id] = {
            'id': store_id, 'name': required(row[2], f'{where}, Nama toko'),
            'description': required(row[3], f'{where}, Deskripsi'),
            'logo': asset(row[4], f'{where}, Logo'),
            'city': required(row[5], f'{where}, Kota'),
        }
    categories = json.loads((ROOT / 'assets/seed/categories.json').read_text(encoding='utf-8'))
    category_ids = {text(c['name']).casefold(): c['id'] for c in categories}
    category_ids.update({c['id'].casefold(): c['id'] for c in categories})
    products = {}
    product_rows = {}
    rows_count = 0
    for number, row in data_rows(book['Produk']):
        rows_count += 1
        where = f'Produk baris {number}'
        product_id = required(row[1], f'{where}, ID produk')
        store_id = required(row[2], f'{where}, ID toko')
        if store_id not in stores:
            raise ValueError(f'{where}: toko {store_id} tidak ada pada baris DATA sheet Toko.')
        category = required(row[5], f'{where}, Kategori').casefold()
        if category not in category_ids:
            raise ValueError(f'{where}: kategori {row[5]} belum terdaftar.')
        metadata = {
            'id': product_id, 'storeId': store_id, 'store': stores[store_id],
            'name': required(row[3], f'{where}, Nama produk'),
            'description': required(row[4], f'{where}, Deskripsi'),
            'categoryId': category_ids[category], 'images': asset(row[6], f'{where}, Foto', multiple=True),
        }
        price, stock = integer(row[7], f'{where}, Harga'), integer(row[8], f'{where}, Stok')
        variant_id = text(row[9])
        attributes = {key: text(value) for key, value in [('warna', row[10]), ('ukuran', row[11])] if text(value)}
        if bool(variant_id) != bool(attributes):
            raise ValueError(f'{where}: ID varian dan setidaknya Warna/Ukuran harus diisi bersama.')
        if product_id not in products:
            products[product_id] = {**metadata, 'price': price, 'stock': 0 if variant_id else stock, 'variants': []}
            product_rows[product_id] = number
        else:
            previous = products[product_id]
            differing = [key for key, value in metadata.items() if previous[key] != value]
            if differing:
                raise ValueError(f'{where}: metadata produk berbeda dari baris {product_rows[product_id]}: {", ".join(differing)}.')
            if not variant_id or not previous['variants']:
                raise ValueError(f'{where}: produk duplikat tanpa varian atau campuran baris dengan/tanpa varian.')
        if variant_id:
            product = products[product_id]
            if any(v['id'] == variant_id for v in product['variants']):
                raise ValueError(f'{where}: ID varian duplikat {variant_id}.')
            if any(v['attributes'] == attributes for v in product['variants']):
                raise ValueError(f'{where}: kombinasi warna/ukuran duplikat.')
            product['variants'].append({'id': variant_id, 'attributes': attributes, 'price': price, 'stock': stock})
            product['price'] = min(product['price'], price)
    if not products or not stores:
        raise ValueError('Belum ada produk/toko DATA yang lengkap; seed tidak diubah.')
    images = sorted({image for p in products.values() for image in p['images']})
    report = {
        'workbook': str(workbook.relative_to(ROOT)) if workbook.is_relative_to(ROOT) else str(workbook),
        'workbookSha256': hashlib.sha256(workbook.read_bytes()).hexdigest(),
        'products': len(products), 'stores': len(stores), 'dataRows': rows_count,
        'variants': sum(len(p['variants']) for p in products.values()),
        'productImages': len(images), 'placeholderStoreLogos': [s['id'] for s in stores.values() if s['logo'].endswith('/placeholder.png')],
        'formattingNotices': [str(n.message) for n in notices],
        'catalog': [{'id': p['id'], 'storeId': p['storeId'], 'variants': len(p['variants']), 'totalStock': sum(v['stock'] for v in p['variants']) if p['variants'] else p['stock']} for p in products.values()],
        'images': [{'path': image, 'sha256': hashlib.sha256((ROOT / image).read_bytes()).hexdigest()} for image in images],
    }
    return list(stores.values()), list(products.values()), report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workbook', type=Path, default=ROOT / 'templates/Template_Produk_Toko_Meshop.xlsx')
    parser.add_argument('--write', action='store_true', help='Replace products.json/stores.json after all validation succeeds.')
    args = parser.parse_args()
    stores, products, report = convert(args.workbook.resolve())
    if args.write:
        for name, value in [('stores', stores), ('products', products)]:
            (ROOT / f'assets/seed/{name}.json').write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    report['written'] = args.write
    report_path = ROOT / 'artifacts/catalog-import.json'
    report_path.parent.mkdir(exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({key: report[key] for key in ['products', 'stores', 'variants', 'productImages', 'written']}, ensure_ascii=True))
    if report['formattingNotices']:
        print('Workbook formatting notice captured; workbook was read only and its contents were not modified.')


if __name__ == '__main__':
    main()
