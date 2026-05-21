#!/bin/bash
#
# push-matriu.sh · Puja el contingut de la Matriu al repo creat a GitHub.
#
# Pre-requisits:
#   1. Has executat diagnostic.sh i tot ha passat (cap ✗)
#   2. Has creat el repo a https://github.com/new (buit, sense README)
#
# Ús:
#   ./push-matriu.sh /path/a/matriu-curriculum-v2
#
# El script demanarà confirmació abans de cada pas destructiu.
#

set -eu  # error i parar al primer fallo, error si variable no definida

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

# ─────────────────────────────────────────────────────────────
# Configuració (modificable si cal)
# ─────────────────────────────────────────────────────────────
GITHUB_USER="asolache"
REPO_NAME="teamtowers-matriu"

# ─────────────────────────────────────────────────────────────
# Validació d'entrada
# ─────────────────────────────────────────────────────────────
if [ $# -lt 1 ]; then
    echo -e "${RED}Error:${NC} Cal indicar el path a la carpeta de la Matriu"
    echo ""
    echo "Ús: $0 /path/a/matriu-curriculum-v2"
    exit 1
fi

MATRIU_SOURCE="$1"

if [ ! -d "$MATRIU_SOURCE" ]; then
    echo -e "${RED}Error:${NC} No existeix el directori $MATRIU_SOURCE"
    exit 1
fi

if [ ! -f "$MATRIU_SOURCE/_schema.md" ]; then
    echo -e "${RED}Error:${NC} $MATRIU_SOURCE no sembla contenir el currículum"
    echo "  (no he trobat _schema.md)"
    exit 1
fi

echo ""
echo -e "${BOLD}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}  Pujada de la Matriu a GitHub${NC}"
echo -e "${BOLD}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo "  Origen:    $MATRIU_SOURCE"
echo "  Destí:     $GITHUB_USER/$REPO_NAME"
echo ""

# Detectar mètode d'autenticació
SSH_TEST=$(ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=no -T git@github.com 2>&1 | head -1 || echo "")
if echo "$SSH_TEST" | grep -q "successfully authenticated"; then
    REMOTE_URL="git@github.com:$GITHUB_USER/$REPO_NAME.git"
    echo -e "  Autenticació: ${GREEN}SSH${NC}"
else
    REMOTE_URL="https://github.com/$GITHUB_USER/$REPO_NAME.git"
    echo -e "  Autenticació: ${BLUE}HTTPS${NC} (et demanarà usuari + token al push)"
fi
echo "  URL remot: $REMOTE_URL"
echo ""

read -p "Continuem? (s/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
    echo "Cancel·lat."
    exit 0
fi
echo ""

# ─────────────────────────────────────────────────────────────
# 1. Crear directori de treball (còpia, no movem l'original)
# ─────────────────────────────────────────────────────────────
WORK_DIR="$HOME/teamtowers-matriu-git"

echo -e "${BOLD}Pas 1/6 · Preparar directori de treball${NC}"
echo "─────────────────────────────────────────"

if [ -d "$WORK_DIR" ]; then
    echo -e "${YELLOW}⚠${NC}  Ja existeix $WORK_DIR"
    read -p "    Vols esborrar-lo i començar de nou? (s/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[SsYy]$ ]]; then
        rm -rf "$WORK_DIR"
        echo -e "${GREEN}✓${NC} Directori esborrat"
    else
        echo "Cancel·lat. Esborra'l tu o tria un altre nom."
        exit 1
    fi
fi

mkdir -p "$WORK_DIR"
cp -R "$MATRIU_SOURCE"/. "$WORK_DIR"/

# Esborra l'output del build (es regenera localment, no entra al repo)
rm -f "$WORK_DIR/html/curriculum-data.json"

cd "$WORK_DIR"
echo -e "${GREEN}✓${NC} Còpia preparada a $WORK_DIR"
echo ""

# ─────────────────────────────────────────────────────────────
# 2. Inicialitzar git
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}Pas 2/6 · Inicialitzar git${NC}"
echo "─────────────────────────────────────────"

git init --initial-branch=main >/dev/null 2>&1 || git init >/dev/null 2>&1
# Si la versió de git és antiga, init.defaultBranch no existeix; forcem main
git symbolic-ref HEAD refs/heads/main 2>/dev/null || true

echo -e "${GREEN}✓${NC} Repositori local inicialitzat (branca main)"
echo ""

