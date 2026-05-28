#!/bin/bash
# ═══════════════════════════════════════════════════════════════
# CySec Don SQLi Training Lab - Build from Source
# ═══════════════════════════════════════════════════════════════
# This script sets up the lab without Docker.
# Requires: Python 3.10+, MariaDB/MySQL 8+
# ═══════════════════════════════════════════════════════════════

set -e

BOLD='\033[1m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m'

echo -e "${BOLD}${CYAN}"
echo "  ╔══════════════════════════════════════════════╗"
echo "  ║     CySec Don SQLi Training Lab              ║"
echo "  ║     Build from Source                        ║"
echo "  ╚══════════════════════════════════════════════╝"
echo -e "${NC}"

# ─── Helper Functions ──────────────────────────────────
check_command() {
    if command -v "$1" &> /dev/null; then
        echo -e "  ${GREEN}[OK]${NC} $1 found: $(command -v "$1")"
        return 0
    else
        echo -e "  ${RED}[MISSING]${NC} $1 not found"
        return 1
    fi
}

detect_mysql_cmd() {
    if command -v mysql &> /dev/null; then
        echo "mysql"
    elif command -v mariadb &> /dev/null; then
        echo "mariadb"
    else
        echo ""
    fi
}

check_mysql_running() {
    local mysql_cmd="$1"
    # Try connecting without password first (default on fresh Kali installs)
    if $mysql_cmd -u root -e "SELECT 1;" &> /dev/null; then
        echo "no_pass"
        return 0
    fi
    return 1
}

# ─── Check Prerequisites ───────────────────────────────
echo -e "${BOLD}Checking prerequisites...${NC}"
check_command python3
check_command pip3

MYSQL_CMD=$(detect_mysql_cmd)
if [ -z "$MYSQL_CMD" ]; then
    echo -e "  ${RED}[MISSING]${NC} mysql/mariadb client not found"
    echo -e "  ${YELLOW}Install with: ${CYAN}sudo apt install mariadb-server mariadb-client${NC}"
    exit 1
fi
echo -e "  ${GREEN}[OK]${NC} MySQL/MariaDB client found: $(command -v "$MYSQL_CMD")"

# ─── Check / Start MySQL Service ───────────────────────
echo ""
echo -e "${BOLD}Checking database service...${NC}"

DB_SERVICE=""
if systemctl is-active --quiet mariadb 2>/dev/null; then
    DB_SERVICE="mariadb"
elif systemctl is-active --quiet mysql 2>/dev/null; then
    DB_SERVICE="mysql"
elif systemctl is-active --quiet mysqld 2>/dev/null; then
    DB_SERVICE="mysqld"
fi

if [ -n "$DB_SERVICE" ]; then
    echo -e "  ${GREEN}[OK]${NC} $DB_SERVICE service is running"
else
    echo -e "  ${YELLOW}[WARN]${NC} MySQL/MariaDB service is not running."
    echo ""
    read -p "  Start the database service now? [Y/n]: " START_DB
    START_DB=${START_DB:-Y}
    if [[ "$START_DB" =~ ^[Yy]$ ]]; then
        if systemctl start mariadb 2>/dev/null; then
            echo -e "  ${GREEN}[OK]${NC} mariadb service started"
            DB_SERVICE="mariadb"
        elif systemctl start mysql 2>/dev/null; then
            echo -e "  ${GREEN}[OK]${NC} mysql service started"
            DB_SERVICE="mysql"
        elif systemctl start mysqld 2>/dev/null; then
            echo -e "  ${GREEN}[OK]${NC} mysqld service started"
            DB_SERVICE="mysqld"
        elif service mysql start 2>/dev/null; then
            echo -e "  ${GREEN}[OK]${NC} mysql service started"
            DB_SERVICE="mysql"
        else
            echo -e "  ${RED}[ERROR]${NC} Could not start database service."
            echo -e "  ${YELLOW}Try manually: ${CYAN}sudo systemctl start mariadb${NC}"
            exit 1
        fi
    else
        echo -e "  ${RED}[ERROR]${NC} Database service is required. Please start it and re-run this script."
        exit 1
    fi
fi

# ─── Create Virtual Environment ────────────────────────
echo ""
echo -e "${BOLD}Setting up Python virtual environment...${NC}"
if [ -d "venv" ]; then
    echo -e "  ${YELLOW}[INFO]${NC} Virtual environment already exists, skipping creation."
else
    python3 -m venv venv
fi
source venv/bin/activate
echo -e "  ${GREEN}[OK]${NC} Virtual environment activated"

# ─── Install Dependencies ─────────────────────────────
echo ""
echo -e "${BOLD}Installing Python dependencies...${NC}"
pip install -q -r requirements.txt
echo -e "  ${GREEN}[OK]${NC} Dependencies installed"

# ─── Database Setup ───────────────────────────────────
echo ""
echo -e "${BOLD}Setting up database...${NC}"

