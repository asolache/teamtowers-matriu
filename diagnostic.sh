#!/bin/bash
#
# diagnostic.sh · Verifica què tens preparat per pujar la Matriu a GitHub
# Cap modificació, només lectura. Pots executar-lo tantes vegades com vulguis.
#
# Ús: ./diagnostic.sh [path-al-zip-o-carpeta-de-la-matriu]
#

set -u  # error si variable no definida (no -e, volem veure tots els errors)

# Colors per a llegibilitat
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Argument opcional: path on tens la carpeta o el ZIP
MATRIU_PATH="${1:-}"

echo ""
echo -e "${BOLD}════════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}  Diagnòstic de migració · TeamTowers Matriu → GitHub${NC}"
echo -e "${BOLD}════════════════════════════════════════════════════════════${NC}"
echo ""

# Comptadors
PASS=0
FAIL=0
WARN=0

check_pass() {
    echo -e "${GREEN}✓${NC} $1"
    PASS=$((PASS + 1))
}

check_fail() {
    echo -e "${RED}✗${NC} $1"
    FAIL=$((FAIL + 1))
}

check_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
    WARN=$((WARN + 1))
}

check_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}


# ─────────────────────────────────────────────────────────────
# 1. EINES BÀSIQUES
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}1. Eines bàsiques${NC}"
echo "─────────────────────────────────"

if command -v git >/dev/null 2>&1; then
    GIT_VERSION=$(git --version | head -1)
    check_pass "git instal·lat ($GIT_VERSION)"
else
    check_fail "git NO instal·lat"
    echo "    → Instal·la: xcode-select --install"
fi

if command -v unzip >/dev/null 2>&1; then
    check_pass "unzip instal·lat"
else
    check_warn "unzip no detectat (només cal si descomprimeixes ZIP)"
fi

if command -v curl >/dev/null 2>&1; then
    check_pass "curl disponible"
else
    check_warn "curl no disponible (es fa servir si en algun moment cal API)"
fi

echo ""


# ─────────────────────────────────────────────────────────────
# 2. CONFIGURACIÓ DE GIT
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}2. Configuració de Git${NC}"
echo "─────────────────────────────────"

GIT_USER=$(git config --global user.name 2>/dev/null || echo "")
GIT_EMAIL=$(git config --global user.email 2>/dev/null || echo "")

if [ -n "$GIT_USER" ]; then
    check_pass "user.name configurat: $GIT_USER"
else
    check_fail "user.name NO configurat"
    echo "    → git config --global user.name \"Alvaro Solache\""
fi

if [ -n "$GIT_EMAIL" ]; then
    check_pass "user.email configurat: $GIT_EMAIL"
else
    check_fail "user.email NO configurat"
    echo "    → git config --global user.email \"el-teu-email@example.com\""
fi

# Branch per defecte
DEFAULT_BRANCH=$(git config --global init.defaultBranch 2>/dev/null || echo "")
if [ "$DEFAULT_BRANCH" = "main" ]; then
    check_pass "init.defaultBranch = main"
else
    check_warn "init.defaultBranch no és 'main' (és '${DEFAULT_BRANCH:-master per defecte}')"
    echo "    → git config --global init.defaultBranch main"
    echo "    → (no és bloquejant, però GitHub espera main)"
fi

echo ""


# ─────────────────────────────────────────────────────────────
# 3. AUTENTICACIÓ AMB GITHUB
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}3. Autenticació amb GitHub${NC}"
echo "─────────────────────────────────"

# Detectar mètode d'autenticació configurat
HAS_SSH_KEY=false
if [ -f "$HOME/.ssh/id_ed25519" ] || [ -f "$HOME/.ssh/id_rsa" ] || [ -f "$HOME/.ssh/id_ecdsa" ]; then
    HAS_SSH_KEY=true
    check_info "Claus SSH detectades a ~/.ssh/"
fi

# Provem connexió SSH a GitHub
if $HAS_SSH_KEY; then
    SSH_TEST=$(ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=no -T git@github.com 2>&1 | head -1 || echo "")
    if echo "$SSH_TEST" | grep -q "successfully authenticated"; then
        SSH_USER=$(echo "$SSH_TEST" | sed -E "s/.*Hi ([^!]+)!.*/\1/")
        check_pass "SSH funciona amb GitHub (user: $SSH_USER)"
        AUTH_METHOD="ssh"
    else
        check_warn "Tens claus SSH però no s'autentica amb GitHub"
        check_info "Resposta: $SSH_TEST"
        AUTH_METHOD="https"
    fi
else
    check_info "Sense claus SSH configurades"
    AUTH_METHOD="https"
fi

