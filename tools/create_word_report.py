"""Generate an editable UAS report in Word format with app screenshots."""
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.shared import Cm, Inches, Pt, RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "screenshots"
OUTPUT = ROOT / "Laporan_UAS_Rasa_Lokal_M_Adira_2405050.docx"

doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Cm(21), Cm(29.7)
sec.top_margin, sec.bottom_margin = Cm(2.5), Cm(2.5)
sec.left_margin, sec.right_margin = Cm(4), Cm(3)
sec.header_distance, sec.footer_distance = Cm(1.25), Cm(1.25)

styles = doc.styles
normal = styles["Normal"]
normal.font.name = "Times New Roman"
normal.font.size = Pt(12)
normal._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
normal.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
normal.paragraph_format.line_spacing = 1.5
normal.paragraph_format.space_after = Pt(0)
normal.paragraph_format.first_line_indent = Cm(1.25)
for name in ("Title", "Heading 1", "Heading 2", "Heading 3"):
    s = styles[name]
    s.font.name = "Times New Roman"
    s._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    s.font.color.rgb = RGBColor(0, 0, 0)
styles["Heading 1"].font.size = Pt(14)
styles["Heading 1"].font.bold = True
styles["Heading 1"].paragraph_format.alignment = WD_ALIGN_PARAGRAPH.CENTER
styles["Heading 1"].paragraph_format.keep_with_next = True
styles["Heading 1"].paragraph_format.space_before = Pt(0)
styles["Heading 1"].paragraph_format.space_after = Pt(12)
styles["Heading 2"].font.size = Pt(12)
styles["Heading 2"].font.bold = True
styles["Heading 2"].paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT
styles["Heading 2"].paragraph_format.keep_with_next = True
styles["Heading 2"].paragraph_format.space_before = Pt(10)
styles["Heading 2"].paragraph_format.space_after = Pt(4)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_text(cell, text, bold=False, color=None, size=10):
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.first_line_indent = Cm(0)
    p.paragraph_format.line_spacing = 1.0
    p.paragraph_format.space_after = Pt(0)
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    run = p.add_run(str(text))
    run.bold = bold
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    if color:
        run.font.color.rgb = RGBColor(*color)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


def table(headers, rows, widths=None):
    t = doc.add_table(rows=1, cols=len(headers))
    t.style = "Table Grid"
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    for i, h in enumerate(headers):
        set_cell_text(t.rows[0].cells[i], h, bold=True, color=(255, 255, 255))
        set_cell_shading(t.rows[0].cells[i], "1F684B")
    for row in rows:
        cells = t.add_row().cells
        for i, value in enumerate(row):
            set_cell_text(cells[i], value)
    if widths:
        for row in t.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Cm(width)
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return t


def para(text="", *, bold_lead=None, align=None, indent=True, italic=False):
    p = doc.add_paragraph()
    if align is not None:
        p.alignment = align
    if not indent:
        p.paragraph_format.first_line_indent = Cm(0)
    if bold_lead and text.startswith(bold_lead):
        p.add_run(bold_lead).bold = True
        p.add_run(text[len(bold_lead):])
    else:
        r = p.add_run(text)
        r.italic = italic
    return p


