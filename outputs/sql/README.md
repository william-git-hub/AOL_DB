# SQL proyek logistik

Urutan pemakaian pada database/tabel baru yang kosong:

1. `create.sql`: membuat database `vengers` dan 15 tabel mengikuti DDL aplikasi, kemudian dua trigger untuk pencatatan activity log otomatis.
2. `insert.sql`: memasukkan 91 baris sesuai [workbook terbaru](../excel/AOL_DB_NORMALISASI_FINAL.xlsx), dengan ID eksplisit, SQL NULL, dan urutan dependensi FK. Logging otomatis dinonaktifkan hanya pada sesi impor, kemudian diaktifkan kembali setelah COMMIT agar lima log sampel tidak terduplikasi.

`column_mapping.csv` memetakan label Excel/ERD ke kolom SQL. Contohnya, `medicine_id` pada entitas MEDICINE menjadi `medicine.id`, dan `status_id` pada ORDER_ITEM menjadi `order_item.status`.

Skrip tidak menghapus data tabel. CREATE IF NOT EXISTS tidak memigrasikan tabel existing, dan INSERT bukan skrip untuk dijalankan ulang pada data yang sudah ada. CREATE membuat ulang hanya dua trigger milik proyek. Database utama sudah memakai data final dan kedua trigger sudah terpasang; tidak perlu menjalankan ulang kedua file pada database aktif.

Struktur tetap 15 tabel, 66 kolom, dan 16 FK; kode aplikasi dan age tidak diubah untuk penambahan trigger. Jumlah baris activity_log akan bertambah selama aplikasi berjalan, sedangkan Excel tetap merepresentasikan snapshot seed. Validasi file tersedia pada validasi SQL (di dalam arsip bahan pengerjaan); hasil 31 pengujian trigger dan alur API tersedia pada laporan trigger (di dalam arsip bahan pengerjaan).

[ERD VPP](../erd/ERD_LOGISTIK.vpp) memakai bentuk serta warna default Visual Paradigm. Tipe internal VP `integer`, `tinyint(1)`, dan `clob` masing-masing mewakili INT, BOOLEAN, dan TEXT pada SQL asli. Nullability mengikuti DDL aplikasi. Catatan normalisasi dan risiko aplikasi tetap tersedia pada laporan audit (di dalam arsip bahan pengerjaan).
