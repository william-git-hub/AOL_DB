# VENGERS

Aplikasi simulasi distribusi obat dengan aplikasi desktop untuk dispatcher dan kurir, serta dashboard web untuk pemantauan.

## Persiapan

Untuk menjalankan di Windows, siapkan:

- Git.
- Node.js 22 dan npm.
- Rust dan Cargo.
- MySQL atau MariaDB.
- Visual Studio Build Tools dengan **Desktop development with C++**.
- Microsoft Edge WebView2 Runtime untuk aplikasi desktop.

## 1. Clone repository

```powershell
git clone https://github.com/william-git-hub/AOL_DB.git
cd AOL_DB
```

## 2. Siapkan database

Aktifkan MySQL, lalu jalankan kedua file berikut secara berurutan melalui phpMyAdmin atau MySQL Workbench:

1. `outputs/sql/create.sql`
2. `outputs/sql/insert.sql`

Database bernama **vengers** akan dibuat dan diisi data awal. Jalankan INSERT hanya pada tabel kosong agar data tidak duplikat.

Koneksi database berada di:

```text
APP (code)/quiz_app/app/server/src/database/db.rs
```

Konfigurasi bawaan menggunakan user `root`, password kosong, dan port `3306`.

```rust
let url = "mysql://root:@localhost:3306/vengers";
```

Sesuaikan user, password, atau port jika konfigurasi MySQL di komputer berbeda.

## 3. Jalankan backend

Buka terminal dari folder utama repository:

```powershell
cd "APP (code)/quiz_app/app/server"
cargo run
```

Tunggu sampai muncul:

```text
Web server listening on http://127.0.0.1:3100
```

Biarkan terminal ini tetap berjalan.

## 4. Jalankan aplikasi desktop

Buka **terminal baru** dari folder utama repository:

```powershell
cd "APP (code)/quiz_app/app/desktop"
npm ci
npm run tauri dev
```

Jendela **VENGERS Logistics** akan terbuka. Gunakan jendela ini untuk dispatcher dan kurir.

Proses kompilasi pertama membutuhkan waktu lebih lama karena Rust mengunduh dan membangun dependensi.

## 5. Jalankan dashboard

Buka **terminal baru** dari folder utama repository:

```powershell
cd "APP (code)/quiz_app/app/server-dashboard"
npm ci
npm run dev -- --port 5173 --strictPort
```

Buka dashboard melalui browser:

```text
http://localhost:5173
```

## Menjalankan kembali

Setelah instalasi pertama, cukup aktifkan MySQL dan jalankan:

| Komponen | Perintah di folder masing-masing |
|---|---|
| Backend | `cargo run` |
| Desktop | `npm run tauri dev` |
| Dashboard | `npm run dev -- --port 5173 --strictPort` |

`npm ci` dan impor SQL tidak perlu diulang setiap kali menjalankan aplikasi.

## Kendala umum

- **Koneksi database gagal** — periksa apakah MySQL aktif dan konfigurasi `db.rs` sudah sesuai.
- **Port sudah digunakan** — pastikan port `3100`, `1420`, dan `5173` tersedia.
- **Desktop gagal dikompilasi** — periksa instalasi Rust, C++ Build Tools, dan WebView2.
- **Pickup atau delivery ditolak** — tunggu kurir berada dalam jarak maksimal **20 satuan peta** dari lokasi tujuan.

Selama backend berjalan, simulasi dapat mengubah stok, posisi kurir, pesanan, dan log. Untuk menghentikannya, tekan **Ctrl+C** pada terminal backend.
