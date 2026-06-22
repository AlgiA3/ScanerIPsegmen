#!/bin/bash

# =============================================================================
#   AUTOMATED NETWORK DISCOVERY & SERVICE SCANNER
#   Author  : AlgiA3
#   Version : 2.0
#   Tujuan  : Mendeteksi host aktif (UP/DOWN) pada jaringan, dengan opsi
#             tambahan untuk scan service & port pada host yang aktif.
# =============================================================================

# ─── Warna Terminal ──────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ─── Banner ──────────────────────────────────────────────────────────────────
echo -e "${CYAN}${BOLD}"
echo "=================================================================="
echo "       AUTOMATED NETWORK DISCOVERY & SERVICE SCANNER              "
echo "       Author: AlgiA3  |  Version: 2.0                          "
echo "=================================================================="
echo -e "${RESET}"

# ─── Cek Dependensi ──────────────────────────────────────────────────────────
if ! command -v nmap &>/dev/null; then
    echo -e "${RED}[-] ERROR: 'nmap' tidak ditemukan. Silakan install terlebih dahulu.${RESET}"
    echo "    Debian/Ubuntu : sudo apt install nmap"
    echo "    RHEL/CentOS   : sudo yum install nmap"
    exit 1
fi

# ─── Fungsi Validasi ─────────────────────────────────────────────────────────

# Validasi format IPv4 (contoh: 192.168.1.1)
validate_ip() {
    local ip="$1"
    local regex='^([0-9]{1,3}\.){3}[0-9]{1,3}$'
    if [[ $ip =~ $regex ]]; then
        IFS='.' read -r -a octets <<< "$ip"
        for octet in "${octets[@]}"; do
            if (( octet > 255 )); then return 1; fi
        done
        return 0
    fi
    return 1
}

# Validasi format CIDR (contoh: 192.168.1.0/24)
validate_cidr() {
    local cidr="$1"
    local ip="${cidr%/*}"
    local prefix="${cidr#*/}"
    if validate_ip "$ip" && [[ "$prefix" =~ ^[0-9]+$ ]] && (( prefix >= 0 && prefix <= 32 )); then
        return 0
    fi
    return 1
}

# ─── Pilihan Target ──────────────────────────────────────────────────────────
echo -e "${BOLD}Pilih jenis target yang ingin di-scan:${RESET}"
echo "  1) IP Tunggal   (contoh: 10.130.12.5)"
echo "  2) IP Segmen    (contoh: 10.130.12.0/22)"
echo ""
read -rp "[?] Masukkan pilihan (1/2): " PILIHAN

TARGET=""

if [[ "$PILIHAN" == "1" ]]; then
    read -rp "[?] Masukkan IP Tunggal: " TARGET
    if ! validate_ip "$TARGET"; then
        echo -e "${RED}[-] Format IP tidak valid: $TARGET${RESET}"
        exit 1
    fi

elif [[ "$PILIHAN" == "2" ]]; then
    read -rp "[?] Masukkan IP Segmen (CIDR): " TARGET
    if ! validate_cidr "$TARGET"; then
        echo -e "${RED}[-] Format CIDR tidak valid: $TARGET${RESET}"
        echo "    Contoh yang benar: 10.130.12.0/22"
        exit 1
    fi

else
    echo -e "${RED}[-] Pilihan tidak valid. Membatalkan proses.${RESET}"
    exit 1
fi

# ─── Opsi -Pn (Skip Ping / Treat All Hosts as Up) ───────────────────────────
echo ""
echo -e "${YELLOW}[i] Opsi -Pn: Melewati ping check, anggap semua host UP.${RESET}"
echo "    Gunakan jika target memblokir ICMP/ping (host tampak DOWN padahal UP)."
read -rp "[?] Aktifkan -Pn? (y/N): " USE_PN
USE_PN="${USE_PN,,}"

PN_FLAG=""
if [[ "$USE_PN" == "y" || "$USE_PN" == "yes" ]]; then
    PN_FLAG="-Pn"
    echo -e "${GREEN}[✓] -Pn diaktifkan.${RESET}"
