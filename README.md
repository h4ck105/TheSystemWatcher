# TheWatcher — TheSystemWatcher

![FSOCIETY TheSystemWatcher Banner](Screenshot_20261214_194317_Termux.jpg)

**TheSystemWatcher** is a Bash command-line security and reconnaissance toolkit created by **h4ck105** for authorized lab testing, CTF practice, and local system monitoring with activity logging. It brings together network and port scanning, subdomain and directory enumeration, web/vulnerability checks, OSINT and credential/CMS/database auditing tools, and a local watcher into one terminal menu[span_1](start_span)[span_1](end_span).

## Included Tools & Features
- **Tor Routing:** Tor service check and startup before running lab checks[span_2](start_span)[span_2](end_span).
- **Port & Network Scanning:** `Nmap` (30 scan presets) and a mass port scan across ports `1-65535` for open ports[span_3](start_span)[span_3](end_span).
- **Subdomain Enumeration:** `Subfinder`, `Assetfinder`, and `Amass`[span_4](start_span)[span_4](end_span).
- **Directory Brute-Force:** `Gobuster` and `Ffuf`[span_5](start_span)[span_5](end_span).
- **Web & Vulnerability Scanning:** `WhatWeb`, `Httpx`, `Nikto`, and `Nuclei`[span_6](start_span)[span_6](end_span).
- **Exploitation, OSINT, CMS, SQL & Auth Tools:** `Metasploit`, `Amass`, `theHarvester`, `WPScan`, `SQLMap`, `Hydra`, and `Sherlock`[span_7](start_span)[span_7](end_span).
- **Local Monitoring:** Local watcher module and activity log[span_8](start_span)[span_8](end_span).

## Installation & Usage

1. **Clone the repository and open the directory:**
   ```bash
   git clone [https://github.com/h4ck105/TheSystemWatcher.git](https://github.com/h4ck105/TheSystemWatcher.git)
   cd TheSystemWatcher
   ```

2. **Make the script executable and run it:**
   ```bash
   chmod +x TheSystemWatcher.sh
   ./TheSystemWatcher.sh
   ```

3. **Run with `sudo` when needed:**
   ```bash
   sudo ./TheSystemWatcher.sh
   ```

## Notes & Scope
- Install only the tools you need for your lab setup (such as `nmap`, `tor`, `subfinder`, `assetfinder`, `amass`, `gobuster`, `ffuf`, `whatweb`, `httpx`, `nikto`, `nuclei`, `metasploit-framework`, `theharvester`, `wpscan`, `sqlmap`, `hydra`, or `sherlock`)[span_9](start_span)[span_9](end_span).
- Use **TheSystemWatcher** only on systems, networks, and lab targets you own or have explicit permission to test.