# ─────────────────────────────────────────────────────────────
# 3. Verificar .gitignore
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}Pas 3/6 · Verificar .gitignore${NC}"
echo "─────────────────────────────────────────"

if [ ! -f ".gitignore" ]; then
    cat > .gitignore <<'EOF'
# Build outputs
html/curriculum-data.json

# OS
.DS_Store
Thumbs.db

# Python
__pycache__/
*.pyc
.venv/
venv/

# Editors
.vscode/
.idea/
*.swp
*~

# Sensitive
.env
.env.local
*.secret
EOF
    echo -e "${GREEN}✓${NC} .gitignore creat"
else
    echo -e "${GREEN}✓${NC} .gitignore ja existeix"
fi
echo ""

# ─────────────────────────────────────────────────────────────
# 4. Primer commit
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}Pas 4/6 · Primer commit${NC}"
echo "─────────────────────────────────────────"

git add . >/dev/null 2>&1

N_FILES=$(git diff --cached --numstat | wc -l | tr -d ' ')
echo "    $N_FILES fitxers preparats per commitar"

git commit -m "v0.2 · 3 pilots complets (D-00, D-01, D-02)

Currículum operatiu de la Matriu · TeamTowers SOS V11.

11 dominis (D-00 a D-10):
- 3 dominis pilot complets: D-00, D-01, D-02 (15 competències)
- 8 dominis amb stub MD
- 30 skill-seeds + 30 SOPs

Arquitectura: transversal (D-00, D-09) + lineal (D-01..D-08) + culminació (D-10).

Schema híbrid: YAML frontmatter (màquines) + cos prosòdic (humans).
Validador: python3 build.py" >/dev/null 2>&1

COMMIT_HASH=$(git rev-parse --short HEAD)
echo -e "${GREEN}✓${NC} Commit creat: $COMMIT_HASH"
echo ""

# ─────────────────────────────────────────────────────────────
# 5. Configurar remot
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}Pas 5/6 · Configurar remot${NC}"
echo "─────────────────────────────────────────"

git remote add origin "$REMOTE_URL" 2>/dev/null || git remote set-url origin "$REMOTE_URL"
echo -e "${GREEN}✓${NC} Remot 'origin' configurat → $REMOTE_URL"
echo ""

# ─────────────────────────────────────────────────────────────
# 6. Push final
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}Pas 6/6 · Push a GitHub${NC}"
echo "─────────────────────────────────────────"
echo ""
echo "Aquest és el pas que pot demanar autenticació:"
if [[ "$REMOTE_URL" == https://* ]]; then
    echo "  - Et demanarà USERNAME (és $GITHUB_USER)"
    echo "  - Et demanarà PASSWORD: NO és la teva contrasenya de GitHub"
    echo "    És un Personal Access Token. Si no en tens un:"
    echo "      https://github.com/settings/tokens/new"
    echo "      Scope necessari: repo"
fi
echo ""
read -p "Continuem amb el push? (s/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
    echo ""
    echo "Push cancel·lat. Pots fer-lo manualment després amb:"
    echo "  cd $WORK_DIR"
    echo "  git push -u origin main"
    exit 0
fi

echo ""
echo "Pujant..."

if git push -u origin main 2>&1; then
    echo ""
    echo -e "${GREEN}${BOLD}✓ Pujada completada amb èxit!${NC}"
    echo ""
    echo "El teu repo és aquí:"
    echo "  https://github.com/$GITHUB_USER/$REPO_NAME"
    echo ""
    echo "Pròxims passos:"
    echo "  1. Visita el repo i verifica que tot s'ha pujat correctament"
    echo "  2. Si vols afegir-lo com a submodule a SOS V11:"
    echo "      cd /path/a/teamtowers-huma-sos"
    echo "      git submodule add $REMOTE_URL knowledge/matriu"
    echo "      git commit -m 'Add matriu curriculum as submodule'"
    echo "      git push"
else
    echo ""
    echo -e "${RED}${BOLD}✗ El push ha fallat.${NC}"
    echo ""
    echo "Possibles causes:"
    echo "  1. El repo no està creat a GitHub (visita https://github.com/new)"
    echo "  2. El repo existeix però amb un altre nom"
    echo "  3. Problema d'autenticació (token vençut, scope insuficient)"
    echo ""
    echo "Pots reintentar amb:"
    echo "  cd $WORK_DIR"
    echo "  git push -u origin main"
    exit 1
fi