# Si no funciona SSH, comprovem si tenim credentials helper (HTTPS amb token)
if [ "$AUTH_METHOD" = "https" ]; then
    CRED_HELPER=$(git config --global credential.helper 2>/dev/null || echo "")
    if [ -n "$CRED_HELPER" ]; then
        check_pass "credential.helper configurat: $CRED_HELPER"
        check_info "Quan facis git push, et demanarà usuari + token (no contrasenya)"
    else
        check_warn "credential.helper NO configurat"
        echo "    → git config --global credential.helper osxkeychain"
        echo "    → (osxkeychain és el de macOS, recorda token a Keychain)"
    fi
fi

echo ""


# ─────────────────────────────────────────────────────────────
# 4. LOCALITZACIÓ DEL CONTINGUT DE LA MATRIU
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}4. Contingut de la Matriu${NC}"
echo "─────────────────────────────────"

# Si l'usuari ha passat path, comprova
if [ -n "$MATRIU_PATH" ]; then
    if [ -d "$MATRIU_PATH" ]; then
        check_pass "Directori trobat: $MATRIU_PATH"
        # Verifica que té el contingut esperat
        if [ -f "$MATRIU_PATH/_schema.md" ] && [ -d "$MATRIU_PATH/domains" ]; then
            check_pass "Estructura del currículum verificada"
            N_DOMAINS=$(ls "$MATRIU_PATH/domains/"*.md 2>/dev/null | wc -l | tr -d ' ')
            N_COMP=$(ls "$MATRIU_PATH/competencies/"*.md 2>/dev/null | wc -l | tr -d ' ')
            N_SKILLS=$(ls "$MATRIU_PATH/skill-seeds/"*.md 2>/dev/null | wc -l | tr -d ' ')
            N_SOPS=$(ls "$MATRIU_PATH/sops/"*.md 2>/dev/null | wc -l | tr -d ' ')
            check_info "Comptes: $N_DOMAINS dominis · $N_COMP competències · $N_SKILLS skill-seeds · $N_SOPS SOPs"
        else
            check_fail "Estructura incompleta (manca _schema.md o domains/)"
        fi
    elif [ -f "$MATRIU_PATH" ]; then
        check_info "$MATRIU_PATH és un fitxer (assumeixo ZIP)"
        if unzip -l "$MATRIU_PATH" 2>/dev/null | head -3 | grep -q "_schema.md\|matriu-curriculum"; then
            check_pass "ZIP sembla contenir el currículum"
        else
            check_warn "ZIP no conté l'estructura esperada"
        fi
    else
        check_fail "Path no trobat: $MATRIU_PATH"
    fi
else
    check_warn "No has passat path al script (cap problema, t'ho demanaré després)"
    echo "    → Ús: ./diagnostic.sh /path/a/matriu-curriculum-v2"
fi

echo ""


# ─────────────────────────────────────────────────────────────
# 5. RESUM FINAL
# ─────────────────────────────────────────────────────────────
echo -e "${BOLD}════════════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}  Resum del diagnòstic${NC}"
echo -e "${BOLD}════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  ${GREEN}✓ Pass:${NC} $PASS"
echo -e "  ${YELLOW}⚠ Warn:${NC} $WARN"
echo -e "  ${RED}✗ Fail:${NC} $FAIL"
echo ""

if [ $FAIL -eq 0 ]; then
    echo -e "${GREEN}${BOLD}✓ Tot a punt per a la migració.${NC}"
    echo ""
    echo "Pròxim pas: crear el repo a la web de GitHub:"
    echo ""
    echo "  https://github.com/new"
    echo ""
    echo "Configuració recomanada:"
    echo "  · Owner: asolache"
    echo "  · Repository name: teamtowers-matriu"
    echo "  · Description: Currículum operatiu de la Matriu · TeamTowers SOS V11"
    echo "  · Public"
    echo "  · NO inicialitzis amb README, .gitignore o license"
    echo "    (els pugem nosaltres del ZIP)"
    echo ""
    if [ "$AUTH_METHOD" = "ssh" ]; then
        echo "  Mètode d'autenticació detectat: ${BOLD}SSH${NC}"
        echo "  URL del repo per al push: git@github.com:asolache/teamtowers-matriu.git"
    else
        echo "  Mètode d'autenticació detectat: ${BOLD}HTTPS${NC}"
        echo "  URL del repo per al push: https://github.com/asolache/teamtowers-matriu.git"
    fi
    exit 0
else
    echo -e "${RED}${BOLD}✗ Hi ha problemes a resoldre abans de migrar.${NC}"
    echo ""
    echo "Soluciona els errors marcats amb ✗ i torna a executar:"
    echo "  ./diagnostic.sh"
    exit 1
fi
