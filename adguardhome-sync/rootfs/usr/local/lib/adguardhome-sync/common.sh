#!/usr/bin/env bash
# shellcheck disable=SC2034  # PROBE_REASON est lue par les scripts qui sourcent ce fichier
# ==============================================================================
# AdGuardHome Sync — fonctions communes (sonde de l'origine, pause, notifications)
# Fichier source par les services adguardhome-sync et origin-watchdog.
# ==============================================================================

OPTIONS_FILE="${OPTIONS_FILE:-/data/options.json}"
STATE_DIR="${STATE_DIR:-/run/adguardhome-sync}"
PAUSE_FLAG="${STATE_DIR}/paused"
STATUS_FILE="${STATE_DIR}/status.json"
SYNC_SERVICE_DIR="${SYNC_SERVICE_DIR:-/run/service/adguardhome-sync}"
HA_API="${HA_API:-http://supervisor/core/api}"
PROBE_TIMEOUT=10
NOTIFICATION_ID="adguardhome_sync_pause"
CONFIG_NOTIFICATION_ID="adguardhome_sync_config"
SUPERVISOR_API="${SUPERVISOR_API:-http://supervisor}"
# Envoi vers le téléphone : Home Assistant attend la réponse du service de
# notifications push, parfois lent (cas réels des 2026-12-08 et 2026-12-09 :
# notification reçue, mais réponse au-delà de 10 s).
NOTIFY_TIMEOUT=30
# Coupure déjà signalée : marqueur gardé dans /data (persistant), pour ne pas
# renvoyer de notification si l'app redémarre pendant la même coupure.
PAUSE_MARKER="${PAUSE_MARKER:-/data/pause_state.json}"

mkdir -p "${STATE_DIR}"

# --- Lecture des options ------------------------------------------------------
# opt '<chemin jq>' '<valeur par défaut>'
opt() {
    local value
    # Attention : « // » de jq remplace aussi false ; on ne remplace que null.
    value=$(jq -r "(${1}) | if . == null then empty else tostring end" "${OPTIONS_FILE}" 2>/dev/null)
    if [ -z "${value}" ]; then
        echo "${2:-}"
    else
        echo "${value}"
    fi
}

# --- Noms affichés (0.7.0, facultatifs, jamais transmis à AdGuard Home) --------
origin_name() {
    opt '.origin.name' ''
}

# instance_label <nom> <adresse> : « nom (adresse) », ou l'adresse seule.
instance_label() {
    if [ -n "$1" ]; then
        echo "$1 ($2)"
    else
        echo "$2"
    fi
}

watchdog_enabled() {
    [ "$(opt '.watchdog.enabled' 'true')" = "true" ] \
        && [ "$(opt '.print_config_only' 'false')" != "true" ]
}

# --- Requête vers l'API d'une instance AdGuard Home ---------------------------
# instance_get <chemin jq de l'instance> <chemin sous /control> : écrit le corps
# puis, sur la dernière ligne, le code HTTP (000 si l'instance ne répond pas).
# Exemples : instance_get '.origin' status ; instance_get '.replicas[0]' status
instance_get() {
    local url user pass insecure
    url=$(opt "${1}.url" '')
    user=$(opt "${1}.username" '')
    pass=$(opt "${1}.password" '')
    insecure=$(opt "${1}.insecure_skip_verify" 'false')
    url="${url%/}"
    shift

    local -a extra=()
    [ "${insecure}" = "true" ] && extra+=(--insecure)

    # Identifiants passés par stdin (curl -K -) : jamais visibles dans la liste des processus.
    # Échappement pour le fichier de configuration de curl : \ puis ".
    user="${user//\\/\\\\}"; user="${user//\"/\\\"}"
    pass="${pass//\\/\\\\}"; pass="${pass//\"/\\\"}"
    printf 'user = "%s:%s"\n' "${user}" "${pass}" \
        | curl -s --max-time "${PROBE_TIMEOUT}" -K - "${extra[@]}" \
            -w '\n%{http_code}' "${url}/control/${1}" 2>/dev/null
}

origin_get() {
    instance_get '.origin' "$1"
}

