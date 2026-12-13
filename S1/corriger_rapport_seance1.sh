#!/usr/bin/env bash
# =============================================================
# corriger_rapport_seance1.sh — Évaluation & correction du livrable Séance 1
# Fichier cible : rapport_exploration_nom_prenom.txt
# Module Commun — Infrastructure, Réseaux et Cybersécurité
# D-CLIC Djibouti — TP-L1 : Exploration d'un serveur Linux
#
# Usage :
#   bash corriger_rapport_seance1.sh                       # cible ~/dclic/tp-l1/rapport/
#   bash corriger_rapport_seance1.sh chemin/rapport.txt    # cible explicite
# =============================================================

set -u

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

POINTS=0
ANOMALIES=()
hit()  { POINTS=$((POINTS+2)); echo -e "  ${GREEN}[✓]${NC} $1"; }
part() { POINTS=$((POINTS+1)); echo -e "  ${YELLOW}[~]${NC} $1 (partiel)"; ANOMALIES+=("$2"); }
miss() { echo -e "  ${RED}[✗]${NC} $1"; ANOMALIES+=("$2"); }

# --- Localisation du rapport
if [ $# -ge 1 ]; then
    FICHIER="$1"
else
    FICHIER=$(ls "$HOME"/dclic/tp-l1/rapport/rapport_exploration_*.txt 2>/dev/null | head -n1 || true)
    if [ -z "${FICHIER:-}" ]; then
        FICHIER=$(ls "$HOME"/rapport_exploration_*.txt 2>/dev/null | head -n1 || true)
    fi
fi

if [ -z "${FICHIER:-}" ] || [ ! -f "$FICHIER" ]; then
    echo -e "${RED}ERREUR :${NC} aucun fichier rapport_exploration_*.txt trouvé."
    echo "Usage : bash $0 [chemin_du_rapport.txt]"
    exit 1
fi

echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}   CORRECTION DU LIVRABLE — Séance 1 — D-CLIC Djibouti${NC}"
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo "Fichier : $FICHIER"
echo "Taille  : $(wc -c < "$FICHIER") octets | $(wc -l < "$FICHIER") lignes"
echo

BASENAME=$(basename "$FICHIER")
CONTENU_CLEAN=$(grep -v '^[[:space:]]*#' "$FICHIER" 2>/dev/null || true)
CONTENU_LC=$(printf '%s' "$CONTENU_CLEAN" | tr '[:upper:]' '[:lower:]')
HOST_ACTUEL=$(hostname 2>/dev/null | tr -d '[:space:]')
HOST_ETC=$(cat /etc/hostname 2>/dev/null | tr -d '[:space:]' || echo "")
USER_ACTUEL=$(whoami)

# ── Contrôle préalable : nom du fichier
echo -e "${CYAN}── Contrôle préalable : nom du fichier ──${NC}"
if [[ "$BASENAME" =~ ^rapport_exploration_[A-Za-zÀ-ÿ_-]+\.txt$ ]]; then
    echo -e "  ${GREEN}[✓]${NC} Nom conforme : $BASENAME"
else
    echo -e "  ${RED}[✗]${NC} Nom non conforme (attendu : rapport_exploration_nom_prenom.txt)"
    ANOMALIES+=("Renommer le fichier en rapport_exploration_<nom>_<prenom>.txt (ex. rapport_exploration_ahmed_dini.txt).")
fi

# ── Contrôle préalable : marqueurs <...> non remplacés
echo
echo -e "${CYAN}── Contrôle préalable : marqueurs <...> non remplacés ──${NC}"
RESTANTS=$(printf '%s\n' "$CONTENU_CLEAN" | grep -cE "<[^>]+>" || true)
if [ "${RESTANTS:-0}" -gt 0 ]; then
    echo -e "  ${YELLOW}[!]${NC} $RESTANTS marqueur(s) '<...>' encore présents → à remplacer"
    ANOMALIES+=("Remplacer tous les marqueurs <commande> / <À COMPLÉTER> par les valeurs réelles (voir Étapes 1 à 5 du TP).")