else
    echo -e "${YELLOW}[i] -Pn tidak diaktifkan.${RESET}"
fi

# ─── Opsi Timing (-T) ────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}Pilih Timing Template untuk scan:${RESET}"
echo "  1) -T3  Normal     (aman, lebih lambat)"
echo "  2) -T4  Aggressive (cepat, direkomendasikan)"
echo "  3) -T5  Insane     (sangat cepat, bisa tidak akurat)"
read -rp "[?] Pilih timing (1/2/3) [default: 2]: " TIMING_PILIHAN

case "$TIMING_PILIHAN" in
    1) TIMING="-T3" ;;
    3) TIMING="-T5" ;;
    *) TIMING="-T4" ;;
esac
echo -e "${GREEN}[✓] Timing: $TIMING${RESET}"

# ─── Persiapan Output ────────────────────────────────────────────────────────
SAFE_TARGET=$(echo "$TARGET" | tr '/' '_')
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
OUTPUT_DIR="hasil_scan_${SAFE_TARGET}_${TIMESTAMP}"

mkdir -p "$OUTPUT_DIR"

START_TIME=$(date '+%Y-%m-%d %H:%M:%S')

echo ""
echo -e "${CYAN}==================================================================${RESET}"
echo -e "${BOLD}[*] Target         : $TARGET${RESET}"
echo -e "${BOLD}[*] Folder Laporan : $OUTPUT_DIR/${RESET}"
echo -e "${BOLD}[*] Waktu Mulai    : $START_TIME${RESET}"
echo -e "${CYAN}==================================================================${RESET}"
echo ""

# ─── TAHAP 1: Ping Sweep / Host Discovery ────────────────────────────────────
echo -e "${YELLOW}[*] Tahap 1: Ping Sweep — Mendeteksi Host UP & DOWN...${RESET}"
echo "    (Mohon tunggu, Nmap sedang memindai target...)"
echo ""

# -sn  : Ping scan (tidak scan port)
# -v   : Verbose agar nmap menampilkan host DOWN
# --host-timeout: timeout per host agar tidak terlalu lama
# -oG  : Output grepable untuk di-parsing
nmap -sn -v --host-timeout 5s $PN_FLAG "$TARGET" -oG "$OUTPUT_DIR/discovery_raw.gnmap" 2>/dev/null

# Parsing hasil
grep "Status: Up"   "$OUTPUT_DIR/discovery_raw.gnmap" | awk '{print $2}' | sort -V > "$OUTPUT_DIR/hosts_up.txt"
grep "Status: Down" "$OUTPUT_DIR/discovery_raw.gnmap" | awk '{print $2}' | sort -V > "$OUTPUT_DIR/hosts_down.txt"

TOTAL_UP=$(wc -l < "$OUTPUT_DIR/hosts_up.txt")
TOTAL_DOWN=$(wc -l < "$OUTPUT_DIR/hosts_down.txt")
TOTAL_HOST=$(( TOTAL_UP + TOTAL_DOWN ))

# ─── Tampilkan Hasil Host Discovery ─────────────────────────────────────────
echo ""
echo -e "${CYAN}==================================================================${RESET}"
echo -e "${BOLD}         [ APPENDIX EVIDENCE: HOST STATUS REPORT ]               ${RESET}"
echo -e "${CYAN}==================================================================${RESET}"
echo ""

echo -e "${GREEN}[>] HOSTS UP ($TOTAL_UP Aktif) :${RESET}"
echo "------------------------------------------------------------------"
if [[ "$TOTAL_UP" -gt 0 ]]; then
    cat "$OUTPUT_DIR/hosts_up.txt" | xargs -n 4 | column -t
else
    echo "    Tidak ada host yang aktif."
fi