# --- Sonde de l'origine -------------------------------------------------------
# Retourne 0 si l'origine répond ET si son serveur DNS est démarré (running: true).
# Écrit la raison d'un échec dans la variable globale PROBE_REASON.
PROBE_REASON=""
probe_origin() {
    local body code
    if [ -z "$(opt '.origin.url' '')" ]; then
        PROBE_REASON="url"
        return 1
    fi

    body=$(origin_get "status")
    code="${body##*$'\n'}"
    body="${body%$'\n'*}"

    case "${code}" in
        000|"") PROBE_REASON="unreachable"; return 1 ;;
        401|403) PROBE_REASON="auth"; return 1 ;;
        200) ;;
        *) PROBE_REASON="http_${code}"; return 1 ;;
    esac

    if [ "$(echo "${body}" | jq -r '.running // false' 2>/dev/null)" != "true" ]; then
        PROBE_REASON="dns_not_running"
        return 1
    fi

    PROBE_REASON=""
    return 0
}

# --- État partagé (lu par la page d'information) ------------------------------
write_status() {
    # write_status <state> <reason> <since ISO>
    jq -n --arg state "$1" --arg reason "$2" --arg since "$3" \
        --arg updated "$(date -Iseconds)" --arg origin "$(origin_name)" \
        '{state: $state, reason: $reason, since: $since, updated: $updated, origin_name: $origin}' \
        > "${STATUS_FILE}.tmp" && mv "${STATUS_FILE}.tmp" "${STATUS_FILE}"
}

is_paused() {
    [ -f "${PAUSE_FLAG}" ]
}

restart_sync_service() {
    if [ -d "${SYNC_SERVICE_DIR}" ]; then
        s6-svc -r "${SYNC_SERVICE_DIR}"
    else
        bashio::log.warning "Service adguardhome-sync introuvable (${SYNC_SERVICE_DIR}), redémarrage impossible"
    fi
}

# --- Langue -------------------------------------------------------------------
HA_LANG=""
ha_lang() {
    if [ -z "${HA_LANG}" ]; then
        HA_LANG=$(ha_get "/config" | jq -r '.language // "en"' 2>/dev/null)
        [ -z "${HA_LANG}" ] && HA_LANG="en"
    fi
    case "${HA_LANG}" in
        fr*) echo "fr" ;;
        *) echo "en" ;;
    esac
}

reason_text() {
    # reason_text <fr|en> <raison> : le nom de l'origine, s'il est renseigné,
    # suit le mot « origine » (0.7.0).
    local lang="$1" name n_fr="" n_en=""
    name=$(origin_name)
    if [ -n "${name}" ]; then
        n_fr=" « ${name} »"
        n_en=" \"${name}\""
    fi
    case "${lang}:${2}" in
        fr:unreachable)     echo "l'origine${n_fr} ne répond pas" ;;
        fr:auth)            echo "identifiants de l'origine${n_fr} refusés" ;;
        fr:dns_not_running) echo "l'interface de l'origine${n_fr} répond, mais son serveur DNS n'est pas démarré" ;;
        fr:url)             echo "adresse de l'origine non renseignée" ;;
        fr:*)               echo "réponse inattendue de l'origine${n_fr} (${2})" ;;
        en:unreachable)     echo "the origin${n_en} does not respond" ;;
        en:auth)            echo "origin${n_en} credentials rejected" ;;
        en:dns_not_running) echo "the origin${n_en} web interface responds, but its DNS server is not running" ;;
        en:url)             echo "origin URL is not set" ;;
        *)                  echo "unexpected answer from the origin${n_en} (${2})" ;;
    esac
}

# --- API de Home Assistant (homeassistant_api: true) --------------------------
ha_get() {
    curl -s --max-time 10 \
        -H "Authorization: Bearer ${SUPERVISOR_TOKEN}" \
        "${HA_API}${1}"
}

ha_post() {
    # ha_post <chemin> <json> [délai en s, 10 par défaut]
    # Retourne 0 si HTTP 2xx, 2 si le délai est dépassé, 1 pour un autre échec.
    local code rc
    code=$(curl -s --max-time "${3:-10}" -o /dev/null -w '%{http_code}' \
        -H "Authorization: Bearer ${SUPERVISOR_TOKEN}" \
        -H "Content-Type: application/json" \
        -X POST -d "$2" "${HA_API}${1}")
    rc=$?
    [[ "${code}" == 2* ]] && return 0
    [ "${rc}" -eq 28 ] && return 2
    return 1
}

