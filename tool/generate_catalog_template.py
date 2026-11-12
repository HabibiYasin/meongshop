"""Generate the two-sheet catalog workbook. Requires openpyxl 3.1.5.

Local tooling install: python -m pip install --target .tools/spreadsheets openpyxl==3.1.5
Run from any directory: python tool/generate_catalog_template.py
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / '.tools' / 'spreadsheets'))

from openpyxl import Workbook, load_workbook
from openpyxl.comments import Comment
from openpyxl.formatting.rule import FormulaRule
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.worksheet.datavalidation import DataValidation
from openpyxl.worksheet.table import Table, TableStyleInfo
from openpyxl.workbook.defined_name import DefinedName
from openpyxl.utils import get_column_letter


DEST = ROOT / 'templates' / 'Template_Produk_Toko_Meshop.xlsx'
HEADER = 7
FIRST = HEADER + 1
LAST = FIRST + 49
VALIDATION_LAST = 5007
GREEN, INK, SAGE = '167361', '163D38', 'E5EFE8'
YELLOW, GREY, WHITE = 'FFF5D7', 'F0F2F3', 'FFFFFF'

PRODUCT_HEADERS = ['Jenis baris', 'ID produk', 'ID toko', 'Nama produk', 'Deskripsi', 'Kategori', 'Foto', 'Harga (Rp)', 'Stok', 'ID varian', 'Warna', 'Ukuran']
STORE_HEADERS = ['Jenis baris', 'ID toko', 'Nama toko', 'Deskripsi', 'Logo', 'Kota']
PRODUCT_NOTES = [
    'DATA untuk barang yang ingin diimpor. CONTOH hanya panduan dan tidak akan diimpor. Baris tanpa ID produk diabaikan.',
    'Wajib. ID stabil dan unik per produk, contoh produk-001. Ulangi ID ini untuk beberapa varian produk yang sama.',
    'Wajib. Harus sama dengan ID toko pada baris DATA di sheet Toko. Gunakan pilihan dropdown atau ketik ID-nya.',
    'Wajib. Untuk produk bervarian, ulangi nama produk yang sama pada semua baris variannya.',
    'Wajib. Deskripsi produk. Untuk beberapa varian dari produk sama, deskripsi harus sama.',
    'Wajib. Pilih kategori yang tersedia. Nama kategori akan dipetakan ke categoryId aplikasi.',
    'Nama file foto, contoh sepatu.jpg. Beberapa foto dipisahkan |, contoh sepatu.jpg | sepatu-samping.jpg. Kirim file foto terpisah/ZIP. Kosong = placeholder lokal.',
    'Wajib. Angka bulat Rupiah, contoh 150000, tanpa Rp atau titik. Pada baris varian, isi harga varian tersebut.',
    'Wajib. Angka bulat 0 atau lebih. Stok 0 berarti habis. Pada baris varian, isi stok varian; stok total produk dihitung otomatis saat konversi.',
    'Opsional. Kosong untuk produk tanpa varian. Produk bervarian: satu ID varian unik dalam produk per baris, contoh hitam-m. Jangan campur baris tanpa varian dengan baris bervarian untuk ID produk yang sama.',
    'Opsional. Contoh Hitam atau Krem. Isi bila memakai varian warna. ID varian wajib bila kolom ini diisi.',
    'Opsional. Contoh M, 42, atau 300 ml. Isi bila memakai varian ukuran. Setidaknya Warna atau Ukuran diisi pada baris varian.',
]
STORE_NOTES = [
    'DATA untuk toko yang ingin diimpor. CONTOH hanya panduan dan tidak akan diimpor. Baris tanpa ID toko diabaikan.',
    'Wajib. Satu ID unik dan stabil per toko, contoh toko-001. Gunakan ID yang sama pada sheet Produk.',
    'Wajib. Nama toko yang tampil di aplikasi. Tidak perlu menulis ulang metadata toko pada sheet Produk.',
    'Wajib. Informasi atau deskripsi toko.',
    'Nama file logo, contoh logo-toko.png. Kirim file terpisah/ZIP. Kosong = placeholder lokal.',
    'Wajib. Nama kota asal toko untuk perhitungan ongkir. Dropdown berisi saran; kota lain boleh diketik. Gunakan ejaan konsisten.',
]


def sheet_base(wb, title, headers, widths, notes, instructions):
    ws = wb.create_sheet(title)
    ws.sheet_view.showGridLines = False
    ws.sheet_properties.pageSetUpPr.fitToPage = True
    ws.sheet_properties.outlinePr.summaryRight = False
    ws.sheet_properties.tabColor = GREEN
    for row, text in enumerate([f'MESHOP  /  {title.upper()}', *instructions], start=1):
        ws.merge_cells(start_row=row, start_column=1, end_row=row, end_column=len(headers))
        cell = ws.cell(row, 1, text)
        cell.font = Font(name='Calibri', size=18 if row == 1 else 11,
                         bold=row in (1, 2), color=WHITE if row == 1 else INK)
        cell.fill = PatternFill('solid', fgColor=GREEN if row == 1 else SAGE if row == 2 else YELLOW)
        cell.alignment = Alignment(vertical='center', wrap_text=True, indent=1)
        ws.row_dimensions[row].height = 34 if row == 1 else 30
    ws.row_dimensions[6].height = 10
    for col, (name, width, note) in enumerate(zip(headers, widths, notes), start=1):
        c = ws.cell(HEADER, col, name)
        c.font = Font(name='Calibri', bold=True, color=WHITE)
        c.fill = PatternFill('solid', fgColor=GREEN)
        c.alignment = Alignment(vertical='center', wrap_text=True)
        c.comment = Comment(note, 'Panduan Meshop')
        c.comment.width, c.comment.height = 350, 130
        ws.column_dimensions[get_column_letter(col)].width = width
    ws.row_dimensions[HEADER].height = 30
    for row in range(FIRST, LAST + 1):
        ws.row_dimensions[row].height = 45
        for col in range(1, len(headers) + 1):
            c = ws.cell(row, col)
            c.font = Font(name='Calibri', size=11, color=INK)
            c.alignment = Alignment(vertical='top', wrap_text=True)
            c.border = Border(bottom=Side(style='hair', color='DDE5DF'))
    table = Table(displayName=f'{title}Meshop', ref=f'A{HEADER}:{get_column_letter(len(headers))}{LAST}')
    table.tableStyleInfo = TableStyleInfo(name='TableStyleMedium4', showRowStripes=True)
    ws.add_table(table)
    ws.freeze_panes = f'{'D' if title == 'Produk' else 'C'}{FIRST}'
    ws.print_title_rows = f'1:{HEADER}'
    ws.page_setup.orientation = 'landscape'
    ws.page_setup.paperSize = ws.PAPERSIZE_A3
    ws.page_setup.fitToWidth, ws.page_setup.fitToHeight = 1, 0
    ws.sheet_view.zoomScale = 85
    ws.conditional_formatting.add(f'A{FIRST}:{get_column_letter(len(headers))}{VALIDATION_LAST}',
        FormulaRule(formula=[f'$A{FIRST}="CONTOH"'], fill=PatternFill('solid', fgColor=GREY), font=Font(color='707C77')))
    ws.conditional_formatting.add(f'A{FIRST}:A{VALIDATION_LAST}',
        FormulaRule(formula=[f'$A{FIRST}="DATA"'], fill=PatternFill('solid', fgColor=YELLOW)))
    return ws


def validation(ws, columns, kind, formula, *, message, strict=True):
    dv = DataValidation(type=kind, formula1=formula, allow_blank=True)
    if kind == 'whole':
        dv.operator = 'greaterThanOrEqual'
    dv.showInputMessage = True
    dv.promptTitle, dv.prompt = 'Panduan pengisian', message[:255]
    dv.showErrorMessage, dv.errorStyle = strict, 'stop'
    dv.errorTitle, dv.error = 'Periksa isi kolom', message[:255]
    ws.add_data_validation(dv)
    for col in columns:
        dv.add(f'{col}{FIRST}:{col}{VALIDATION_LAST}')


def main():
    stores = json.loads((ROOT / 'assets/seed/stores.json').read_text(encoding='utf-8'))
    products = json.loads((ROOT / 'assets/seed/products.json').read_text(encoding='utf-8'))
    categories = json.loads((ROOT / 'assets/seed/categories.json').read_text(encoding='utf-8'))
    category_names = {c['id']: c['name'] for c in categories}
    wb = Workbook()
    wb.remove(wb.active)
    wb.properties.title = 'Template Produk dan Toko Meshop'
    wb.properties.subject = 'Format pengisian katalog untuk dikonversi ke JSON lokal'
    wb.properties.creator = 'Meshop'
    p = sheet_base(wb, 'Produk', PRODUCT_HEADERS,
        [14, 22, 22, 32, 55, 22, 46, 19, 12, 22, 20, 18], PRODUCT_NOTES, [
        'ISI BARIS DATA. Baris CONTOH hanya panduan dan tidak ikut dikonversi. Pertahankan nama kolom. Lihat catatan pada header.',
        'Tanpa varian: 1 baris per produk, kosongkan ID varian/Warna/Ukuran. Dengan varian: 1 baris per varian, ulangi ID dan informasi produk.',
        'Harga dan stok berupa angka bulat tanpa Rp/titik. Harga/stok pada baris varian berlaku untuk varian itu; jangan tambahkan baris total.',
        'ID toko harus ada pada baris DATA di sheet Toko. Pilih kategori dari dropdown. Foto: nama file; pisahkan beberapa foto dengan | dan kirim file/ZIP-nya.',
    ])
    s = sheet_base(wb, 'Toko', STORE_HEADERS,
        [15, 24, 34, 72, 38, 26], STORE_NOTES, [
        'ISI BARIS DATA. Satu baris per toko. Baris CONTOH hanya panduan dan tidak ikut dikonversi. Lihat catatan pada header.',
        'ID toko harus unik dan stabil, misalnya toko-001. Gunakan ID yang sama pada setiap produk milik toko tersebut di sheet Produk.',
        'Isi Nama toko, Deskripsi, dan Kota. Nama toko tidak perlu ditulis berulang pada sheet Produk; akan dihubungkan melalui ID toko.',
        'Logo: isi nama file dan kirim file/ZIP-nya. Jika belum ada, biarkan kosong agar memakai placeholder. Isi baris DATA sebelum mengirim kembali workbook.',
    ])
    wb.defined_names.add(DefinedName('DaftarIdToko', attr_text=f"'Toko'!$B${FIRST}:$B${VALIDATION_LAST}"))
    for ws in (p, s):
        validation(ws, ['A'], 'list', '"DATA,CONTOH"', message='Pilih DATA untuk data yang akan dikonversi, atau CONTOH untuk baris panduan.')
    validation(p, ['C'], 'list', '=DaftarIdToko', message='Pilih atau ketik ID toko yang ada pada sheet Toko.', strict=False)
    validation(p, ['F'], 'list', '"' + ','.join(category_names.values()) + '"', message='Pilih kategori dari dropdown: ' + ', '.join(category_names.values()))
    validation(p, ['H', 'I'], 'whole', '0', message='Isi angka bulat 0 atau lebih, contoh 150000 untuk harga atau 10 untuk stok. Jangan tulis Rp atau pemisah ribuan.')
    validation(s, ['F'], 'list', '"Jakarta,Bandung,Surabaya,Yogyakarta,Medan"', message='Pilih kota atau ketik kota lain dengan ejaan yang konsisten.', strict=False)
    row = FIRST
    for product in products:
        for variant in product['variants'] or [None]:
            attributes = variant['attributes'] if variant else {}
            values = ['CONTOH', product['id'], product['storeId'], product['name'], product['description'], category_names[product['categoryId']],
                ' | '.join(Path(image).name for image in product['images']), variant['price'] if variant else product['price'],
                variant['stock'] if variant else product['stock'], variant['id'] if variant else None, attributes.get('warna'), attributes.get('ukuran')]
            for col, value in enumerate(values, start=1):
                p.cell(row, col, value)
            row += 1
    for blank in range(row, min(row + 10, LAST + 1)):
        p.cell(blank, 1, 'DATA')
    for index, store in enumerate(stores, start=FIRST):
        for col, value in enumerate(['CONTOH', store['id'], store['name'], store['description'], Path(store['logo']).name, store['city']], start=1):
            s.cell(index, col, value)
    for blank in range(FIRST + len(stores), FIRST + len(stores) + 5):
        s.cell(blank, 1, 'DATA')
    for ws, columns in [(p, ['B', 'C', 'G', 'J', 'K', 'L']), (s, ['B', 'E'])]:
        for col in columns:
            for index in range(FIRST, LAST + 1):
                ws[f'{col}{index}'].number_format = '@'
    for index in range(FIRST, LAST + 1):
        p[f'H{index}'].number_format = '"Rp" #,##0'
        p[f'I{index}'].number_format = '0'
    DEST.parent.mkdir(parents=True, exist_ok=True)
    wb.save(DEST)

    # Read the saved file again and verify the actual workbook, not just the builder.
    checked = load_workbook(DEST)
    assert checked.sheetnames == ['Produk', 'Toko']
    assert [c.value for c in checked['Produk'][HEADER]] == PRODUCT_HEADERS
    assert [c.value for c in checked['Toko'][HEADER]] == STORE_HEADERS
    assert checked['Produk'].freeze_panes == f'D{FIRST}'
    example_store_ids = {r[1] for r in checked['Toko'].iter_rows(min_row=FIRST, values_only=True) if r[0] == 'CONTOH'}
    example_products = [r for r in checked['Produk'].iter_rows(min_row=FIRST, values_only=True) if r[0] == 'CONTOH']
    assert len(example_products) == sum(max(1, len(item['variants'])) for item in products)
    for r in example_products:
        assert r[2] in example_store_ids
        assert type(r[7]) is int and r[7] >= 0
        assert type(r[8]) is int and r[8] >= 0
        assert r[5] in category_names.values()
        for filename in r[6].split(' | '):
            assert (ROOT / 'assets/images' / filename).is_file()
    for ws in checked:
        assert ws.data_validations.count > 0
        assert not any(cell.data_type == 'f' for cells in ws for cell in cells)
    assert not checked._external_links
    print(f'Created and verified: {DEST}')
    print(f'Sheets: {checked.sheetnames}; examples: {len(example_products)} product/variant rows, {len(example_store_ids)} stores.')


if __name__ == '__main__':
    main()
