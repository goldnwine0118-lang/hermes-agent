# OSINT pada Super Hermes

## Peta alur kerja

```mermaid
flowchart TD
    A["Permintaan pemilik"] --> B{"Sumber data"}
    B --> P["Tempat publik atau berita"]
    B --> F["Foto, nomor atau NIK"]
    B --> O["Proyek organisasi"]
    B --> D["Perangkat yang berbagi lokasi"]
    P --> S["OpenStreetMap atau GDELT"]
    F --> L["ExifTool, phonenumbers atau cek format lokal"]
    O --> R["OpenRefine privat"]
    D --> T["OwnTracks privat"]
    S --> V["Catat sumber dan waktu"]
    L --> V
    R --> V
    T --> V
    V --> H["Laporan dengan status verifikasi"]
```

## Integrasi

| Sumber | Cara Hermes mengaksesnya | Prasyarat |
|---|---|---|
| [OSM MCP](https://github.com/ni-c/osm-mcp) | MCP lokal melalui stdio, enam alat dalam preset essential | Akses internet ke layanan peta publik |
| [ExifTool](https://github.com/exiftool/exiftool) | `hermes-osint photo FILE` | Berkas foto asli yang dapat dibaca Hermes |
| [GDELT](https://github.com/alex9smith/gdelt-doc-api) | `timeout 40 hermes-osint news 'banjir Jakarta'` | API berita publik dapat dijangkau |
| [phonenumbers](https://github.com/daviddrysdale/python-phonenumbers) | `hermes-osint phone < nomor.txt` | Satu nomor per pemanggilan, diproses lokal |
| [OpenRefine](https://github.com/OpenRefine/OpenRefine) | `hermes-osint refine` | Layanan privat dan ID proyek yang sudah disiapkan untuk rekonsiliasi organisasi |
| [OwnTracks Recorder](https://github.com/owntracks/recorder) | `hermes-osint own-device` | Recorder privat dan aplikasi perangkat yang mengirim posisi atas pilihan pemilik |
| Format NIK | `hermes-osint nik-format < nik.txt` | Lokal, tanpa koneksi ke Dukcapil. Hasil hanya menyatakan apakah input terdiri dari 16 digit |

Untuk dua layanan privat, masukkan variabel berikut ke file `.env` pada host Compose atau ke Environment layanan Render. Gunakan URL HTTPS dasar yang dapat dijangkau container. Variabel token opsional digunakan untuk proxy yang menerima bearer token. Untuk OpenRefine, tetapkan proyek berisi data publik yang memang boleh dibaca Hermes. Untuk OwnTracks, tetapkan satu pasangan pengguna dan perangkat yang telah didaftarkan di Recorder. Adapter mengembalikan posisi terakhir beserta waktu laporan dan menolak rekaman dengan identitas berbeda.

```dotenv
OPENREFINE_URL=
OPENREFINE_PROJECT=
OPENREFINE_TOKEN=
OWNTRACKS_URL=
OWNTRACKS_USER=
OWNTRACKS_DEVICE=
OWNTRACKS_TOKEN=
```

Instalasi baru mendapatkan entri MCP pada kedua profil. Untuk instalasi yang sudah memiliki konfigurasi, salin hanya entri `mcp_servers.osm` dari `hermes/config.free.yaml` ke bagian `mcp_servers` di `data/config.yaml` lalu jalankan ulang gateway. Konfigurasi pribadi dan sesi lama tetap berada di volume yang sama.

## Dari GitHub menuju deployment

```mermaid
flowchart TD
    PR["Pull request"] --> CI["Validasi profil dan Compose"]
    CI --> Build["Bangun image Hermes OSINT"]
    Build --> Test["Uji gateway, autentikasi, MCP dan adapter"]
    Test --> Merge["Merge ke main bila lulus"]
    Merge --> Target{"Target"}
    Target --> Local["Host Docker yang sudah dimiliki"]
    Target --> Render["Render Blueprint privat"]
    Local --> Boot["Jalankan scripts/bootstrap.sh"]
    Render --> Gate["Billing, OpenRouter key dan persetujuan sync"]
    Gate --> Start["Deploy dengan disk persisten"]
    Boot --> Check["Periksa health dan lakukan uji sumber langsung"]
    Start --> Check
```

Pada host Docker, jalankan `./scripts/bootstrap.sh`, `./scripts/smoke-test.sh`, dan `docker compose exec -T hermes hermes-osint check`. Pada Render gunakan shell layanan untuk menjalankan `hermes-osint check` dan `hermes mcp list`. Uji pencarian satu tempat publik serta satu berita. Untuk layanan privat lakukan uji langsung dengan proyek dan perangkat yang disetujui. Pengujian CI menggunakan data contoh, tanpa meminta lokasi perangkat atau mengirim nomor asli.
