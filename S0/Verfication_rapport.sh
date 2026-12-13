#!/usr/bin/env bash
# =============================================================
# corriger_rapport.sh — Évaluation & correction du livrable Séance 0
# Fichier cible : rapport_configuration_nom_complet.txt
# Module Commun — Infrastructure, Réseaux et Cybersécurité
# D-CLIC Djibouti
#
# Usage :
#   bash corriger_rapport.sh                       # cible ~/rapport_configuration_nom_complet.txt
#   bash corriger_rapport.sh chemin/rapport.txt    # cible explicite
# =============================================================

set -u

# --- Couleurs
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

POINTS=0   # 2 pts par critère pleinement validé, 1 si partiel → /20
ANOMALIES=()   # recommandations à afficher en fin de correction
hit()  { POINTS=$((POINTS+2)); echo -e "  ${GREEN}[✓]${NC} $1"; }
part() { POINTS=$((POINTS+1)); echo -e "  ${YELLOW}[~]${NC} $1 (partiel)"; ANOMALIES+=("$2"); }
miss() { echo -e "  ${RED}[✗]${NC} $1"; ANOMALIES+=("$2"); }

# --- Localisation du rapport
if [ $# -ge 1 ]; then
    FICHIER="$1"
else
    # Priorité au nom exact demandé, sinon le premier rapport_configuration_*.txt
    if [ -f "$HOME/rapport_configuration_nom_complet.txt" ]; then
        FICHIER="$HOME/rapport_configuration_nom_complet.txt"
    else
        FICHIER=$(ls "$HOME"/rapport_configuration_*.txt 2>/dev/null | head -n1 || true)
    fi
fi

if [ -z "${FICHIER:-}" ] || [ ! -f "$FICHIER" ]; then
    echo -e "${RED}ERREUR :${NC} aucun fichier rapport_configuration_nom_complet.txt trouvé."
    echo "Usage : bash $0 [chemin_du_rapport.txt]"
    exit 1
fi

echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}   CORRECTION DU LIVRABLE — Séance 0 — D-CLIC Djibouti${NC}"
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo "Fichier : $FICHIER"
echo "Taille  : $(wc -c < "$FICHIER") octets | $(wc -l < "$FICHIER") lignes"
echo

BASENAME=$(basename "$FICHIER")
CONTENU=$(cat "$FICHIER")
CONTENU_LC=$(printf '%s' "$CONTENU" | tr '[:upper:]' '[:lower:]')
HOST_ACTUEL=$(hostname)
USER_ACTUEL=$(whoami)
IPS_ACTUELLES=$(hostname -I 2>/dev/null || echo "")

# --- Contrôle préalable : nom de fichier
echo -e "${CYAN}── Contrôle préalable : nom du fichier ──${NC}"
if [[ "$BASENAME" =~ ^rapport_configuration_[A-Za-zÀ-ÿ_-]+\.txt$ ]]; then
    echo -e "  ${GREEN}[✓]${NC} Nom conforme : $BASENAME"
else
    echo -e "  ${RED}[✗]${NC} Nom non conforme (attendu : rapport_configuration_nom_complet.txt)"
    ANOMALIES+=("Renommer le fichier en rapport_configuration_nom_complet.txt (ou rapport_configuration_<nom>_<prenom>.txt si votre nom doit apparaître).")
fi

# --- Contrôle préalable : marqueurs <...> non remplacés
echo
echo -e "${CYAN}── Contrôle préalable : marqueurs <...> non remplacés ──${NC}"
RESTANTS=$(grep -cE "<[^>]*(À COMPLÉTER|À compléter|Raccourci|ex\.)" "$FICHIER" 2>/dev/null || echo 0)
if [ "$RESTANTS" -gt 0 ]; then
    echo -e "  ${YELLOW}[!]${NC} $RESTANTS marqueur(s) '<...>' encore présents → à remplacer"
    ANOMALIES+=("Remplacer tous les marqueurs <À COMPLÉTER> / <Raccourci> / <ex. ...> par les valeurs réelles.")
else
    echo -e "  ${GREEN}[✓]${NC} Aucun marqueur résiduel"
fi
echo

