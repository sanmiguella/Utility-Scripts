#!/bin/bash
#
# Script name  : scan.sh
# Description  : Runs TCP and UDP nmap scans in parallel against a target.
#                Automatically uses SYN scan (-sS) when run as root (faster),
#                falls back to TCP connect (-sT) when unprivileged (UDP skipped).
#
# ─────────────────────────────────────────────────────────────────────────────
# USAGE
# ─────────────────────────────────────────────────────────────────────────────
#
# 1. Basic scan (unprivileged) — TCP connect scan only
#
#      ./scan.sh <target-ip>
#
#    Example:
#      ./scan.sh 10.49.131.138
#
# ─────────────────────────────────────────────────────────────────────────────
#
# 2. Full scan (root) — SYN scan + UDP top-200 ports, both in parallel
#
#      sudo ./scan.sh <target-ip>
#
#    Example:
#      sudo ./scan.sh 10.49.131.138
#
# ─────────────────────────────────────────────────────────────────────────────
#
# Output files land in scans/ next to this script, named:
#   scans/tcpscan-<ip>.{nmap,gnmap,xml}
#   scans/udpscan-<ip>.{nmap,gnmap,xml}   (root only)
#
# Read results:
#   cat scans/tcpscan-10.49.131.138.nmap
#   cat scans/udpscan-10.49.131.138.nmap
#
# ─────────────────────────────────────────────────────────────────────────────

if [[ -z "$1" ]]; then
    echo "Usage: $0 <target-ip>" >&2
    exit 1
fi

TARGET="$1"
OUTDIR="$(dirname "$(realpath "$0")")/scans"
mkdir -p "$OUTDIR"

if [[ $EUID -eq 0 ]]; then
    TCP_TYPE="-sS"
    echo "[*] Running as root — using SYN scan (-sS)"
    echo "[*] UDP scan started  → $OUTDIR/udpscan-$TARGET.*"
    nmap -sU --top-ports 200 -T4 --open -oA "$OUTDIR/udpscan-$TARGET" "$TARGET" > /dev/null 2>&1 &
    UDP_PID=$!
else
    TCP_TYPE="-sT"
    echo "[!] Not root — using TCP connect scan (-sT), UDP skipped"
fi

echo "[*] TCP scan started  → $OUTDIR/tcpscan-$TARGET.*"
nmap $TCP_TYPE -sC -sV -p- -T4 --open -oA "$OUTDIR/tcpscan-$TARGET" "$TARGET" > /dev/null 2>&1 &
TCP_PID=$!

wait $TCP_PID && echo "[+] TCP scan done"
[[ $EUID -eq 0 ]] && wait $UDP_PID && echo "[+] UDP scan done"
