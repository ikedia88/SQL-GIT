# CySec Don SQLi Training Lab

<p align="center">
  <strong>A professional, intentionally vulnerable web application for learning SQL injection detection, analysis, and defense.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10+-blue.svg" alt="Python">
  <img src="https://img.shields.io/badge/Flask-3.0-green.svg" alt="Flask">
  <img src="https://img.shields.io/badge/MariaDB-11.4-orange.svg" alt="MariaDB">
  <img src="https://img.shields.io/badge/Docker-Ready-2496ED.svg" alt="Docker">
  <img src="https://img.shields.io/badge/License-Education-yellow.svg" alt="License">
  <img src="https://img.shields.io/badge/Tests-47%2F47%20Passed-brightgreen.svg" alt="Tests">
</p>

> **WARNING:** This application contains INTENTIONAL security vulnerabilities for educational purposes ONLY. Use exclusively in isolated lab environments (localhost, Docker, VMs). Never deploy on public networks or systems you do not own. Unauthorized access to computer systems is illegal.

**Author:** CySec Don (cysecdon@gmail.com)

---

## Features

| Feature | Description |
|---------|-------------|
| **8 Hands-On Challenges** | Covers every SQLi type from the textbook |
| **3 Security Levels** | Low (vulnerable), Medium (partially protected), High (secure) |
| **Progress Tracking** | Score system with challenge completion badges |
| **Social Sharing** | Share achievements to LinkedIn, Facebook, X, and Instagram |
| **Real-Time Monitoring** | Login attempt logs and audit trail |
| **phpMyAdmin Included** | Direct database access for query analysis |
| **Docker-First Design** | One-command deployment |
| **Build From Source** | Full source code with automated Python setup |
| **Companion Textbook** | Professional textbook (see below) |

---

## Quick Start

### Option A: Docker Compose (Recommended)

```bash
# 1. Clone the repository
git clone https://github.com/cysec-don/SQL.git
cd SQL/CySec_Lab

# 2. Build and start all services
docker compose up -d --build

# 3. Wait ~30 seconds, then verify
docker compose ps

# 4. Access the lab
#    Lab:       http://localhost:5000
#    phpMyAdmin: http://localhost:8080
```

### Option B: Build from Source (Kali Linux / Debian)

```bash
# 1. Clone and navigate
git clone https://github.com/cysec-don/SQL.git
cd SQL/CySec_Lab

# 2. Install MariaDB if not already installed
sudo apt install mariadb-server mariadb-client -y
sudo systemctl start mariadb

# 3. Run the automated build script
bash scripts/build.sh
# The script handles everything: venv, deps, database, schema, .env
# It auto-detects Kali's unix_socket auth (uses sudo automatically)

# 4. Activate and run
source venv/bin/activate
python -m app.main
# (No manual env export needed — .env is auto-loaded)

# 5. Open http://localhost:5000
```

### Option C: Manual Setup (Any Linux)

```bash
# 1. Create virtual environment
cd SQL/CySec_Lab
python3 -m venv venv
source venv/bin/activate

# 2. Install dependencies
pip install -r requirements.txt

# 3. Set up MariaDB/MySQL
sudo mysql
```
```sql
CREATE DATABASE cysec_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'cysec_lab'@'localhost' IDENTIFIED BY 'cysec_lab_pass';
GRANT ALL PRIVILEGES ON cysec_lab.* TO 'cysec_lab'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```
```bash
# 4. Import schema
mysql -u cysec_lab -p'cysec_lab_pass' cysec_lab < db/init.sql

# 5. Configure environment
export FLASK_SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_hex(32))")
export DB_HOST=localhost
export DB_PORT=3306
export DB_USER=cysec_lab
export DB_PASSWORD=cysec_lab_pass
export DB_NAME=cysec_lab
export SECURITY_LEVEL=low

# 6. Run
python -m app.main
```

---

## Challenge Map

