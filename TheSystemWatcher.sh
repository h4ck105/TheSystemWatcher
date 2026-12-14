#!/usr/bin/env bash

# Colors
WHITE='\033[1;37m'
RED='\033[1;31m'
GREEN='\033[1;32m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
RESET='\033[0m'

LOG_DIR="${PREFIX:-$HOME}/.local/share/system_watcher"
LOG_FILE="$LOG_DIR/activity.log"
mkdir -p "$LOG_DIR"

show_banner() {
    clear
    echo -e "${WHITE}"
    cat << "BANNER_EOF"
████████╗██╗  ██╗███████╗██╗    ██╗ █████╗ ████████╗ ██████╗██╗  ██╗███████╗██████╗ 👁
╚══██╔══╝██║  ██║██╔════╝██║    ██║██╔══██╗╚══██╔══╝██╔════╝██║  ██║██╔════╝██╔══██╗
   ██║   ███████║█████╗  ██║ █╗ ██║███████║   ██║   ██║     ███████║█████╗  ██████╔╝
   ██║   ██╔══██║██╔══╝  ██║███╗██║██╔══██║   ██║   ██║     ██╔══██║██╔══╝  ██╔══██╗
   ██║   ██║  ██║███████╗╚███╔███╔╝██║  ██║   ██║   ╚██████╗██║  ██║███████╗██║  ██║
   ╚═╝   ╚═╝  ╚═╝╚══════╝ ╚══╝╚══╝ ╚═╝  ╚═╝   ╚═╝    ╚═════╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝
   ╌╌╌   ╌╌╌╌╌╌╌ ╌╌╌╌╌╌   ╌╌╌ ╌╌╌ ╌╌╌╌╌╌╌   ╌╌╌   ╌╌╌╌╌╌  ╌╌╌╌╌╌╌ ╌╌╌╌╌╌ ╌╌╌╌╌╌
                      TheSystemWatcher
                     made by TheWatcher
BANNER_EOF
    echo -e "${RESET}"
}

reset_screen() {
    echo ""
    echo -e "${CYAN}Resetting...${RESET}"
    sleep 1
}

map_pkg_name() {
    case "$1" in
        theHarvester) echo "theharvester" ;;
        msfconsole)   echo "metasploit-framework" ;;
        ss)           echo "iproute2" ;;
        netstat)      echo "net-tools" ;;
        *)            echo "$1" ;;
    esac
}

install_pkg() {
    local pkg="$1"
    if command -v pkg &>/dev/null; then
        echo -e "${CYAN}[*] Auto-installing '$pkg' via Termux pkg...${RESET}"
        pkg install -y "$pkg"
    elif command -v apt-get &>/dev/null; then
        echo -e "${CYAN}[*] Auto-installing '$pkg' via apt-get...${RESET}"
        apt-get update -qq && apt-get install -y "$pkg"
    else
        echo -e "${RED}[!] No supported package manager (pkg or apt-get) found.${RESET}"
        return 1
    fi
}

require_cmd() {
    local cmd="$1"
    local pkg
    pkg="$(map_pkg_name "$cmd")"

    if command -v "$cmd" &>/dev/null; then
        return 0
    fi

    echo -e "${YELLOW}[!] '$cmd' is not installed. Auto-downloading '$pkg'...${RESET}"
    log_action "Auto-installing $pkg for $cmd"

    if install_pkg "$pkg" && command -v "$cmd" &>/dev/null; then
        echo -e "${GREEN}[+] '$cmd' installed successfully.${RESET}"
        return 0
    fi

    echo -e "${RED}[!] Could not automatically install '$cmd'.${RESET}"
    read -rp "Press Enter to continue..."
    reset_screen
    return 1
}

log_action() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# 1) Tor Check & Start (Termux non-root)
tor_check_start() {
    if ! require_cmd "tor"; then
        return
    fi

    if pgrep -x "tor" >/dev/null 2>&1; then
        echo -e "${GREEN}[+] Tor is already running.${RESET}"
    else
        echo -e "${CYAN}[*] Starting Tor service...${RESET}"
        tor >/dev/null 2>&1 &
        sleep 2
        if pgrep -x "tor" >/dev/null 2>&1; then
            echo -e "${GREEN}[+] Tor started (SOCKS5 on 127.0.0.1:9050).${RESET}"
            log_action "Started Tor"
        else
            echo -e "${RED}[!] Failed to start Tor. Check your torrc configuration.${RESET}"
        fi
    fi

    if command -v curl &>/dev/null; then
        echo -e "${CYAN}[*] Checking Tor exit IP...${RESET}"
        curl -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip || echo "Could not verify IP."
    fi

    read -rp "Press Enter to return..."
    reset_screen
}