# Detect root access method
# On Kali Linux, MariaDB root uses unix_socket auth — requires sudo
# On other systems, root may have no password or a set password
ROOT_AUTH=""
if $MYSQL_CMD -u root -e "SELECT 1;" &> /dev/null; then
    ROOT_AUTH="no_pass"
    echo -e "  ${GREEN}[OK]${NC} MySQL root access (no password)"
elif sudo $MYSQL_CMD -u root -e "SELECT 1;" &> /dev/null; then
    ROOT_AUTH="sudo_no_pass"
    echo -e "  ${GREEN}[OK]${NC} MySQL root access via sudo (unix_socket auth)"
elif $MYSQL_CMD -u root -p'' -e "SELECT 1;" &> /dev/null; then
    ROOT_AUTH="empty_pass"
    echo -e "  ${GREEN}[OK]${NC} MySQL root access (empty password)"
else
    echo -e "  ${YELLOW}[INFO]${NC} MySQL root requires a password."
    read -sp "  Enter MySQL root password: " DB_ROOT_PASS
    echo ""
    if [ -z "$DB_ROOT_PASS" ]; then
        echo -e "  ${RED}[ERROR]${NC} Password cannot be empty."
        exit 1
    fi
    if $MYSQL_CMD -u root -p"$DB_ROOT_PASS" -e "SELECT 1;" &> /dev/null; then
        ROOT_AUTH="pass"
        echo -e "  ${GREEN}[OK]${NC} MySQL root access verified"
    else
        echo -e "  ${RED}[ERROR]${NC} Failed to connect with provided root password."
        echo -e "  ${YELLOW}Tip:${NC} On Kali Linux, try: ${CYAN}sudo mysql -u root${NC}"
        exit 1
    fi
fi

# Build mysql command with auth
build_root_cmd() {
    if [ "$ROOT_AUTH" = "sudo_no_pass" ]; then
        echo "sudo $MYSQL_CMD -u root"
    elif [ "$ROOT_AUTH" = "no_pass" ]; then
        echo "$MYSQL_CMD -u root"
    elif [ "$ROOT_AUTH" = "empty_pass" ]; then
        echo "$MYSQL_CMD -u root -p''"
    else
        echo "$MYSQL_CMD -u root -p'$DB_ROOT_PASS'"
    fi
}

ROOT_CMD=$(build_root_cmd)

# Prompt for database credentials
read -p "  Database host [localhost]: " DB_HOST
DB_HOST=${DB_HOST:-localhost}

read -p "  Database port [3306]: " DB_PORT
DB_PORT=${DB_PORT:-3306}

read -p "  Create new database user? [Y/n]: " CREATE_USER
CREATE_USER=${CREATE_USER:-Y}

if [[ "$CREATE_USER" =~ ^[Yy]$ ]]; then
    echo -e "  Creating database and user..."
    eval $ROOT_CMD <<EOSQL
CREATE DATABASE IF NOT EXISTS cysec_lab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'cysec_lab'@'localhost' IDENTIFIED BY 'cysec_lab_pass';
GRANT ALL PRIVILEGES ON cysec_lab.* TO 'cysec_lab'@'localhost';
FLUSH PRIVILEGES;
EOSQL
    if [ $? -eq 0 ]; then
        echo -e "  ${GREEN}[OK]${NC} Database 'cysec_lab' and user 'cysec_lab' created"
    else
        echo -e "  ${RED}[ERROR]${NC} Failed to create database/user"
        exit 1
    fi
fi

# Import schema (as cysec_lab user)
echo -e "  Importing schema..."
$MYSQL_CMD -h "$DB_HOST" -P "$DB_PORT" -u cysec_lab -p'cysec_lab_pass' cysec_lab < db/init.sql
if [ $? -eq 0 ]; then
    echo -e "  ${GREEN}[OK]${NC} Schema imported successfully"
else
    echo -e "  ${RED}[ERROR]${NC} Schema import failed"
    exit 1
fi

# ─── Create .env file ─────────────────────────────────
echo ""
echo -e "${BOLD}Creating environment configuration...${NC}"
cat > .env <<EOF
FLASK_SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_hex(32))")
DB_HOST=${DB_HOST}
DB_PORT=${DB_PORT}
DB_USER=cysec_lab
DB_PASSWORD=cysec_lab_pass
DB_NAME=cysec_lab
SECURITY_LEVEL=low
EOF
echo -e "  ${GREEN}[OK]${NC} .env file created"

# ─── Done ─────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}Setup complete!${NC}"
echo ""
echo -e "  To start the lab:"
echo -e "    ${CYAN}cd $(pwd)${NC}"
echo -e "    ${CYAN}source venv/bin/activate${NC}"
echo -e "    ${CYAN}export \$(cat .env | xargs)${NC}"
echo -e "    ${CYAN}python -m app.main${NC}"
echo ""
echo -e "  Then open: ${CYAN}http://localhost:5000${NC}"
echo ""
echo -e "  Default credentials: admin / password"
echo ""
echo -e "  To reset the database:"
echo -e "    ${CYAN}mysql -u cysec_lab -p'cysec_lab_pass' cysec_lab < db/init.sql${NC}"
echo ""