# --- [1] Nom complet
echo -e "${CYAN}── [1/10] Nom complet ──${NC}"
NOM_VAL=$(echo "$CONTENU" | grep -iE "^[[:space:]]*Nom complet[[:space:]]*:" | head -n1)
if [ -n "$NOM_VAL" ]; then
    NOM_VAL_CLEAN=$(echo "$NOM_VAL" | sed -E 's/.*:[[:space:]]*//; s/[[:space:]]+$//')
    if echo "$NOM_VAL_CLEAN" | grep -qiE "^(nom_complet|<|$)" || [ -z "$NOM_VAL_CLEAN" ]; then
        miss "Champ 'Nom complet' présent mais non rempli" \
             "Remplir la ligne « Nom complet : » avec vos prénom et nom (ex. Ahmed DINI)."
    elif [ "$(echo "$NOM_VAL_CLEAN" | wc -w)" -ge 2 ]; then
        hit "Nom complet renseigné : $NOM_VAL_CLEAN"
    else
        part "Nom renseigné mais un seul mot : '$NOM_VAL_CLEAN'" \
             "Indiquer prénom ET nom de famille dans le champ 'Nom complet'."
    fi
else
    miss "Champ 'Nom complet' introuvable" \
         "Ajouter une ligne « Nom complet : <votre prénom NOM> » en tête du rapport."
fi

# --- [2] Date
echo -e "${CYAN}── [2/10] Date du TP ──${NC}"
if echo "$CONTENU" | grep -qE "([0-9]{1,2}[/.-][0-9]{1,2}[/.-][0-9]{2,4})|([0-9]{4}-[0-9]{2}-[0-9]{2})|(janvier|f[ée]vrier|mars|avril|mai|juin|juillet|ao[uû]t|septembre|octobre|novembre|d[ée]cembre)"; then
    hit "Date détectée"
else
    miss "Aucune date détectée" \
         "Ajouter la ligne « Date du TP : JJ/MM/AAAA »."
fi

# --- [3] Hostname + utilisateur
echo -e "${CYAN}── [3/10] Hostname et utilisateur ──${NC}"
HOST_OK=0; USER_OK=0
echo "$CONTENU" | grep -q "$HOST_ACTUEL" && HOST_OK=1
echo "$CONTENU" | grep -q "$USER_ACTUEL" && USER_OK=1
if [ "$HOST_OK" -eq 1 ] && [ "$USER_OK" -eq 1 ]; then
    hit "Hostname ($HOST_ACTUEL) et utilisateur ($USER_ACTUEL) conformes"
elif [ "$HOST_OK" -eq 1 ] || [ "$USER_OK" -eq 1 ]; then
    part "Un seul des deux est conforme (hostname=$HOST_OK, user=$USER_OK)" \
         "Vérifier hostname et whoami puis recopier les vraies valeurs (hostname : $HOST_ACTUEL, user : $USER_ACTUEL)."
else
    miss "Hostname et utilisateur manquants ou incorrects" \
         "Ajouter les résultats de hostname (« $HOST_ACTUEL ») et whoami (« $USER_ACTUEL »)."
fi

# --- [4] Adresse IP
echo -e "${CYAN}── [4/10] Adresse IP de la VM ──${NC}"
IP_REPORTEE=$(echo "$CONTENU" | grep -oE "([0-9]{1,3}\.){3}[0-9]{1,3}" | grep -vE "^127\." | head -n1)
if [ -n "$IP_REPORTEE" ]; then
    if echo "$IPS_ACTUELLES" | tr ' ' '\n' | grep -qx "$IP_REPORTEE"; then
        hit "IP reportée ($IP_REPORTEE) correspond à la VM"
    else
        part "IP reportée ($IP_REPORTEE) ≠ VM actuelle ($IPS_ACTUELLES)" \
             "Relancer ip a et recopier l'adresse inet de l'interface principale (actuelle : $IPS_ACTUELLES)."
    fi
else
    miss "Aucune adresse IP détectée" \
         "Ajouter l'adresse IP relevée avec ip a (ex. 192.168.1.42)."
fi

# --- [5] Résultats du ping
echo -e "${CYAN}── [5/10] Résultats du ping ──${NC}"
if echo "$CONTENU_LC" | grep -qE "paquets?" && echo "$CONTENU_LC" | grep -qE "envoy|re[cç]u|perdu"; then
    if echo "$CONTENU" | grep -qE "[0-9]+.*(envoy|re[cç]u|perdu)|(envoy|re[cç]u|perdu).*[0-9]+"; then
        hit "Envoyés / reçus / perdus présents avec chiffres"
    else
        part "Rubrique ping présente mais chiffres manquants" \
             "Recopier les 3 chiffres exacts du ping (envoyés = ..., reçus = ..., perdus = ...)."
    fi
else
    miss "Résultats du ping absents" \
         "Ajouter la section ping avec les 3 valeurs envoyés / reçus / perdus."
fi

# --- [6] Commande SSH
echo -e "${CYAN}── [6/10] Commande SSH ──${NC}"
if echo "$CONTENU" | grep -qE "ssh[[:space:]]+apprenant@[0-9]"; then
    hit "Commande SSH correcte (ssh apprenant@<ip>)"