# 2) Nmap Sub-Menu (30 Authorized Lab Scan Presets - Non-Root Friendly Flags)
run_nmap_menu() {
    if ! require_cmd "nmap"; then
        return
    fi

    show_banner
    echo -e "${CYAN}=== Nmap 30 Scan Presets (Authorized Lab Targets Only) ===${RESET}"
    echo " 1) Default Top 1000 Scan               16) Skip Ping Discovery (-Pn)"
    echo " 2) TCP Connect Scan (-sT)              17) TCP SYN Ping (-PS22,80,443)"
    echo " 3) Service Version Scan (-sV)          18) TCP ACK Ping (-PA80,443)"
    echo " 4) Fast Top 100 Ports (-F)             19) UDP Ping Discovery (-PU)"
    echo " 5) All 65,535 Ports (-p-)              20) ICMP Echo Ping (-PE)"
    echo " 6) Default NSE Scripts (-sC)          21) Safe NSE Scripts (--script safe)"
    echo " 7) Version + Default Scripts (-sCV)    22) Discovery NSE (--script discovery)"
    echo " 8) Vulnerability NSE (--script vuln)   23) Banner Grabbing (--script banner)"
    echo " 9) HTTP Title Scan (--script http-title) 24) HTTP Headers (--script http-headers)"
    echo "10) HTTP Methods (--script http-methods) 25) HTTP Robots (--script http-robots.txt)"
    echo "11) SSL/TLS Cert Info (--script ssl-cert) 26) DNS Info (--script dns-nsid)"
    echo "12) SMB OS Discovery (--script smb-os-discovery) 27) SMB Shares (--script smb-enum-shares)"
    echo "13) FTP Anonymous Check (--script ftp-anon) 28) SSH Hostkeys (--script ssh-hostkey)"
    echo "14) Timing Template T2 (-T2)           29) Timing Template T4 (-T4)"
    echo "15) Verbose Scan (-v -sV)              30) Custom Ports (-p 80,443,8080,8443 -sV)"
    echo " 0) Back to Main Menu"
    echo ""
    read -rp "Select Nmap scan type (1-30): " scan_choice

    if [[ "$scan_choice" == "0" || -z "$scan_choice" ]]; then
        reset_screen
        return
    fi

    read -rp "Enter AUTHORIZED target IP/Domain/CIDR: " target
    if [[ -z "$target" ]]; then
        reset_screen
        return
    fi

    log_action "Nmap preset #$scan_choice on $target"

    case "$scan_choice" in
        1)  nmap "$target" ;;
        2)  nmap -sT "$target" ;;
        3)  nmap -sV "$target" ;;
        4)  nmap -F "$target" ;;
        5)  nmap -p- -T4 "$target" ;;
        6)  nmap -sC "$target" ;;
        7)  nmap -sCV "$target" ;;
        8)  nmap --script vuln "$target" ;;
        9)  nmap -p 80,443 --script http-title "$target" ;;
        10) nmap -p 80,443 --script http-methods "$target" ;;
        11) nmap -p 443 --script ssl-cert "$target" ;;
        12) nmap -p 139,445 --script smb-os-discovery "$target" ;;
        13) nmap -p 21 --script ftp-anon "$target" ;;
        14) nmap -T2 -sV "$target" ;;
        15) nmap -v -sV "$target" ;;
        16) nmap -Pn "$target" ;;
        17) nmap -PS22,80,443 "$target" ;;
        18) nmap -PA80,443 "$target" ;;
        19) nmap -PU "$target" ;;
        20) nmap -PE "$target" ;;
        21) nmap --script safe "$target" ;;
        22) nmap --script discovery "$target" ;;
        23) nmap -sV --script banner "$target" ;;
        24) nmap -p 80,443 --script http-headers "$target" ;;
        25) nmap -p 80,443 --script http-robots.txt "$target" ;;
        26) nmap -p 53 --script dns-nsid "$target" ;;
        27) nmap -p 139,445 --script smb-enum-shares "$target" ;;
        28) nmap -p 22 --script ssh-hostkey "$target" ;;
        29) nmap -T4 -sV "$target" ;;
        30) nmap -p 80,443,8080,8443 -sV "$target" ;;
        *)  echo -e "${RED}Invalid scan choice.${RESET}" ;;
    esac

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 3) Mass Scan (1-65535) for Open Ports
mass_port_scan() {
    if ! require_cmd "nmap"; then
        return
    fi

    read -rp "Enter AUTHORIZED target IP/Domain: " target
    [[ -z "$target" ]] && { reset_screen; return; }

    echo -e "${YELLOW}[*] Scanning all 65,535 ports (this can take a while)...${RESET}"
    log_action "Mass port scan (1-65535) on $target"
    nmap -p 1-65535 -T4 --open "$target"

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 4) Subdomain Enumerator (Subfinder / Assetfinder / Amass)
subdomain_enum() {
    read -rp "Enter AUTHORIZED target domain (e.g. example.com): " domain
    [[ -z "$domain" ]] && { reset_screen; return; }

    log_action "Subdomain enum on $domain"

    if command -v subfinder &>/dev/null; then
        echo -e "${CYAN}[*] Running subfinder...${RESET}"
        subfinder -d "$domain" -silent
    elif command -v assetfinder &>/dev/null; then
        echo -e "${CYAN}[*] Running assetfinder...${RESET}"
        assetfinder --subs-only "$domain"
    elif command -v amass &>/dev/null; then
        echo -e "${CYAN}[*] Running amass enum...${RESET}"
        amass enum -passive -d "$domain"
    else
        if require_cmd "subfinder"; then
            echo -e "${CYAN}[*] Running subfinder...${RESET}"
            subfinder -d "$domain" -silent
        fi
    fi

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 5) Directory Brute-Force (Gobuster / Ffuf)
dir_bruteforce() {
    read -rp "Enter AUTHORIZED target URL (e.g. http://target.local): " url
    [[ -z "$url" ]] && { reset_screen; return; }

    read -rp "Wordlist path: " wl
    if [[ -z "$wl" || ! -f "$wl" ]]; then
        echo -e "${RED}[!] Valid wordlist file path is required.${RESET}"
        read -rp "Press Enter to continue..."
        reset_screen
        return
    fi

    log_action "Directory brute-force on $url"

    if command -v gobuster &>/dev/null; then
        gobuster dir -u "$url" -w "$wl"
    elif command -v ffuf &>/dev/null; then
        ffuf -u "${url%/}/FUZZ" -w "$wl"
    else
        if require_cmd "gobuster"; then
            gobuster dir -u "$url" -w "$wl"
        fi
    fi

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 6) Kali Lab Tools Sub-Menu (Non-Root Tools + Sherlock)
kali_lab_tools_menu() {
    show_banner
    echo -e "${CYAN}=== Kali Lab Tools (Authorized Targets Only) ===${RESET}"
    echo " 1) Metasploit Framework (msfconsole)"
    echo " 2) Web Tech Fingerprint (whatweb / httpx)"
    echo " 3) Web Server Config Scan (nikto)"
    echo " 4) Web Attack Surface Scan (nuclei)"
    echo " 5) Domain/Subdomain Lookup (amass / subfinder)"
    echo " 6) OSINT Email/Subdomain Gatherer (theHarvester)"
    echo " 7) WordPress Security Scanner (wpscan)"
    echo " 8) SQL Injection Scanner (sqlmap)"
    echo " 9) Login Credential Audit (hydra)"
    echo "10) Username OSINT Lookup (sherlock)"
    echo " 0) Back to Main Menu"
    echo ""
    read -rp "Select tool (1-10): " lab_choice

    case "$lab_choice" in
        0|"")
            reset_screen
            return
            ;;
        1)
            require_cmd "msfconsole" && { log_action "Launched msfconsole"; msfconsole; }
            ;;
        2)
            read -rp "Enter AUTHORIZED target URL/Domain: " target
            [[ -n "$target" ]] && {
                log_action "Web tech fingerprint on $target"
                if command -v whatweb &>/dev/null; then
                    whatweb "$target"
                elif command -v httpx &>/dev/null; then
                    echo "$target" | httpx -tech-detect -status-code
                else
                    require_cmd "whatweb" && whatweb "$target"
                fi
            }
            ;;
        3)
            require_cmd "nikto" && {
                read -rp "Enter AUTHORIZED target URL/IP: " target
                [[ -n "$target" ]] && { log_action "Nikto scan on $target"; nikto -h "$target"; }
            }
            ;;
        4)
            require_cmd "nuclei" && {
                read -rp "Enter AUTHORIZED target URL: " target
                [[ -n "$target" ]] && { log_action "Nuclei scan on $target"; nuclei -u "$target"; }
            }
            ;;
        5)
            subdomain_enum
            return
            ;;
        6)
            require_cmd "theHarvester" && {
                read -rp "Enter AUTHORIZED target domain: " domain
                [[ -n "$domain" ]] && { log_action "theHarvester on $domain"; theHarvester -d "$domain" -b all; }
            }
            ;;
        7)
            require_cmd "wpscan" && {
                read -rp "Enter AUTHORIZED WordPress URL: " target
                [[ -n "$target" ]] && { log_action "WPScan on $target"; wpscan --url "$target"; }
            }
            ;;
        8)
            require_cmd "sqlmap" && {
                read -rp "Enter AUTHORIZED target URL: " target
                [[ -n "$target" ]] && { log_action "SQLMap on $target"; sqlmap -u "$target" --batch; }
            }
            ;;
        9)
            require_cmd "hydra" && {
                read -rp "Enter AUTHORIZED target host/IP: " target
                read -rp "Service (ssh/ftp/http-post-form): " svc
                read -rp "Username: " user
                read -rp "Wordlist path: " wl
                if [[ -n "$target" && -n "$svc" && -n "$user" && -f "$wl" ]]; then
                    log_action "Hydra $svc audit on $target"
                    hydra -l "$user" -P "$wl" "$target" "$svc"
                else
                    echo -e "${RED}[!] Missing inputs or invalid wordlist path.${RESET}"
                fi
            }
            ;;
        10)
            read -rp "Enter username to search (OSINT): " username
            if [[ -n "$username" ]]; then
                log_action "Sherlock OSINT search for $username"
                if command -v sherlock &>/dev/null; then
                    sherlock "$username"
                elif [[ -f "$HOME/sherlock/sherlock_project/sherlock.py" ]]; then
                    python3 "$HOME/sherlock/sherlock_project/sherlock.py" "$username"
                elif [[ -f "$HOME/sherlock/sherlock.py" ]]; then
                    python3 "$HOME/sherlock/sherlock.py" "$username"
                else
                    echo -e "${YELLOW}[!] Sherlock not found. Auto-installing sherlock-project...${RESET}"
                    command -v python3 &>/dev/null || install_pkg "python"
                    pip install --break-system-packages sherlock-project 2>/dev/null || pip install sherlock-project
                    if command -v sherlock &>/dev/null; then
                        sherlock "$username"
                    else
                        echo -e "${RED}[!] Could not auto-install sherlock-project.${RESET}"
                    fi
                fi
            fi
            ;;
        *)
            echo -e "${RED}Invalid selection.${RESET}"
            ;;
    esac

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 7) Web Vulnerability Scanner (Nikto / Nuclei)
web_vuln_scanner() {
    read -rp "Enter AUTHORIZED target URL (e.g. http://target.local): " target
    [[ -z "$target" ]] && { reset_screen; return; }

    log_action "Web vuln scan on $target"

    if command -v nikto &>/dev/null; then
        echo -e "${CYAN}[*] Running nikto...${RESET}"
        nikto -h "$target"
    elif command -v nuclei &>/dev/null; then
        echo -e "${CYAN}[*] Running nuclei...${RESET}"
        nuclei -u "$target"
    else
        if require_cmd "nikto"; then
            echo -e "${CYAN}[*] Running nikto...${RESET}"
            nikto -h "$target"
        fi
    fi

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

# 8) Non-Root Termux Local Watcher & Session Log Viewer
termux_local_watcher() {
    echo -e "${CYAN}=== Termux Local Watcher & Log ===${RESET}"
    echo "1) View Session Activity Log"
    echo "2) Check Active Network Sockets (ss / netstat)"
    echo "3) Check Running Background Processes (ps)"
    echo "0) Back to Main Menu"
    echo ""
    read -rp "Select option: " w_choice

    case "$w_choice" in
        1)
            cat "$LOG_FILE" 2>/dev/null || echo "No log entries yet."
            ;;
        2)
            if command -v ss &>/dev/null; then
                ss -tulnp
            elif command -v netstat &>/dev/null; then
                netstat -tuln
            else
                require_cmd "ss" && ss -tulnp
            fi
            ;;
        3)
            ps -ef
            ;;
        0|"")
            reset_screen
            return
            ;;
        *)
            echo -e "${RED}Invalid option.${RESET}"
            ;;
    esac

    echo ""
    read -rp "Press Enter to continue..."
    reset_screen
}