else
    echo -e "  ${GREEN}[✓]${NC} Aucun marqueur résiduel"
fi
echo

# ── Helpers
get_val() {
    grep -E "^[[:space:]]*$1[[:space:]]*:" "$FICHIER" 2>/dev/null \
        | head -n1 | sed -E 's/^[^:]*:[[:space:]]*//; s/[[:space:]]+$//'
}
sec_body() {
    awk -v pat="$1" 'BEGIN{f=0}
        $0 ~ pat            { f=1; next }
        f && /^[0-9]+\. [A-ZÉ]/ { f=0 }
        f' "$FICHIER" | grep -v '^[[:space:]]*#'
}

# ── [1] Nom et prénom
echo -e "${CYAN}── [1/10] Nom et prénom ──${NC}"
NOM_VAL=$(get_val "Nom et prénom")
if [ -z "$NOM_VAL" ]; then
    miss "Champ 'Nom et prénom' introuvable ou vide" \
         "Remplir « Nom et prénom : Prénom NOM » (2 mots minimum)."
elif echo "$NOM_VAL" | grep -qE "<|À COMPLÉTER"; then
    miss "Champ 'Nom et prénom' non rempli (placeholder conservé)" \
         "Remplacer le placeholder par vos prénom et nom."
elif [ "$(echo "$NOM_VAL" | wc -w)" -ge 2 ]; then
    hit "Nom et prénom renseignés : $NOM_VAL"
else
    part "Un seul mot renseigné : '$NOM_VAL'" \
         "Indiquer prénom ET nom de famille."
fi

# ── [2] Date du TP
echo -e "${CYAN}── [2/10] Date du TP ──${NC}"
if printf '%s' "$CONTENU_CLEAN" | grep -qE "([0-9]{1,2}[/.-][0-9]{1,2}[/.-][0-9]{2,4})|([0-9]{4}-[0-9]{2}-[0-9]{2})|(janvier|f[ée]vrier|mars|avril|mai|juin|juillet|ao[uû]t|septembre|octobre|novembre|d[ée]cembre)"; then
    hit "Date détectée"
else
    miss "Aucune date détectée" \
         "Ajouter « Date du TP : JJ/MM/AAAA »."
fi

# ── [3] Nom de la machine + utilisateur
echo -e "${CYAN}── [3/10] Nom de la machine et utilisateur ──${NC}"
HOST_OK=0; USER_OK=0
if [ -n "$HOST_ACTUEL" ] && printf '%s' "$CONTENU_CLEAN" | grep -q "$HOST_ACTUEL"; then HOST_OK=1; fi
if [ -n "$HOST_ETC" ] && [ "$HOST_ETC" != "$HOST_ACTUEL" ] && printf '%s' "$CONTENU_CLEAN" | grep -q "$HOST_ETC"; then HOST_OK=1; fi
if [ -n "$USER_ACTUEL" ] && printf '%s' "$CONTENU_CLEAN" | grep -q "$USER_ACTUEL"; then USER_OK=1; fi
if [ "$HOST_OK" -eq 1 ] && [ "$USER_OK" -eq 1 ]; then
    hit "Nom de la machine ($HOST_ACTUEL) et utilisateur ($USER_ACTUEL) conformes"
elif [ "$HOST_OK" -eq 1 ] || [ "$USER_OK" -eq 1 ]; then
    part "Un seul des deux est conforme (hostname=$HOST_OK, user=$USER_OK)" \
         "Vérifier l'Étape 3 du TP : hostname = '$HOST_ACTUEL', whoami = '$USER_ACTUEL'."
else
    miss "Nom de la machine et/ou utilisateur manquants ou incorrects" \
         "Vérifier l'Étape 3 du TP (hostname → '$HOST_ACTUEL', whoami → '$USER_ACTUEL')."
fi