def bullet(text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.left_indent = Cm(1.25)
    p.paragraph_format.first_line_indent = Cm(-0.5)
    p.paragraph_format.line_spacing = 1.5
    p.add_run(text)
    return p


def chapter(title):
    doc.add_page_break()
    p = doc.add_paragraph(style="Heading 1")
    p.add_run(title)


def sub(title):
    doc.add_paragraph(title, style="Heading 2")


def caption(text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.first_line_indent = Cm(0)
    p.paragraph_format.space_after = Pt(8)
    r = p.add_run(text)
    r.italic = True
    r.font.size = Pt(10)


def screenshot(filename, title, description, number):
    doc.add_page_break()
    h = doc.add_paragraph(style="Heading 2")
    h.alignment = WD_ALIGN_PARAGRAPH.CENTER
    h.add_run(title)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.first_line_indent = Cm(0)
    p.paragraph_format.space_after = Pt(5)
    img = p.add_run()
    img.add_picture(str(SHOTS / filename), width=Inches(3.55))
    caption(f"Gambar {number}. {description}")
    p2 = doc.add_paragraph(description)
    p2.paragraph_format.first_line_indent = Cm(1.25)


def page_field(paragraph):
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    paragraph.paragraph_format.first_line_indent = Cm(0)
    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = " PAGE "
    separate = OxmlElement("w:fldChar")
    separate.set(qn("w:fldCharType"), "separate")
    text = OxmlElement("w:t")
    text.text = "1"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    for el in (begin, instr, separate, text, end):
        run._r.append(el)


page_field(sec.footer.paragraphs[0])

# Sampul
for _ in range(2):
    doc.add_paragraph()
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.first_line_indent = Cm(0)
r = p.add_run("LAPORAN UJIAN AKHIR SEMESTER")
r.bold = True
r.font.size = Pt(16)
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.first_line_indent = Cm(0)
r = p.add_run("RANCANG BANGUN APLIKASI KATALOG PRODUK UMKM\nRASA LOKAL BERBASIS ANDROID")
r.bold = True
r.font.size = Pt(14)
for _ in range(3):
    doc.add_paragraph()
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.first_line_indent = Cm(0)
p.add_run("Disusun untuk memenuhi tugas Ujian Akhir Semester\n\n").bold = False
p.add_run("Disusun oleh:\n").bold = True
p.add_run("M. ADIRA\nNIM 2405050")
for _ in range(5):
    doc.add_paragraph()
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.first_line_indent = Cm(0)
p.add_run("PROGRAM STUDI ILMU KOMPUTER\n2026")

# Kata pengantar
doc.add_page_break()
doc.add_paragraph("KATA PENGANTAR", style="Heading 1")
para("Puji syukur ke hadirat Tuhan Yang Maha Esa karena laporan Ujian Akhir Semester yang berjudul “Rancang Bangun Aplikasi Katalog Produk UMKM Rasa Lokal Berbasis Android” ini dapat disusun. Laporan ini menjelaskan proses perancangan, implementasi, dan pemeriksaan fungsi aplikasi katalog produk menggunakan Flutter.")
para("Aplikasi Rasa Lokal menyediakan katalog produk usaha lokal dengan fitur masuk dan pendaftaran lokal, pencarian, penyaringan kategori, detail produk, serta pengelolaan data produk. Data katalog disimpan pada perangkat menggunakan SharedPreferences sehingga dapat dibuka kembali pada perangkat yang sama.")
para("Penulis menyadari laporan ini masih dapat dikembangkan. Saran dan masukan yang membangun diharapkan dapat membantu penyempurnaan aplikasi maupun laporan ini. Semoga laporan ini bermanfaat bagi pembaca.")
p = doc.add_paragraph("Desember 2026\n\nPenulis,\n\n\nM. Adira")
p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
p.paragraph_format.first_line_indent = Cm(0)

# Daftar isi
doc.add_page_break()
doc.add_paragraph("DAFTAR ISI", style="Heading 1")
for item in [
    "KATA PENGANTAR", "DAFTAR ISI", "BAB I PENDAHULUAN", "1.1 Latar Belakang",
    "1.2 Rumusan Masalah", "1.3 Tujuan", "1.4 Manfaat", "BAB II LANDASAN TEORI",
    "2.1 Aplikasi Mobile", "2.2 Flutter dan Dart", "2.3 CRUD", "2.4 Penyimpanan Lokal",
    "BAB III ANALISIS DAN PERANCANGAN", "3.1 Analisis Kebutuhan", "3.2 Rancangan Navigasi",
    "3.3 Rancangan Data", "3.4 Perangkat dan Teknologi", "BAB IV IMPLEMENTASI DAN PEMBAHASAN",
    "4.1 Implementasi Halaman", "4.2 Pengujian Fungsional", "BAB V PENUTUP",
    "5.1 Kesimpulan", "5.2 Saran", "DAFTAR PUSTAKA", "LAMPIRAN PETUNJUK MENJALANKAN APLIKASI",
]:
    p = doc.add_paragraph(item)
    p.paragraph_format.first_line_indent = Cm(0)
    p.paragraph_format.line_spacing = 1.15

# BAB I
chapter("BAB I\nPENDAHULUAN")
sub("1.1 Latar Belakang")
para("Perkembangan perangkat bergerak membuka peluang bagi pelaku usaha untuk menampilkan informasi produk melalui aplikasi yang mudah diakses. Katalog digital dapat menyajikan nama, kategori, harga, dan deskripsi produk dalam satu tempat. Pengelolaan katalog yang sederhana juga membantu pemilik usaha memperbarui informasi ketika produk berubah.")
para("Berdasarkan kebutuhan tersebut, dibuat aplikasi Rasa Lokal, yaitu aplikasi katalog produk UMKM berbasis Android. Aplikasi ini dikembangkan menggunakan Flutter dan menyediakan pengelolaan data produk secara lokal. Pengguna dapat menelusuri katalog, melihat detail, dan menjalankan operasi tambah, ubah, serta hapus.")
sub("1.2 Rumusan Masalah")
for x in ["Bagaimana merancang aplikasi katalog UMKM berbasis Android dengan Flutter?", "Bagaimana menerapkan fungsi pencarian, filter, dan pengelolaan data produk?", "Bagaimana menyimpan data agar tersedia kembali ketika aplikasi dibuka pada perangkat yang sama?"]:
    bullet(x)
sub("1.3 Tujuan")
for x in ["Membangun aplikasi katalog produk UMKM yang berjalan pada Android.", "Menerapkan navigasi antarlayar dan operasi CRUD pada data produk.", "Menerapkan penyimpanan lokal dan mendokumentasikan tampilan aplikasi."]:
    bullet(x)
sub("1.4 Manfaat")
para("Aplikasi ini menjadi media latihan pengembangan aplikasi mobile, penerapan formulir dan navigasi Flutter, serta pengelolaan data lokal. Dari sisi pengguna, aplikasi menyediakan cara yang ringkas untuk melihat dan memperbarui informasi produk contoh.")

# BAB II
chapter("BAB II\nLANDASAN TEORI")
sub("2.1 Aplikasi Mobile")
para("Aplikasi mobile adalah perangkat lunak yang dirancang untuk digunakan melalui perangkat bergerak seperti telepon pintar. Antarmuka perlu menyesuaikan ukuran layar, mendukung interaksi sentuh, dan memberi umpan balik yang jelas ketika pengguna melakukan tindakan.")
sub("2.2 Flutter dan Dart")
para("Flutter merupakan toolkit antarmuka lintas platform yang menggunakan bahasa pemrograman Dart. Antarmuka Flutter dibentuk dari widget. Pada aplikasi ini, widget Material digunakan untuk menyusun halaman, tombol, kartu produk, formulir, navigasi bawah, dan dialog konfirmasi. Dokumentasi Flutter menjadi acuan untuk pengembangan aplikasi dan widget [1].")
sub("2.3 Pengelolaan Data CRUD")
para("CRUD merupakan singkatan dari Create, Read, Update, dan Delete. Create menambahkan data, Read menampilkan data, Update mengubah data, dan Delete menghapus data. Keempat operasi diterapkan pada katalog produk agar data dapat dikelola melalui antarmuka aplikasi.")
sub("2.4 Penyimpanan Lokal")
para("Paket shared_preferences menyediakan penyimpanan pasangan kunci dan nilai sederhana pada platform perangkat. Dalam Rasa Lokal, daftar produk diubah menjadi JSON dan disimpan sebagai String pada kunci products. Data dibaca kembali saat aplikasi dimulai. Mekanisme ini cocok untuk contoh dan data sederhana, bukan untuk penyimpanan kritis atau sinkronisasi antarpengguna [2].")
sub("2.5 Android dan Emulator")
para("Emulator Android menyediakan perangkat virtual untuk menjalankan dan memeriksa aplikasi tanpa perangkat fisik. Aplikasi ini dibangun sebagai APK rilis dan dapat dijalankan pada emulator atau perangkat Android yang kompatibel.")

# BAB III
chapter("BAB III\nANALISIS DAN PERANCANGAN")
sub("3.1 Analisis Kebutuhan")
para("Aplikasi dirancang untuk satu pengguna yang mengelola katalog pada perangkat lokal. Akun demo membantu membuka aplikasi, sedangkan pendaftaran lokal dapat menyimpan satu set kredensial pada perangkat.")
table(["Jenis", "Kebutuhan"], [
    ("Fungsional", "Masuk/daftar lokal, melihat katalog, mencari produk, memfilter kategori, melihat detail, menambah produk, mengubah produk, menghapus produk, dan keluar dari aplikasi."),
    ("Validasi", "Nama dan deskripsi wajib diisi; email harus memiliki format valid; harga harus angka lebih dari nol; kata sandi pendaftaran minimal enam karakter."),
    ("Nonfungsional", "Antarmuka dapat digunakan dengan sentuhan pada layar Android; data katalog tetap tersedia setelah aplikasi dibuka kembali pada perangkat yang sama."),
])
sub("3.2 Rancangan Navigasi")
table(["Halaman", "Aksi", "Tujuan"], [
    ("Login", "Masuk demo, masuk dengan akun lokal, atau beralih ke pendaftaran", "Beranda"),
    ("Beranda", "Cari, filter, tambah, ketuk kartu, atau pilih menu produk", "Detail atau Formulir"),
    ("Detail Data", "Ubah atau hapus produk", "Formulir ubah atau kembali ke Beranda"),
    ("Tambah/Edit Data", "Isi data lalu simpan atau kembali", "Beranda / Detail"),
    ("Profil", "Lihat nama dan jumlah produk; keluar", "Login"),
])
para("Navigasi utama berada pada bilah bawah Beranda dan Profil. Detail serta formulir dibuka melalui rute halaman. Setelah penyimpanan berhasil, data diperbarui pada daftar katalog dan ditulis ke penyimpanan lokal.")
sub("3.3 Rancangan Data Produk")
table(["Atribut", "Tipe", "Keterangan"], [
    ("name", "String", "Nama produk"), ("category", "String", "Makanan, Minuman, atau Camilan"),
    ("price", "Integer", "Harga produk dalam rupiah"), ("description", "String", "Deskripsi produk"),
    ("emoji", "String", "Ikon visual produk yang dipilih"),
])
para("Objek Product menyediakan konversi ke dan dari JSON. Daftar objek tersebut diserialisasi ke satu nilai String SharedPreferences dengan kunci products. Produk awal contoh dimuat ketika kunci tersebut belum pernah tersimpan.")
sub("3.4 Perangkat dan Teknologi")
table(["Komponen", "Keterangan"], [
    ("Bahasa", "Dart"), ("Framework", "Flutter"), ("Penyimpanan", "shared_preferences"),
    ("IDE", "Visual Studio Code"), ("Target", "Android melalui emulator atau perangkat fisik"),
])

# BAB IV
chapter("BAB IV\nIMPLEMENTASI DAN PEMBAHASAN")
sub("4.1 Implementasi Halaman")
para("Antarmuka menggunakan warna hijau sebagai warna utama dan komponen Material. Lima halaman utama ditampilkan pada Gambar 1 sampai Gambar 5. Screenshot berikut diambil dari aplikasi yang berjalan pada emulator Android.")
screenshot("01-login.png", "4.1.1 Halaman Login", "Halaman login menyediakan validasi email dan kata sandi, pendaftaran akun lokal, tampilan kata sandi, dan pengisian akun demo.", 1)
screenshot("02-beranda.png", "4.1.2 Halaman Beranda", "Beranda menampilkan kartu produk, pencarian berdasarkan nama/kategori/deskripsi, filter kategori, tombol tambah, serta menu tindakan produk.", 2)
screenshot("03-detail.png", "4.1.3 Halaman Detail Data", "Halaman detail menampilkan informasi produk dan menyediakan tindakan untuk mengubah atau menghapus data.", 3)
screenshot("04-tambah-edit.png", "4.1.4 Halaman Tambah/Edit Data", "Formulir produk berisi pilihan ikon dan kategori, nama, harga, serta deskripsi. Validasi memastikan data wajib diisi dan harga lebih dari nol.", 4)
screenshot("05-profil.png", "4.1.5 Halaman Profil", "Halaman profil menampilkan nama pengguna, jumlah produk, informasi penyimpanan lokal, dan tombol keluar.", 5)
sub("4.2 Pengujian Fungsional")
para("Pemeriksaan dilakukan secara manual dengan menjalankan aplikasi pada emulator Android. Pengujian berfokus pada respons antarmuka terhadap tindakan pengguna dan perubahan data yang terlihat pada katalog.")
table(["No.", "Skenario", "Hasil yang diharapkan", "Hasil"], [
    ("1", "Masuk dengan akun demo", "Beranda terbuka", "Sesuai"),
    ("2", "Buka pendaftaran dan validasi input", "Formulir pendaftaran dapat digunakan", "Sesuai"),
    ("3", "Tambah produk dengan harga 18.000", "Produk tersimpan dan muncul pada katalog", "Sesuai"),
    ("4", "Buka kartu produk", "Detail sesuai dengan produk terpilih", "Sesuai"),
    ("5", "Ubah nama produk", "Nama baru tampil pada katalog", "Sesuai"),
    ("6", "Cari kata pada katalog", "Daftar menyaring produk yang cocok", "Sesuai"),
    ("7", "Hapus produk dan konfirmasi", "Produk hilang dari katalog", "Sesuai"),
    ("8", "Buka Profil dan keluar", "Profil terbuka dan pengguna kembali ke Login", "Sesuai"),
])
para("Pemeriksaan statis menggunakan flutter analyze lib/main.dart tidak menemukan masalah pada berkas utama. APK rilis berhasil dibuat untuk Android. Hasil pengujian tersebut menunjukkan alur inti aplikasi berfungsi pada emulator yang digunakan.")
sub("4.3 Penyimpanan dan Batasan")
para("Data produk disimpan secara lokal pada ruang privat aplikasi Android dan dapat dilihat kembali melalui halaman Beranda. Data tidak otomatis tersinkronisasi ke cloud atau perangkat lain. Penghapusan data aplikasi atau uninstall dapat menghilangkan data lokal. Fitur login pada versi ini merupakan demonstrasi lokal dan bukan autentikasi server untuk penggunaan produksi.")

# BAB V
chapter("BAB V\nPENUTUP")
sub("5.1 Kesimpulan")
para("Aplikasi Rasa Lokal berhasil dirancang dan dibangun sebagai katalog produk UMKM berbasis Android menggunakan Flutter. Aplikasi memuat lima halaman utama, yaitu Login, Beranda, Detail Data, Tambah/Edit Data, dan Profil. Navigasi, pencarian, filter kategori, serta CRUD produk telah diterapkan.")
para("Data produk disimpan secara lokal menggunakan shared_preferences dengan serialisasi JSON. Pengguna dapat menambah, melihat, mengubah, dan menghapus produk dari dalam aplikasi. Aplikasi rilis dapat dibangun menjadi APK dan dijalankan di emulator Android.")
sub("5.2 Saran")
for x in [
    "Menggunakan basis data terstruktur jika jumlah produk berkembang dan diperlukan relasi data yang lebih kompleks.",
    "Menambahkan sinkronisasi cloud, autentikasi yang aman, dan pencadangan agar data tersedia lintas perangkat.",
    "Menambahkan unggah foto produk, kategori yang dapat dikelola, dan pengujian pada berbagai ukuran perangkat.",
]:
    bullet(x)

# Daftar pustaka
chapter("DAFTAR PUSTAKA")
for entry in [
    "Flutter. (2026). Flutter documentation. https://docs.flutter.dev/learn",
    "Flutter. (2026). Store key-value data on disk. Flutter documentation. https://docs.flutter.dev/cookbook/persistence/key-value",
    "Flutter Community. (2026). shared_preferences package. pub.dev. https://pub.dev/packages/shared_preferences",
    "Google. (2026). Build and run your app. Android Developers. https://developer.android.com/studio/run",
]:
    p = doc.add_paragraph(entry)
    p.paragraph_format.left_indent = Cm(1.25)
    p.paragraph_format.first_line_indent = Cm(-1.25)

# Lampiran langkah menjalankan
chapter("LAMPIRAN\nPETUNJUK MENJALANKAN APLIKASI")
para("Persiapan: pasang Flutter SDK, Android SDK, serta ekstensi Flutter dan Dart pada Visual Studio Code. Buka folder proyek uas-mobile-NIM di VS Code dan siapkan emulator atau perangkat Android dengan USB debugging.")
para("Langkah menjalankan dari terminal VS Code:", indent=False)
for command in ["flutter pub get", "flutter doctor", "flutter devices", "flutter run"]:
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(1.25)
    p.paragraph_format.first_line_indent = Cm(0)
    r = p.add_run(command)
    r.font.name = "Consolas"
    r.font.size = Pt(10)
para("Akun demo: demo@rasalokal.id dengan kata sandi 123456. Untuk membuat APK rilis, jalankan flutter build apk --release. Berkas APK yang disertakan dalam pengumpulan bernama Rasa-Lokal.apk.")

# Metadata and save
doc.core_properties.title = "Laporan UAS Rasa Lokal"
doc.core_properties.subject = "Aplikasi Katalog Produk UMKM Berbasis Android"
doc.core_properties.author = "M. Adira - 2405050"
doc.core_properties.keywords = "Flutter, Android, katalog UMKM, CRUD"
doc.save(OUTPUT)
print(f"Created {OUTPUT} ({OUTPUT.stat().st_size:,} bytes)")