while true; do
    show_banner
    echo "1) Tor Check & Start (Run Before Scanning)"
    echo "2) Nmap (30 Scan Presets)"
    echo "3) Mass Scan (1-65535) for Open Ports"
    echo "4) Subdomain Enumerator (Subfinder / Assetfinder / Amass)"
    echo "5) Directory Brute-Force (Gobuster / Ffuf)"
    echo "6) Kali Lab Tools (Metasploit, WhatWeb/Httpx, Nikto, Nuclei, Amass, Harvester, WPScan, SQLMap, Hydra, Sherlock)"
    echo "7) Web Vulnerability Scanner (Nikto / Nuclei)"
    echo "8) Termux Local Watcher & Activity Log"
    echo "0) Exit"
    echo ""
    read -rp "Select an option (0-8): " choice

    case "$choice" in
        1) tor_check_start ;;
        2) run_nmap_menu ;;
        3) mass_port_scan ;;
        4) subdomain_enum ;;
        5) dir_bruteforce ;;
        6) kali_lab_tools_menu ;;
        7) web_vuln_scanner ;;
        8) termux_local_watcher ;;
        0)
            echo -e "${CYAN}Resetting...${RESET}"
            sleep 1
            exit 0
            ;;
        *)
            echo -e "${RED}Invalid option.${RESET}"
            sleep 1
            ;;
    esac
done