# ── [4-7] Rôles /etc, /var, /home, /srv
check_role() {
    local KEY="$1" IDX="$2" PATTERN="$3" REMINDER="$4"
    echo -e "${CYAN}── [$IDX/10] Rôle du répertoire $KEY ──${NC}"
    local V; V=$(get_val "$KEY")
    if [ -z "$V" ]; then
        miss "Rôle de $KEY manquant" "$REMINDER"
    elif echo "$V" | grep -qE "<|À COMPLÉTER"; then
        miss "Rôle de $KEY non rempli (placeholder)" "$REMINDER"
    elif echo "$V" | grep -qiE "$PATTERN"; then
        hit "Rôle de $KEY renseigné"
    else
        part "Rôle de $KEY imprécis" "$REMINDER"
    fi
}
check_role "/etc"  4 "config"                    "Voir Étape 2 du TP — préciser le rôle de /etc."
check_role "/var"  5 "variable|log|donn|base|mail" "Voir Étape 2 du TP — préciser le rôle de /var."
check_role "/home" 6 "utilisateur|personnel|home"  "Voir Étape 2 du TP — préciser le rôle de /home."
check_role "/srv"  7 "service|h[ée]berg|web|ftp|donn" "Voir Étape 2 du TP — préciser le rôle de /srv."

# ── [8] Trois commandes utilisées
echo -e "${CYAN}── [8/10] Trois commandes utilisées et justifiées ──${NC}"
SEC3=$(sec_body '^3\. TROIS COMMANDES')
CMDS_DISTINCTES=$(printf '%s' "$SEC3" \
    | grep -oiE "\b(pwd|ls|cd|cat|mkdir|cp|mv|touch|rm|head|tail|man|info|tree|find|grep|whoami|hostname)\b" \
    | tr '[:upper:]' '[:lower:]' | sort -u | wc -l)
if [ "$CMDS_DISTINCTES" -ge 3 ]; then
    hit "$CMDS_DISTINCTES commandes distinctes identifiées"
elif [ "$CMDS_DISTINCTES" -ge 1 ]; then
    part "Seulement $CMDS_DISTINCTES commande(s) distincte(s)" \
         "Voir Étape 5 du TP (point 5) — citer 3 commandes DISTINCTES avec une justification par ligne."
else
    miss "Aucune commande identifiable dans la section 3" \
         "Remplacer <commande> par 3 commandes réellement tapées (cf. Étape 5 du TP, point 5)."
fi

# ── [9] Arborescence + copies — vérification sur disque
#  Répertoire attendu par l'énoncé TP-L1 : ~/dclic/tp-l1/
#  Tolérance : si l'étudiant a créé ~/dclic/tp-ll (ancienne consigne),
#  on valide quand même mais on ajoute une anomalie de renommage.
echo -e "${CYAN}── [9/10] Arborescence et copies (vérifiées sur disque) ──${NC}"
WS_PRIMARY="$HOME/dclic/tp-l1"
WS_LEGACY="$HOME/dclic/tp-ll"
WS="$WS_PRIMARY"
LEGACY_USED=0
if [ ! -d "$WS_PRIMARY" ] && [ -d "$WS_LEGACY" ]; then
    WS="$WS_LEGACY"
    LEGACY_USED=1
fi
DIRS_OK=0; FILES_OK=0; MISS_DIRS=(); MISS_FILES=()
for sub in exploration logs rapport; do
    if [ -d "$WS/$sub" ]; then DIRS_OK=$((DIRS_OK+1)); else MISS_DIRS+=("$sub"); fi
done
for f in hostname hosts passwd; do
    if [ -f "$WS/exploration/$f" ]; then FILES_OK=$((FILES_OK+1)); else MISS_FILES+=("$f"); fi
done
echo "     → espace de travail vérifié : $WS"
echo "     → $DIRS_OK/3 sous-dossiers et $FILES_OK/3 fichiers copiés sur disque"
if [ "$LEGACY_USED" -eq 1 ]; then
    echo -e "     ${YELLOW}[!]${NC} dossier '$WS_LEGACY' détecté (ancien nom) — renommer en '$WS_PRIMARY'"
    ANOMALIES+=("Renommer ~/dclic/tp-ll en ~/dclic/tp-l1 (nom officiel de l'énoncé TP-L1).")
fi
if [ "$DIRS_OK" -eq 3 ] && [ "$FILES_OK" -eq 3 ]; then
    hit "Arborescence complète + 3 copies de /etc présentes dans exploration/"