echo ""
echo -e "${RED}[>] HOSTS DOWN ($TOTAL_DOWN Tidak Aktif) :${RESET}"
echo "------------------------------------------------------------------"
if [[ "$TOTAL_DOWN" -gt 0 ]]; then
    cat "$OUTPUT_DIR/hosts_down.txt" | xargs -n 4 | column -t
else
    echo "    Tidak ada host yang down."
fi

echo ""
echo -e "${CYAN}==================================================================${RESET}"
echo -e "${BOLD}[*] File Evidence Host Discovery:${RESET}"
echo "    - List IP Up   : $OUTPUT_DIR/hosts_up.txt"
echo "    - List IP Down : $OUTPUT_DIR/hosts_down.txt"
echo "    - Raw Scan     : $OUTPUT_DIR/discovery_raw.gnmap"
echo "    - Full Scan    : $OUTPUT_DIR/fullscan_result.txt"
echo -e "${CYAN}==================================================================${RESET}"

# ─── TAHAP 2: Full Scan -A -p- pada Host UP ──────────────────────────────────
if [[ "$TOTAL_UP" -gt 0 ]]; then
    echo ""
    echo -e "${YELLOW}[*] Tahap 2: Full Scan (-A -p-) pada $TOTAL_UP host aktif...${RESET}"
    echo "    Scan semua 65535 port + OS detection + script + traceroute"
    echo "    (Proses ini memakan waktu, mohon tunggu...)"
    echo ""

    # -A    : Aggressive scan (OS detect, version detect, script scan, traceroute)
    # -p-   : Scan semua port (1-65535)
    # $TIMING : Template timing yang dipilih user (-T3/-T4/-T5)
    # --open : Tampilkan hanya port OPEN
    # -iL   : Input dari file list IP UP
    # -oN   : Output format normal (human-readable)
    # -oX   : Output format XML (untuk parsing lebih lanjut)
    nmap -A -p- $TIMING --open $PN_FLAG \
        -iL "$OUTPUT_DIR/hosts_up.txt" \
        -oN "$OUTPUT_DIR/fullscan_result.txt" \
        -oX "$OUTPUT_DIR/fullscan_result.xml" \
        2>/dev/null

    echo -e "${GREEN}[✓] Full Scan selesai!${RESET}"
    echo -e "${BOLD}[*] File Hasil Full Scan:${RESET}"
    echo "    - Normal (txt) : $OUTPUT_DIR/fullscan_result.txt"
    echo "    - XML          : $OUTPUT_DIR/fullscan_result.xml"
else
    echo ""
    echo -e "${RED}[-] Tidak ada host UP. Full scan dilewati.${RESET}"
fi

# ─── Ringkasan Akhir ─────────────────────────────────────────────────────────
END_TIME=$(date '+%Y-%m-%d %H:%M:%S')

echo ""
echo -e "${CYAN}=================================================================="
echo -e "${BOLD}                    [ RINGKASAN HASIL SCAN ]                    ${RESET}"
echo -e "${CYAN}==================================================================${RESET}"
printf "  %-20s : %s\n" "Target"         "$TARGET"
printf "  %-20s : %s\n" "Mode -Pn"       "${PN_FLAG:-(tidak aktif)}"
printf "  %-20s : %s\n" "Timing"         "$TIMING"
printf "  %-20s : %s\n" "Total Host"     "$TOTAL_HOST"
printf "  %-20s : ${GREEN}%s${RESET}\n" "Host UP"  "$TOTAL_UP"
printf "  %-20s : ${RED}%s${RESET}\n"   "Host DOWN" "$TOTAL_DOWN"
printf "  %-20s : %s\n" "Waktu Mulai"    "$START_TIME"
printf "  %-20s : %s\n" "Waktu Selesai"  "$END_TIME"
printf "  %-20s : %s\n" "Semua File"     "$OUTPUT_DIR/"
echo -e "${CYAN}==================================================================${RESET}"
echo ""
echo -e "${GREEN}[✓] Proses selesai. Semua hasil tersimpan di: $OUTPUT_DIR/${RESET}"
echo ""