elif echo "$CONTENU_LC" | grep -q "ssh"; then
    part "SSH mentionné mais commande complète non détectée" \
         "Recopier la commande complète : ssh apprenant@<adresse_ip>."
else
    miss "Commande SSH absente" \
         "Ajouter la commande SSH utilisée : ssh apprenant@<adresse_ip>."
fi

# --- [7] Variables d'environnement
echo -e "${CYAN}── [7/10] Variables d'environnement ──${NC}"
V_OK=0; V_MANQ=""
for v in USER HOME SHELL PS1; do
    if echo "$CONTENU" | grep -qE "(\\\$$v|[[:space:]]$v[[:space:]]*[:=])"; then
        V_OK=$((V_OK+1))
    else
        V_MANQ="$V_MANQ \$$v"
    fi
done
if   [ "$V_OK" -eq 4 ]; then hit "Les 4 variables (\$USER, \$HOME, \$SHELL, \$PS1) documentées"
elif [ "$V_OK" -ge 2 ]; then part "Seulement $V_OK/4 variables documentées" \
     "Compléter les variables manquantes :$V_MANQ (avec echo \$VAR)"
else miss "Variables d'environnement manquantes" \
     "Ajouter les valeurs de \$USER, \$HOME, \$SHELL, \$PS1 (echo \$USER etc.)."
fi

# --- [8] Variante de prompt
echo -e "${CYAN}── [8/10] Variante de prompt (export PS1) ──${NC}"
if echo "$CONTENU" | grep -qE "export[[:space:]]+PS1="; then
    hit "Ligne export PS1='...' présente"
else
    miss "Ligne export PS1 absente" \
         "Ajouter la ligne « export PS1='\\u@\\h:\\w\\$ ' » telle qu'insérée dans ~/.bashrc."
fi

# --- [9] Trois raccourcis
echo -e "${CYAN}── [9/10] Trois raccourcis clavier ──${NC}"
SC_COUNT=$(echo "$CONTENU_LC" | grep -oiE "(tab|ctrl[[:space:]]*\+[[:space:]]*[a-z]|fl[èe]che)" | sort -u | wc -l)
if [ "$SC_COUNT" -ge 3 ]; then
    hit "$SC_COUNT raccourcis clavier distincts identifiés"
else
    miss "Moins de 3 raccourcis distincts ($SC_COUNT trouvés)" \
         "Lister 3 raccourcis distincts (ex. Tab, Ctrl+C, Ctrl+R) avec une justification par ligne."
fi

# --- [10] Conclusion
echo -e "${CYAN}── [10/10] Conclusion ──${NC}"
if echo "$CONTENU_LC" | grep -qE "conclusion|j'ai appris|ce que j'ai appris|bilan|en r[ée]sum[ée]"; then
    hit "Conclusion présente"
else
    miss "Conclusion absente" \
         "Ajouter une conclusion de 3 à 5 lignes : ce que vous avez appris, ce qui a été difficile."
fi

# --- Vérification annexe : ~/.bashrc
echo
echo -e "${CYAN}── Vérification annexe : personnalisation ~/.bashrc ──${NC}"
if [ -f "$HOME/.bashrc" ] && grep -qE "^[[:space:]]*export[[:space:]]+PS1=" "$HOME/.bashrc"; then
    echo -e "  ${GREEN}[✓]${NC} ~/.bashrc contient export PS1 (modification permanente OK)"
else
    echo -e "  ${YELLOW}[!]${NC} ~/.bashrc ne contient PAS export PS1"
    ANOMALIES+=("Ajouter « export PS1='\\u@\\h:\\w\\$ ' » à la fin de ~/.bashrc puis exécuter source ~/.bashrc.")
fi

# --- Résumé du score
SCORE_ENT=$((POINTS / 2))
if [ $((POINTS % 2)) -eq 0 ]; then SCORE_DEC=0; else SCORE_DEC=5; fi
PCT=$((POINTS * 5))

echo
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "${BOLD}SCORE : $SCORE_ENT.$SCORE_DEC / 10   ($PCT %)${NC}"
if   [ "$PCT" -ge 90 ]; then echo -e "${GREEN}Statut : EXCELLENT — livrable conforme${NC}"
elif [ "$PCT" -ge 70 ]; then echo -e "${YELLOW}Statut : ACCEPTABLE — quelques compléments à apporter${NC}"
elif [ "$PCT" -ge 50 ]; then echo -e "${YELLOW}Statut : À AMÉLIORER — plusieurs sections manquantes${NC}"
else                         echo -e "${RED}Statut : INSUFFISANT — livrable incomplet${NC}"
fi
echo -e "${BOLD}══════════════════════════════════════════════════════${NC}"

# --- Recommandations finales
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