else
    MSG="Vérification incomplète ($DIRS_OK/3 dossiers, $FILES_OK/3 fichiers)."
    [ "${#MISS_DIRS[@]}"  -gt 0 ] && MSG+=" Dossiers manquants : ${MISS_DIRS[*]}."
    [ "${#MISS_FILES[@]}" -gt 0 ] && MSG+=" Fichiers manquants : ${MISS_FILES[*]}."
    if [ "$DIRS_OK" -ge 1 ] || [ "$FILES_OK" -ge 1 ]; then
        part "$MSG" \
             "Revoir Étapes 1 et 4 du TP : compléter l'arborescence ~/dclic/tp-l1 et les copies dans exploration/."
    else
        miss "$MSG" \
             "Revoir Étapes 1 et 4 du TP : créer ~/dclic/tp-l1/{exploration,logs,rapport} puis y copier /etc/hostname, /etc/hosts et /etc/passwd."
    fi
fi
# Vérifier que le rapport mentionne bien tp-l1 (ou dclic), et signaler tp-ll comme erreur
if ! printf '%s' "$CONTENU_LC" | grep -q "dclic\|tp-l1"; then
    ANOMALIES+=("Section 4 du rapport : décrire l'arborescence créée et les fichiers copiés (cf. Étapes 1 et 4 du TP).")
fi
if printf '%s' "$CONTENU_LC" | grep -q "tp-ll" && ! printf '%s' "$CONTENU_LC" | grep -q "tp-l1"; then
    ANOMALIES+=("Section 4 du rapport : le chemin 'tp-ll' est obsolète, utiliser 'tp-l1' (énoncé TP-L1).")
fi

# ── [10] Conclusion
echo -e "${CYAN}── [10/10] Conclusion ──${NC}"
CONCL=$(awk 'BEGIN{f=0} /^5\. CONCLUSION/{f=1; next} f' "$FICHIER" \
        | grep -v '^[[:space:]]*#' \
        | grep -v '^[[:space:]]*$' \
        | grep -vE '^[[:space:]]*<[^>]*>[[:space:]]*$')
CONCL_WORDS=$(printf '%s' "$CONCL" | wc -w)
if [ "$CONCL_WORDS" -ge 8 ]; then
    hit "Conclusion présente ($CONCL_WORDS mots)"
elif [ "$CONCL_WORDS" -ge 3 ]; then
    part "Conclusion trop courte ($CONCL_WORDS mots)" \
         "Développer en 3 à 5 lignes (cf. Étape 5 du TP, point 6)."
else
    miss "Conclusion absente ou vide" \
         "Ajouter 3 à 5 lignes (cf. Étape 5 du TP, point 6)."
fi

# ── Score
PCT=$((POINTS * 5))
echo
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}SCORE : $POINTS / 20   ($PCT %)${NC}"
if   [ "$PCT" -ge 90 ]; then echo -e "${GREEN}Statut : EXCELLENT — livrable conforme${NC}"
elif [ "$PCT" -ge 70 ]; then echo -e "${YELLOW}Statut : ACCEPTABLE — quelques compléments à apporter${NC}"
elif [ "$PCT" -ge 50 ]; then echo -e "${YELLOW}Statut : À AMÉLIORER — plusieurs sections manquantes${NC}"
else                         echo -e "${RED}Statut : INSUFFISANT — livrable incomplet${NC}"
fi
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"

# ── Recommandations
if [ "${#ANOMALIES[@]}" -gt 0 ]; then
    echo
    echo -e "${BOLD}── Recommandations de correction (${#ANOMALIES[@]}) ──${NC}"
    i=1
    for rec in "${ANOMALIES[@]}"; do
        echo -e "  ${YELLOW}$i.${NC} $rec"
        i=$((i+1))
    done
    echo
    echo -e "Corrigez ces points puis relancez : ${BOLD}bash $0${NC}"
else
    echo
    echo -e "${GREEN}✔ Aucune anomalie détectée — le livrable peut être déposé.${NC}"
fi

exit 0