# --- Serveurs DNS distribués au réseau (0.7.0) -------------------------------
# distributed_dns : une adresse par ligne (IPv4 et IPv6), telles que reçues par
# l'hôte Home Assistant (DHCP, annonces IPv6). Lecture seule, API du Supervisor
# (/network/info, accessible avec le rôle par défaut). Rien si indisponible.
distributed_dns() {
    curl -s --max-time 10 \
        -H "Authorization: Bearer ${SUPERVISOR_TOKEN}" \
        "${SUPERVISOR_API}/network/info" 2>/dev/null \
        | jq -r '.data.interfaces[]? | select(.enabled != false)
                 | ((.ipv4.nameservers // []) + (.ipv6.nameservers // []))[]
                 | sub("/[0-9]+$"; "")' 2>/dev/null \
        | sort -u
}

fire_event() {
    # fire_event <type> <reason>
    ha_post "/events/${1}" "$(jq -n --arg reason "$2" --arg origin "$(origin_name)" \
            '{reason: $reason, origin_name: $origin}')" \
        || bashio::log.warning "Évènement ${1} non envoyé à Home Assistant"
}

# --- Téléphone de l'administrateur (convention SDR, lecture seule) ------------
# 1. option admin_notify_target ; 2. sinon attribut notify_service des capteurs
# « Téléphone admin » des intégrations SDR : une seule valeur = utilisée,
# plusieurs valeurs différentes = aucun envoi.
resolve_notify_target() {
    local target found count
    target=$(opt '.admin_notify_target' '')
    if [ -n "${target}" ]; then
        echo "${target}"
        return 0
    fi

    # Capteurs « Téléphone admin » : état = attribut notify_service (convention
    # SDR, note 01). Un même téléphone peut apparaître sous deux formes :
    # service notify.mobile_app_<nom> ou entité notify.<nom> : on les regroupe.
    found=$(ha_get "/states" | jq -c '
        [ .[]
          | select(.entity_id | startswith("sensor."))
          | select((.attributes.notify_service | type) == "string")
          | select(.attributes.admin_phone_convention == 1
                   or .state == .attributes.notify_service)
          | .attributes.notify_service
          | select(. != "" and . != "unknown" and . != "None") ]
        | unique
        | group_by(sub("^notify\\.mobile_app_"; "notify."))' 2>/dev/null)
    count=$(echo "${found:-[]}" | jq 'length' 2>/dev/null || echo 0)

    if [ "${count}" -eq 1 ]; then
        # Forme entité de préférence (notify.send_message), sinon le service.
        echo "${found}" | jq -r '.[0] | (map(select(startswith("notify.mobile_app_") | not)) + .) | .[0]'
        return 0
    fi
    if [ "${count}" -gt 1 ]; then
        bashio::log.warning "Plusieurs téléphones admin différents dans les intégrations SDR ($(echo "${found}" | jq -r 'map(.[0]) | join(", ")')) : aucun envoi. Renseigne l'option admin_notify_target." >&2
    fi
    return 1
}

notify_call() {
    # notify_call <chemin> <json> <cible affichée>
    local rc=0
    ha_post "$1" "$2" "${NOTIFY_TIMEOUT}" || rc=$?
    case "${rc}" in
        0) ;;
        2) bashio::log.warning "Envoi lent vers $3 (pas de réponse de Home Assistant en ${NOTIFY_TIMEOUT} s) : la notification peut arriver en retard" ;;
        *) bashio::log.warning "Notification impossible vers $3" ;;
    esac
}

send_phone() {
    # send_phone <titre> <message> [étiquette, adguardhome_sync_pause par défaut]
    local target payload
    target=$(resolve_notify_target) || return 0
    [ -z "${target}" ] && return 0

    # Entité notify (notify.xxx présente dans les états) -> notify.send_message
    if [[ "${target}" == notify.* ]] && ha_get "/states/${target}" | jq -e '.entity_id' >/dev/null 2>&1; then
        payload=$(jq -n --arg e "${target}" --arg t "$1" --arg m "$2" \
            '{entity_id: $e, title: $t, message: $m}')
        notify_call "/services/notify/send_message" "${payload}" "${target}"
        return 0
    fi

    # Sinon service notify.<nom>
    local service="${target#notify.}"
    payload=$(jq -n --arg t "$1" --arg m "$2" \
        --arg tag "${3:-adguardhome_sync_pause}" \
        '{title: $t, message: $m, data: {tag: $tag, notification_icon: "mdi:shield-sync"}}')
    notify_call "/services/notify/${service}" "${payload}" "notify.${service}"
}