| # | Challenge | Category | Difficulty | Points | Route |
|---|-----------|----------|------------|--------|-------|
| 1 | Authentication Bypass | In-Band (Error-Based) | Beginner | 100 | `/login` |
| 2 | Error-Based SQLi | In-Band (Error-Based) | Beginner | 150 | `/search` |
| 3 | Union-Based SQLi | In-Band (Union-Based) | Intermediate | 200 | `/union-search` |
| 4 | Boolean-Based Blind SQLi | Blind (Boolean) | Intermediate | 250 | `/user-lookup` |
| 5 | Time-Based Blind SQLi | Blind (Time) | Advanced | 350 | `/ping` |
| 6 | Second-Order SQLi | Second-Order | Advanced | 400 | `/register` + `/profile-search` |
| 7 | Full Data Extraction | In-Band (Union) | Advanced | 500 | `/union-search` |
| 8 | Privilege Escalation | In-Band | Expert | 600 | `/admin/update-role` |

---

## Default Credentials

| Account | Username | Password | Role |
|---------|----------|----------|------|
| Administrator | `admin` | `password` | admin |
| Regular User | `alice` | `password` | user |
| Pentest Account | `pentest` | `password` | admin |
| Guest | `mallory` | `password` | guest |

---

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `FLASK_SECRET_KEY` | (random) | Flask session encryption key |
| `DB_HOST` | `localhost` | `localhost` for source, `db` for Docker |
| `DB_PORT` | `3306` | Database port |
| `DB_USER` | `cysec_lab` | Database username |
| `DB_PASSWORD` | `cysec_lab_pass` | Database password |
| `DB_NAME` | `cysec_lab` | Database name |
| `SECURITY_LEVEL` | `low` | Security level: `low`, `medium`, or `high` |

### Security Levels

| Level | Description | What Changes |
|-------|-------------|--------------|
| **LOW** | Fully vulnerable | No sanitization, full error messages, direct concatenation |
| **MEDIUM** | Partially protected | Basic escaping, suppressed errors, some validation |
| **HIGH** | Secure | Parameterized queries, input validation, type checking |

Change level via the Dashboard UI or `/set-level/<low|medium|high>`.

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| `build.sh` fails at "MySQL not found" | Install MariaDB: `sudo apt install mariadb-server mariadb-client` |
| `build.sh` fails at "service not running" | Start it: `sudo systemctl start mariadb` |
| `build.sh` fails at "root password" | On Kali Linux, MariaDB root uses unix_socket auth. The script auto-detects this via `sudo`. Make sure your user has sudo access. |
| "Waiting for database..." | Ensure MariaDB is running: `sudo systemctl status mariadb` |
| `Port 5000 already in use` | Change port in docker-compose.yml or use: `python -m app.main` with `export FLASK_RUN_PORT=5001` |
| "Module not found" | Ensure virtual environment is activated: `source venv/bin/activate` |
| "Database tables missing" | Re-import: `mysql -u cysec_lab -p'cysec_lab_pass' cysec_lab < db/init.sql` |
| Docker build fails | Check Dockerfile syntax and free disk space |
| Blank page / 500 error | Check logs: `docker compose logs -f app` |
| Reset database | Visit `/reset-db` in browser, or re-run `init.sql` |

---

## Project Structure

```
CySec_Lab/
├── app/
│   ├── __init__.py
│   ├── main.py              # Flask application (all routes + logic)
│   ├── challenges/          # Challenge modules (future)
│   ├── templates/           # Jinja2 HTML templates (12 files)
│   └── static/
│       └── css/
│           └── style.css    # Dark cybersecurity theme
├── db/
│   └── init.sql             # Database schema + sample data
├── scripts/
│   └── build.sh             # Automated build-from-source script
├── Dockerfile               # Multi-stage Docker image
├── docker-compose.yml       # Full stack orchestration (app + DB + phpMyAdmin)
├── requirements.txt         # Python dependencies
├── .gitignore
└── README.md                # This file
```

---

## Companion Textbook

This lab is the hands-on companion to the professional textbook:

**"SQL and SQL Injection: Defensive Security & Ethical Testing"** by CySec Don

---

## Legal & Ethical Notice

This software is provided **exclusively for educational and authorized security testing purposes**. By using this software, you agree to:

1. Use it ONLY in environments you own or have explicit written authorization to test
2. Never use the techniques demonstrated against production systems without authorization
3. Comply with all applicable laws and regulations in your jurisdiction
4. Not hold the author liable for any misuse of this software

Unauthorized access to computer systems is a criminal offense in most jurisdictions.

---

## License

Educational Use Only. Copyright CySec Don. All rights reserved.
