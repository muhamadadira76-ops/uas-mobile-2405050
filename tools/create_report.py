"""Create the UAS PDF report from emulator PNG screenshots (stdlib only)."""
from pathlib import Path
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]
SCREENSHOTS = ROOT / "screenshots"
OUTPUT = ROOT / "laporan-uas.pdf"
PAGES = [
    ("01-login.png", "01  LOGIN", "Form masuk pengguna aplikasi Rasa Lokal."),
    ("02-beranda.png", "02  BERANDA", "Katalog UMKM dengan pencarian, kategori, dan daftar produk."),
    ("03-detail.png", "03  DETAIL DATA", "Informasi produk, harga, deskripsi, serta aksi ubah dan hapus."),
    ("04-tambah-edit.png", "04  TAMBAH / EDIT DATA", "Form pengelolaan data produk dan pilihan kategori."),
    ("05-profil.png", "05  PROFIL", "Profil pengelola dan informasi penyimpanan lokal."),
]


def read_png(path: Path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Not a PNG: {path}")
    pos, width, height, bit_depth, color_type = 8, 0, 0, 0, 0
    compressed = bytearray()
    while pos < len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        kind = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if kind == b"IHDR":
            width, height, bit_depth, color_type, comp, filt, interlace = struct.unpack(">IIBBBBB", chunk)
            if bit_depth != 8 or color_type not in (2, 6) or interlace:
                raise ValueError(f"Unsupported PNG format: {path}")
        elif kind == b"IDAT":
            compressed.extend(chunk)
        elif kind == b"IEND":
            break
    bpp = 3 if color_type == 2 else 4
    stride = width * bpp
    raw = zlib.decompress(compressed)
    rows, prev = [], bytearray(stride)

    def paeth(a, b, c):
        p = a + b - c
        pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
        return a if pa <= pb and pa <= pc else b if pb <= pc else c

    offset = 0
    for _ in range(height):
        f = raw[offset]
        scan = bytearray(raw[offset + 1 : offset + 1 + stride])
        offset += stride + 1
        for i in range(stride):
            left = scan[i - bpp] if i >= bpp else 0
            up = prev[i]
            upper_left = prev[i - bpp] if i >= bpp else 0
            if f == 1:
                scan[i] = (scan[i] + left) & 255
            elif f == 2:
                scan[i] = (scan[i] + up) & 255
            elif f == 3:
                scan[i] = (scan[i] + ((left + up) // 2)) & 255
            elif f == 4:
                scan[i] = (scan[i] + paeth(left, up, upper_left)) & 255
            elif f != 0:
                raise ValueError(f"Unsupported PNG filter {f}")
        rows.append(scan)
        prev = scan
    if bpp == 3:
        return width, height, b"".join(rows)
    rgb = bytearray(width * height * 3)
    j = 0
    for row in rows:
        for i in range(0, len(row), 4):
            rgb[j : j + 3] = row[i : i + 3]
            j += 3
    return width, height, bytes(rgb)


def pdf_escape(value: str) -> bytes:
    return value.encode("ascii", "replace").replace(b"\\", b"\\\\").replace(b"(", b"\\(").replace(b")", b"\\)")


objects = []


def add_obj(data: bytes) -> int:
    objects.append(data)
    return len(objects)


catalog_id = add_obj(b"")
pages_id = add_obj(b"")
font_id = add_obj(b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")
page_ids = []

for index, (filename, heading, caption) in enumerate(PAGES, 1):
    image_path = SCREENSHOTS / filename
    width, height, pixels = read_png(image_path)
    image_data = zlib.compress(pixels, 6)
    image_id = add_obj(
        f"<< /Type /XObject /Subtype /Image /Width {width} /Height {height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode /Length {len(image_data)} >>\nstream\n".encode()
        + image_data
        + b"\nendstream"
    )
    image_h = 630
    image_w = image_h * width / height
    image_x = (612 - image_w) / 2
    content = bytearray()
    content.extend(b"0.965 0.976 0.957 rg 0 0 612 792 re f\n")
    content.extend(b"0.122 0.408 0.294 rg 0 720 612 72 re f\n")
    content.extend(b"1 1 1 rg\nBT /F1 21 Tf 42 755 Td (LAPORAN UAS  |  RASA LOKAL) Tj ET\n")
    content.extend(b"0.12 0.16 0.13 rg\n")
    content.extend(b"BT /F1 15 Tf 42 690 Td (" + pdf_escape(heading) + b") Tj ET\n")
    content.extend(b"BT /F1 10 Tf 42 672 Td (" + pdf_escape(caption) + b") Tj ET\n")
    content.extend(f"0.72 0.78 0.73 RG 1 w {image_x-2:.2f} 68 {image_w+4:.2f} {image_h+4} re S\n".encode())
    content.extend(f"q {image_w:.2f} 0 0 {image_h} {image_x:.2f} 70 cm /Im0 Do Q\n".encode())
    content.extend(f"BT /F1 9 Tf 42 36 Td (Screenshot {index} dari 5  |  Aplikasi mobile katalog UMKM) Tj ET\n".encode())
    content_id = add_obj(f"<< /Length {len(content)} >>\nstream\n".encode() + bytes(content) + b"endstream")
    page_id = add_obj(
        f"<< /Type /Page /Parent {pages_id} 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 {font_id} 0 R >> /XObject << /Im0 {image_id} 0 R >> >> /Contents {content_id} 0 R >>".encode()
    )
    page_ids.append(page_id)

objects[catalog_id - 1] = f"<< /Type /Catalog /Pages {pages_id} 0 R >>".encode()
objects[pages_id - 1] = f"<< /Type /Pages /Count {len(page_ids)} /Kids [{' '.join(f'{p} 0 R' for p in page_ids)}] >>".encode()

pdf = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
offsets = [0]
for number, obj in enumerate(objects, 1):
    offsets.append(len(pdf))
    pdf.extend(f"{number} 0 obj\n".encode() + obj + b"\nendobj\n")
xref = len(pdf)
pdf.extend(f"xref\n0 {len(objects)+1}\n0000000000 65535 f \n".encode())
for offset in offsets[1:]:
    pdf.extend(f"{offset:010d} 00000 n \n".encode())
pdf.extend(f"trailer\n<< /Size {len(objects)+1} /Root {catalog_id} 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode())
OUTPUT.write_bytes(pdf)
print(f"Created {OUTPUT} ({len(page_ids)} pages, {len(pdf):,} bytes)")