persistent_notification() {
    # persistent_notification <titre> <message> [identifiant]
    ha_post "/services/persistent_notification/create" \
        "$(jq -n --arg t "$1" --arg m "$2" --arg id "${3:-${NOTIFICATION_ID}}" \
            '{title: $t, message: $m, notification_id: $id}')" \
        || bashio::log.warning "Notification persistante non créée"
}

dismiss_persistent_notification() {
    # dismiss_persistent_notification [identifiant]
    ha_post "/services/persistent_notification/dismiss" \
        "$(jq -n --arg id "${1:-${NOTIFICATION_ID}}" '{notification_id: $id}')" || true
}

# --- Bascules -----------------------------------------------------------------
enter_pause() {
    # enter_pause <reason> <at_startup: true|false>
    local reason="$1" startup="$2" lang title message since
    touch "${PAUSE_FLAG}"
    lang=$(ha_lang)

    if [ "${lang}" = "fr" ]; then
        title="⏸️ AdGuardHome Sync en pause"
        if [ "${startup}" = "true" ]; then
            message="Démarrage en pause : $(reason_text fr "${reason}"). Les répliques ne sont pas modifiées ; la synchronisation reprendra seule quand l'origine sera de nouveau disponible."
        else
            message="Synchronisation suspendue : $(reason_text fr "${reason}"). Les répliques ne sont pas modifiées ; la synchronisation reprendra seule quand l'origine sera de nouveau disponible."
        fi
    else
        title="⏸️ AdGuardHome Sync paused"
        if [ "${startup}" = "true" ]; then
            message="Started paused: $(reason_text en "${reason}"). Replicas are left untouched; sync resumes on its own once the origin is available again."
        else
            message="Sync suspended: $(reason_text en "${reason}"). Replicas are left untouched; sync resumes on its own once the origin is available again."
        fi
    fi

    # Même coupure, déjà signalée avant un redémarrage de l'app : pas de nouvel
    # évènement ni de notification téléphone. La notification persistante est
    # recréée (même identifiant : pas de doublon), car elle disparaît si Home
    # Assistant a redémarré entre-temps.
    if [ -f "${PAUSE_MARKER}" ]; then
        since=$(jq -r '.since // empty' "${PAUSE_MARKER}" 2>/dev/null)
        [ -z "${since}" ] && since="$(date -Iseconds)"
        write_status "paused" "${reason}" "${since}"
        bashio::log.warning "PAUSE (coupure déjà signalée, en cours depuis ${since}) : $(reason_text fr "${reason}")"
        persistent_notification "${title}" "${message}"
        return 0
    fi

    since="$(date -Iseconds)"
    write_status "paused" "${reason}" "${since}"
    if ! { jq -n --arg since "${since}" --arg reason "${reason}" '{since: $since, reason: $reason}' \
            > "${PAUSE_MARKER}.tmp" 2>/dev/null && mv "${PAUSE_MARKER}.tmp" "${PAUSE_MARKER}"; }; then
        bashio::log.warning "Impossible d'enregistrer la pause dans ${PAUSE_MARKER}"
    fi

    bashio::log.warning "PAUSE : $(reason_text fr "${reason}")"
    fire_event "adguardhome_sync_paused" "${reason}"
    persistent_notification "${title}" "${message}"
    send_phone "${title}" "${message}"
}

leave_pause() {
    local lang title message
    rm -f "${PAUSE_FLAG}" "${PAUSE_MARKER}"
    write_status "running" "" "$(date -Iseconds)"
    lang=$(ha_lang)

    local name n_fr="" n_en=""
    name=$(origin_name)
    if [ -n "${name}" ]; then
        n_fr=" « ${name} »"
        n_en=" \"${name}\""
    fi

    if [ "${lang}" = "fr" ]; then
        title="▶️ AdGuardHome Sync a repris"
        message="L'origine${n_fr} est de nouveau disponible : la synchronisation reprend."
    else
        title="▶️ AdGuardHome Sync resumed"
        message="The origin${n_en} is available again: sync resumes."
    fi

    bashio::log.info "REPRISE : l'origine${n_fr} est de nouveau disponible"
    fire_event "adguardhome_sync_resumed" ""
    dismiss_persistent_notification
    send_phone "${title}" "${message}"
}
