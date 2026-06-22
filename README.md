# 🔍 Automated Network Discovery & Service Scanner

Script Bash untuk melakukan **host discovery** dan **service scanning** pada jaringan menggunakan `nmap`. Cocok digunakan untuk kebutuhan audit jaringan internal, dokumentasi infrastruktur, atau penetration testing yang telah mendapat izin.

---

## ✨ Fitur

- ✅ **Ping Sweep** — Mendeteksi host mana yang **UP** dan **DOWN** di seluruh subnet
- ✅ **Validasi Input** — Memvalidasi format IP tunggal maupun CIDR secara otomatis
- ✅ **Service & Port Scan** *(opsional)* — Mendeteksi port terbuka dan versi layanan pada host yang aktif
- ✅ **Output Terorganisir** — Semua hasil disimpan dalam folder bertimestamp agar tidak tertimpa
- ✅ **Ringkasan Akhir** — Menampilkan rekap jumlah host UP/DOWN dan durasi scan
- ✅ **Warna Terminal** — Output berwarna untuk kemudahan membaca hasil

---

## ⚙️ Persyaratan

| Kebutuhan | Keterangan |
|-----------|------------|
| OS | Linux / macOS |
| Shell | Bash 4.0+ |
| Tool | `nmap` |

### Install nmap

```bash
# Debian / Ubuntu
sudo apt install nmap

# RHEL / CentOS / Fedora
sudo yum install nmap

# macOS (Homebrew)
brew install nmap
```

---

## 🚀 Cara Penggunaan

### 1. Clone / Download script

```bash
git clone https://github.com/username/network-scanner.git
cd network-scanner
```

### 2. Beri izin eksekusi

```bash
chmod +x scanning_port.sh
```

### 3. Jalankan script

```bash
sudo ./scanning_port.sh
```

> **Catatan:** `sudo` diperlukan agar nmap dapat menjalankan raw packet (SYN scan).

---

## 📋 Contoh Penggunaan

```
==================================================================
       AUTOMATED NETWORK DISCOVERY & SERVICE SCANNER
       Author: Hongmat  |  Version: 2.0
==================================================================

Pilih jenis target yang ingin di-scan:
  1) IP Tunggal   (contoh: 10.130.12.5)
  2) IP Segmen    (contoh: 10.130.12.0/22)

[?] Masukkan pilihan (1/2): 2
[?] Masukkan IP Segmen (CIDR): 10.130.12.0/22
[?] Jalankan Service & Port Scan pada host UP? (y/N): y
```

### Contoh hasil folder output

```
hasil_scan_10.130.12.0_22_20250610_093012/
├── discovery_raw.gnmap   # Raw output nmap (grepable)
├── hosts_up.txt          # Daftar IP yang aktif
├── hosts_down.txt        # Daftar IP yang tidak aktif
├── services_open.txt     # Hasil service scan (human-readable)
└── services_open.xml     # Hasil service scan (format XML)
```

---

## 📁 Penjelasan File Output

| File | Keterangan |
|------|------------|
| `discovery_raw.gnmap` | Output mentah nmap dalam format grepable |
| `hosts_up.txt` | Daftar semua IP yang **aktif** (satu IP per baris) |
| `hosts_down.txt` | Daftar semua IP yang **tidak aktif** |
| `services_open.txt` | Hasil port & service scan dalam format teks |
| `services_open.xml` | Hasil port & service scan dalam format XML |

---

## 🔒 Disclaimer

> Script ini dibuat untuk keperluan **audit jaringan yang sah** dan **pengelolaan infrastruktur internal**.  
> Penggunaan tool ini **tanpa izin** terhadap jaringan pihak lain adalah **ilegal**.  
> Penulis tidak bertanggung jawab atas penyalahgunaan script ini.

---

## 👤 Author

**AlgiA3**

---

## 📄 Lisensi

[MIT License](LICENSE)
