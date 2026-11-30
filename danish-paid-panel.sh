#!/data/data/com.termux/files/usr/bin/bash

# ======================================
# DANISH PAID PANEL：主程序
#       DANISH PAID PANEL
# ======================================
# DANISH PAID PANEL：主程序

GREEN='\033[1;32m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
RED='\033[1;31m'
YELLOW='\033[1;33m'
PURPLE='\033[1;35m'
RESET='\033[0m'

TMP_DIR="/data/local/tmp"
CHANNEL="https://whatsapp.com/channel/0029Vb9KKE9EQIas4fPYVG1c"
TERMUX_BASH="/data/data/com.termux/files/usr/bin/bash"
TERMUX_PATH="/data/data/com.termux/files/usr/bin:/system/bin:/system/xbin"

FILES=()
SELECTED=""

# 在线更新设置
# 设置此工具所使用的 GitHub 仓库所有者和仓库名称。
GITHUB_OWNER="Amir03218321"
GITHUB_REPO="DANISH-PAID-PANEL"
GITHUB_BRANCH="main"
# 此独立仓库仅用于提交改进建议（请先在 GitHub 创建）。
IMPROVEMENT_REPO="DANIX-IMPROVEMENTS"
IMPROVEMENT_BRANCH="main"
# 发布前，请设置已部署的安全 API 代理地址。
# Paste the deployed Cloudflare Worker base URL here later (no trailing slash).
WORKER_BASE_URL="https://danish-paid-panel-control.hahatechnology251.workers.dev"
ACCESS_REQUEST_API="${WORKER_BASE_URL%/}/api/request"
ACCESS_CHECK_API="${WORKER_BASE_URL%/}/api/check"
CONTROL_API="${WORKER_BASE_URL%/}/api/control"
PUBLIC_SCRIPT_FILE="danish-paid-panel.sh"
COMMAND_NAME="danish-paid-panel"
APP_VERSION="1.0.2"

# 音乐与语音系统（仅添加此系统，原有功能保持不变）。
# 请填写 DANISH-ARMY-MUSIC 仓库的 ZIP 下载地址。
MUSIC_REPO_ZIP_URL="https://github.com/Amir03218321/DANISH-ARMY-MUSIC/archive/refs/heads/main.zip"
MUSIC_DIR="$HOME/.danish-army-music"
MUSIC_ZIP_TEMP="$HOME/.danish-army-music-download.zip"
MUSIC_FILES=(
    maintenance.mp3
    new_update.mp3
    channel_gate.mp3
    main_menu.mp3
    file_control.mp3
    tmp_files.mp3
    panel_download.mp3
    driver_download.mp3
    update.mp3
    execute_file.mp3
    delete_file.mp3
    improvement_id.mp3
)

MUSIC_PLAYER_PID=""

stop_manager_audio() {
    if [[ -n "${MUSIC_PLAYER_PID:-}" ]]; then
        kill "$MUSIC_PLAYER_PID" >/dev/null 2>&1 || true
        wait "$MUSIC_PLAYER_PID" 2>/dev/null || true
        MUSIC_PLAYER_PID=""
    fi
    if false; then
        termux-media-player stop >/dev/null 2>&1 || true
    fi
}

play_manager_audio() {
    local audio_path="$MUSIC_DIR/$1"
    stop_manager_audio
    [[ -s "$audio_path" ]] || return 0

    # 优先使用 Termux:API；不可用时在后台使用 MPV。
    if false; then
        termux-media-player play "$audio_path" >/dev/null 2>&1 || true
    elif command -v mpv >/dev/null 2>&1; then
        mpv --no-video --no-terminal --really-quiet "$audio_path" \
            </dev/null >/dev/null 2>&1 &
        MUSIC_PLAYER_PID=$!
    fi
}

prepare_manager_audio() {
    local audio_name missing=0 extracted=0 zip_entry
    mkdir -p "$MUSIC_DIR" 2>/dev/null || return 0
    for audio_name in "${MUSIC_FILES[@]}"; do
        [[ -s "$MUSIC_DIR/$audio_name" ]] || missing=1
    done
    # 仅当至少一个音频文件缺失时才下载 ZIP。
    (( missing == 1 )) || return 0
    if [[ "$MUSIC_REPO_ZIP_URL" == *"YOUR_GITHUB_USERNAME"* ]] || [[ -z "$MUSIC_REPO_ZIP_URL" ]]; then
        echo -e "${YELLOW}MUSIC REPOSITORY LINK IS NOT CONFIGURED YET. AUDIO DOWNLOAD SKIPPED.${RESET}"
        return 0
    fi
    if ! command -v curl >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; then
        echo -e "${YELLOW}MUSIC DOWNLOAD NEEDS CURL AND UNZIP. AUDIO WILL BE SKIPPED FOR THIS LAUNCH.${RESET}"
        return 0
    fi
    echo -e "${CYAN}DOWNLOADING DANISH ARMY MUSIC PACK...${RESET}"
    rm -f "$MUSIC_ZIP_TEMP"
    if ! curl -fL --retry 2 --connect-timeout 10 --max-time 120 "$MUSIC_REPO_ZIP_URL" -o "$MUSIC_ZIP_TEMP" || [[ ! -s "$MUSIC_ZIP_TEMP" ]]; then
        echo -e "${YELLOW}MUSIC PACK DOWNLOAD FAILED. THE MANAGER WILL CONTINUE WITHOUT AUDIO.${RESET}"
        rm -f "$MUSIC_ZIP_TEMP"
        return 0
    fi
    for audio_name in "${MUSIC_FILES[@]}"; do
        [[ -s "$MUSIC_DIR/$audio_name" ]] && continue
        # GitHub ZIP 包含一个顶层目录；仅提取预期的文件名。
        zip_entry="$(unzip -Z1 "$MUSIC_ZIP_TEMP" 2>/dev/null | grep -E "^[^/]+/${audio_name//./\\.}$" | head -n 1)"
        if [[ -n "$zip_entry" ]] && unzip -p "$MUSIC_ZIP_TEMP" "$zip_entry" > "$MUSIC_DIR/$audio_name" 2>/dev/null && [[ -s "$MUSIC_DIR/$audio_name" ]]; then
            extracted=$((extracted + 1))
        else
            rm -f "$MUSIC_DIR/$audio_name"
        fi
    done
    rm -f "$MUSIC_ZIP_TEMP"
    echo -e "${GREEN}MUSIC PACK CHECK COMPLETE. NEW FILES SAVED: $extracted${RESET}"
}

# 远程所有者控制（维护模式与强制最低版本）。
CONTROL_URL="$CONTROL_API"

# 驱动下载设置。
DRIVER_API="https://api.github.com/repos/Amir03218321/DANISH-DRIVERS/contents"
DRIVER_RAW="https://raw.githubusercontent.com/Amir03218321/DANISH-DRIVERS/main"
DRIVER_LIST_TEMP="$HOME/danish-driver-list.json"
DRIVER_TEMP="$HOME/danish-driver-download.tmp"
DRIVER_FILES=()

# 面板下载设置（这是面板资源仓库，与本管理器更新仓库分开）。
PANEL_API="https://api.github.com/repos/Amir03218321/DANISH-ARMY-PANEL/contents?ref=main"
PANEL_PROXY_URL="https://danish-download-proxy.hahatechnology251.workers.dev"
PANEL_LIST_TEMP="$HOME/danish-panel-list.json"
PANEL_TEMP="$HOME/danish-panel-download.tmp"
PANEL_PRIVATE_DIR="$HOME/.danish-army-panels"
PANEL_MANIFEST="$PANEL_PRIVATE_DIR/panel-files.list"
PANEL_FILES=()

banner() {
    clear
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════╗"
    echo "║         DANISH PAID PANEL          ║"
    echo "╚════════════════════════════════════╝"
    echo -e "${RESET}"
}

file_control_style() {
    echo
    echo -e "${GREEN}╔════════════════════════════════════╗${RESET}"
    echo -e "${YELLOW}║         FILE CONTROL PANEL         ║${RESET}"
    printf "${CYAN}║ VERSION: %-26s ║${RESET}\n" "$APP_VERSION"
    echo -e "${RED}╠════════════════════════════════════╣${RESET}"
    printf "${GREEN}║ SELECTED: %-25.25s ║${RESET}\n" "${SELECTED##*/}"
    echo -e "${YELLOW}╠════════════════════════════════════╣${RESET}"
    echo -e "${GREEN}║  1. EXECUTE FILE ▶                 ║${RESET}"
    echo -e "${CYAN}║  2. CHANGE PERMISSION              ║${RESET}"
    echo -e "${WHITE}║  3. VIEW FILE                      ║${RESET}"
    echo -e "${RED}║  4. DELETE FILE                    ║${RESET}"
    echo -e "${YELLOW}║  5. BACK TO FILE LIST              ║${RESET}"
    echo -e "${GREEN}╚════════════════════════════════════╝${RESET}"
    echo
}

main_menu_style() {
    echo
    echo -e "${GREEN}╔════════════════════════════════════╗${RESET}"
    echo -e "${YELLOW}║          MAIN CONTROL PANEL        ║${RESET}"
    printf "${CYAN}║ VERSION: %-26s ║${RESET}\n" "$APP_VERSION"
    echo -e "${RED}╠════════════════════════════════════╣${RESET}"
    echo -e "${GREEN}║  1. SHOW ALL TMP FILES             ║${RESET}"
    echo -e "${CYAN}║  2. SELECT FILE                    ║${RESET}"
    echo -e "${WHITE}║  3. REFRESH FILE LIST              ║${RESET}"
    echo -e "${YELLOW}║  4. JOIN WHATSAPP CHANNEL          ║${RESET}"
    echo -e "${GREEN}║  5. PANEL DOWNLOAD                 ║${RESET}"
    echo -e "${CYAN}║  6. DRIVER DOWNLOAD                ║${RESET}"
    echo -e "${RED}║  7. EXIT                           ║${RESET}"
    echo -e "${YELLOW}║  8. CHECK FOR UPDATES              ║${RESET}"
    echo -e "${CYAN}║  9. SEND IMPROVEMENT REQUEST       ║${RESET}"
    echo -e "${PURPLE}║ 10. OWNER INFO                     ║${RESET}"
    echo -e "${GREEN}╚════════════════════════════════════╝${RESET}"
    echo
}

pause() {
    echo
    read -r -p "Press ENTER to continue..."
}

quote_path() {
    local s="${1//\'/\'\\\'\'}"
    printf "'%s'" "$s"
}

open_channel() {
    if command -v termux-open-url >/dev/null 2>&1; then
        termux-open-url "$CHANNEL"
    elif command -v am >/dev/null 2>&1; then
        am start -a android.intent.action.VIEW -d "$CHANNEL"
    else
        echo "Open this channel manually: $CHANNEL"
    fi
}

open_owner_info() {
    local owner_url="https://wa.me/923247448664"
    echo -e "${CYAN}OPENING OWNER WHATSAPP CHAT...${RESET}"
    if command -v termux-open-url >/dev/null 2>&1; then
        termux-open-url "$owner_url" || echo "If WhatsApp did not open, visit: $owner_url"
    elif command -v am >/dev/null 2>&1; then
        am start -a android.intent.action.VIEW -d "$owner_url" || echo "If WhatsApp did not open, visit: $owner_url"
    else
        echo "Contact the owner here: $owner_url"
    fi
}

channel_gate() {
    local answer
    play_manager_audio "channel_gate.mp3"
    while true; do
        banner
        echo -e "${CYAN}OPENING WHATSAPP CHANNEL...${RESET}"
        open_channel
        echo
        echo -e "${YELLOW}HAVE YOU JOINED OUR CHANNEL?${RESET}"
        echo
        echo -e "${GREEN}1. YES${RESET}"
        echo -e "${RED}2. NO - OPEN CHANNEL AGAIN${RESET}"
        echo
        read -r -p "SELECT: " answer
        answer="$(printf '%s' "$answer" | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]')"
        case "$answer" in
            1|YES)
                echo -e "${GREEN}WELCOME TO DANISH ARMY!${RESET}"
                sleep 1
                return 0
                ;;
            2|NO)
                echo -e "${YELLOW}JOINING IS REQUIRED. PLEASE JOIN THE CHANNEL FIRST.${RESET}"
                sleep 1
                ;;
            *)
                echo -e "${RED}INVALID SELECTION! PLEASE CHOOSE YES OR NO.${RESET}"
                sleep 1
                ;;
        esac
    done
}


# GitHub 访问审批验证。
# 所有者通过将生成的用户 ID 添加到 approved-users.txt 来批准访问。
# 文件位于仓库根目录。请勿在此处放置密码或私有令牌。
ACCESS_LIST_URL="https://raw.githubusercontent.com/${GITHUB_OWNER}/${GITHUB_REPO}/${GITHUB_BRANCH}/approved-users.txt"
ACCESS_REQUEST_URL="https://github.com/${GITHUB_OWNER}/${GITHUB_REPO}/issues/new"
DANIX_USER_DIR="${HOME}/.danix"
DANIX_USER_ID_FILE="${DANIX_USER_DIR}/user-id"
ACCESS_REQUEST_PENDING_FILE="${DANIX_USER_DIR}/access-request-pending"

open_github_url() {
    local url="$1"
    if command -v termux-open-url >/dev/null 2>&1; then
        termux-open-url "$url"
    elif command -v am >/dev/null 2>&1; then
        am start -a android.intent.action.VIEW -d "$url" >/dev/null 2>&1
    else
        echo "Open this URL manually: $url"
    fi
}

ensure_danix_user_id() {
    mkdir -p "$DANIX_USER_DIR"
    if [[ ! -s "$DANIX_USER_ID_FILE" ]]; then
        local generated_id
        generated_id="$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n' | tr 'a-f' 'A-F')"
        [[ -n "$generated_id" ]] || { echo "Could not create User ID."; exit 1; }
        printf '%s\n' "$generated_id" > "$DANIX_USER_ID_FILE"
        chmod 600 "$DANIX_USER_ID_FILE"
    fi
    DANIX_USER_ID="$(tr -d '\r\n' < "$DANIX_USER_ID_FILE")"
    play_manager_audio "improvement_id.mp3"
}

submit_access_request_once() {
    local response="" http_code="" payload=""
    [[ -n "${DANIX_USER_ID:-}" ]] || ensure_danix_user_id
    if ! [[ "$DANIX_USER_ID" =~ ^[A-F0-9]{16}$ ]]; then
        echo -e "${RED}INVALID OR EMPTY USER ID. REQUEST CANCELLED.${RESET}"
        return 1
    fi
    if [[ "$WORKER_BASE_URL" == *"YOUR-CLOUDFLARE-WORKER"* ]] || [[ -z "$WORKER_BASE_URL" ]]; then
        echo -e "${YELLOW}CLOUDFLARE WORKER URL IS NOT CONFIGURED YET.${RESET}"
        echo "The owner must add the deployed Worker URL before access requests can be sent."
        return 1
    fi
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "${RED}CURL IS REQUIRED. INSTALL IT WITH: pkg install curl -y${RESET}"
        return 1
    fi
    printf '%s|%s\n' "$DANIX_USER_ID" "$APP_VERSION" > "$ACCESS_REQUEST_PENDING_FILE"
    chmod 600 "$ACCESS_REQUEST_PENDING_FILE"
    payload="$(printf '{"userId":"%s","appVersion":"%s"}' "$DANIX_USER_ID" "$APP_VERSION")"
    response="$(curl -sS --connect-timeout 10 --max-time 25 \
        -X POST "$ACCESS_REQUEST_API" \
        -H 'Content-Type: application/json' -H 'Accept: application/json' \
        --data "$payload" -w $'\nDANIX_HTTP_STATUS:%{http_code}' 2>&1)" || true
    http_code="$(printf '%s\n' "$response" | sed -n 's/^DANIX_HTTP_STATUS://p' | tail -n 1)"
    response="$(printf '%s\n' "$response" | sed '/^DANIX_HTTP_STATUS:/d')"
    if [[ "$http_code" =~ ^2[0-9][0-9]$ ]] && printf '%s' "$response" | grep -q '"ok"[[:space:]]*:[[:space:]]*true'; then
        rm -f "$ACCESS_REQUEST_PENDING_FILE"
        if printf '%s' "$response" | grep -q '"status"[[:space:]]*:[[:space:]]*"ALREADY_APPROVED"'; then
            echo -e "${GREEN}YOUR USER ID IS ALREADY APPROVED.${RESET}"
        else
            echo -e "${GREEN}ACCESS REQUEST SENT. WAIT FOR OWNER APPROVAL.${RESET}"
        fi
        echo -e "${WHITE}USER ID: ${DANIX_USER_ID}${RESET}"
        return 0
    fi
    echo -e "${YELLOW}REQUEST COULD NOT BE CONFIRMED. IT WILL BE RETRIED LATER.${RESET}"
    [[ -n "$http_code" ]] && echo "HTTP STATUS: $http_code"
    echo "$response"
    return 1
}

github_access_check() {
    local response http_code
    [[ "${DANIX_USER_ID:-}" =~ ^[A-F0-9]{16}$ ]] || return 1
    [[ "$WORKER_BASE_URL" != *"YOUR-CLOUDFLARE-WORKER"* ]] || return 2
    response="$(curl -sS --connect-timeout 8 --max-time 18 \
        -H 'Accept: application/json' \
        "${ACCESS_CHECK_API}?userId=${DANIX_USER_ID}&appVersion=${APP_VERSION}" \
        -w $'\nDANIX_HTTP_STATUS:%{http_code}' 2>/dev/null)" || return 2
    http_code="$(printf '%s\n' "$response" | sed -n 's/^DANIX_HTTP_STATUS://p' | tail -n 1)"
    response="$(printf '%s\n' "$response" | sed '/^DANIX_HTTP_STATUS:/d')"
    [[ "$http_code" == "200" ]] || return 2
    printf '%s' "$response" | grep -q '"ok"[[:space:]]*:[[:space:]]*true' || return 2
    if printf '%s' "$response" | grep -q '"blocked"[[:space:]]*:[[:space:]]*true'; then
        echo -e "${RED}YOUR USER ID IS BLOCKED BY THE OWNER.${RESET}"
        return 1
    fi
    if printf '%s' "$response" | grep -q '"approvalStatus"[[:space:]]*:[[:space:]]*"EXPIRED"'; then
        echo -e "${YELLOW}YOUR APPROVAL HAS EXPIRED.${RESET}"
        return 1
    fi
    if printf '%s' "$response" | grep -q '"approved"[[:space:]]*:[[:space:]]*true'; then
        local lifetime expires remaining
        lifetime="$(printf '%s' "$response" | grep -o '"lifetime"[[:space:]]*:[[:space:]]*[^,}]*' | head -n1 | sed 's/.*://;s/[[:space:]]//g')"
        expires="$(printf '%s' "$response" | grep -o '"expiresAtISO"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n1 | cut -d'"' -f4)"
        remaining="$(printf '%s' "$response" | grep -o '"remainingDays"[[:space:]]*:[[:space:]]*[0-9]*' | head -n1 | grep -o '[0-9]*$')"
        echo -e "${GREEN}ACCESS APPROVED.${RESET}"
        if [[ "$lifetime" == "true" ]]; then
            echo -e "${CYAN}APPROVAL DURATION: LIFETIME${RESET}"
        else
            echo -e "${CYAN}APPROVAL EXPIRES: ${expires:-Not provided}${RESET}"
            echo -e "${CYAN}APPROVAL REMAINING: ${remaining:-0} DAY(S)${RESET}"
        fi
        return 0
    fi
    return 1
}

github_access_gate() {
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "${RED}CURL IS REQUIRED FOR ACCESS CHECK.${RESET}"
        echo "Install it with: pkg install curl -y"
        exit 1
    fi
    ensure_danix_user_id
    if [[ "$WORKER_BASE_URL" == *"YOUR-CLOUDFLARE-WORKER"* ]]; then
        echo -e "${YELLOW}CLOUDFLARE WORKER URL IS NOT CONFIGURED.${RESET}"
        echo "Add the Worker URL near the top of this script after deployment."
        exit 1
    fi
    while true; do
        banner
        echo -e "${CYAN}             DANISH PAID PANEL ACCESS CHECK${RESET}"
        echo
        if github_access_check; then
            sleep 1
            return 0
        else
            local check_result=$?
            if [[ "$check_result" -eq 2 ]]; then
                echo -e "${RED}CLOUDFLARE ACCESS CHECK FAILED.${RESET}"
                echo "Check internet and Worker configuration."
            else
                echo -e "${YELLOW}YOUR ACCESS IS NOT APPROVED YET.${RESET}"
            fi
        fi
        echo
        echo -e "${WHITE}YOUR USER ID: ${GREEN}${DANIX_USER_ID}${RESET}"
        echo
        echo -e "${GREEN}1. SEND ACCESS REQUEST${RESET}"
        echo -e "${CYAN}2. CHECK APPROVAL AGAIN${RESET}"
        echo -e "${RED}3. EXIT${RESET}"
        echo
        read -r -p "SELECT: " access_choice
        case "$access_choice" in
            1) submit_access_request_once; pause ;;
            2) echo "Checking approval..." ;;
            3) echo "Access request closed."; exit 0 ;;
            *) echo -e "${RED}INVALID OPTION.${RESET}"; pause ;;
        esac
    done
}

url_encode() {
    local LC_ALL=C
    local input="$1" output="" c hex i
    for ((i=0; i<${#input}; i++)); do
        c="${input:i:1}"
        case "$c" in
            [a-zA-Z0-9.~_-]) output+="$c" ;;
            ' ') output+="%20" ;;
            *)
                printf -v hex '%%%02X' "'$c"
                output+="$hex"
                ;;
        esac
    done
    printf '%s' "$output"
}

send_improvement_request() {
    play_manager_audio "improvement_id.mp3"
    banner
    echo -e "${CYAN}          DANIX IMPROVEMENT REQUEST${RESET}"
    echo
    echo "Write your idea or improvement request below."
    echo "Do not include passwords, private keys, or personal information."
    echo
    printf "Improvement title: "
    local title
    IFS= read -r title
    if [[ -z "${title//[[:space:]]/}" ]]; then
        echo -e "${RED}TITLE CANNOT BE EMPTY.${RESET}"
        pause
        return
    fi

    echo
    echo "Describe the improvement. Finish with an empty line:"
    local body="" line
    while IFS= read -r line; do
        [[ -z "$line" ]] && break
        body+="${line}"$'\\n'
    done
    if [[ -z "${body//[[:space:]]/}" ]]; then
        echo -e "${RED}DESCRIPTION CANNOT BE EMPTY.${RESET}"
        pause
        return
    fi

    local issue_url encoded_title encoded_body
    encoded_title="$(url_encode "$title")"
    encoded_body="$(url_encode "DANIX User ID: ${DANIX_USER_ID}\n\nImprovement:\n${body}")"
    issue_url="https://github.com/${GITHUB_OWNER}/${IMPROVEMENT_REPO}/issues/new?title=${encoded_title}&body=${encoded_body}"

    echo
    echo -e "${GREEN}OPENING THE SEPARATE IMPROVEMENT REPOSITORY...${RESET}"
    echo "Review the prefilled text and press Submit on GitHub."
    open_github_url "$issue_url"
    pause
}


root_check() {
    if ! command -v su >/dev/null 2>&1 || ! su -c "test -d '$TMP_DIR'"; then
        echo -e "${RED}ROOT ACCESS REQUIRED OR ROOT MANAGER UNAVAILABLE!${RESET}"
        exit 1
    fi
}

refresh_files() {
    mapfile -d '' -t FILES < <(su -c "find '$TMP_DIR' -maxdepth 1 -type f -print0" 2>/dev/null)
}

show_files() {
    play_manager_audio "tmp_files.mp3"
    refresh_files
    echo
    echo -e "${CYAN}══════════ TMP FILE DATABASE ══════════${RESET}"
    echo -e "${WHITE}DANISH PAID PANEL VERSION: ${APP_VERSION}${RESET}"
    if [ "${#FILES[@]}" -eq 0 ]; then
        echo -e "${YELLOW}NO FILES FOUND!${RESET}"
        return
    fi
    for i in "${!FILES[@]}"; do
        echo
        echo -e "${GREEN}[$((i+1))]${RESET} ${WHITE}${FILES[$i]##*/}${RESET}"
    done
    echo
    echo -e "${CYAN}TOTAL FILES: ${#FILES[@]}${RESET}"
}

select_file() {
    show_files
    [ "${#FILES[@]}" -gt 0 ] || return 1
    echo
    read -r -p "ENTER FILE NUMBER: " number
    if ! [[ "$number" =~ ^[0-9]+$ ]] || [ "$number" -lt 1 ] || [ "$number" -gt "${#FILES[@]}" ]; then
        echo -e "${RED}INVALID FILE SELECTION!${RESET}"
        return 1
    fi
    SELECTED="${FILES[$((number-1))]}"
    if ! su -c "test -f $(quote_path "$SELECTED")"; then
        echo -e "${RED}FILE NO LONGER EXISTS!${RESET}"
        return 1
    fi
}

view_file() {
    echo
    echo -e "${CYAN}FILE PREVIEW${RESET}"
    echo -e "${WHITE}FILE: ${SELECTED##*/}${RESET}"
    echo
    su -c "sed -n '1,60p' $(quote_path "$SELECTED")"
    echo
    echo -e "${YELLOW}FIRST 60 LINES SHOWN${RESET}"
}

execute_file() {
    play_manager_audio "execute_file.mp3"
    if [[ "$SELECTED" != *.sh ]]; then
        echo -e "${RED}ONLY .SH FILES ARE SUPPORTED!${RESET}"
        return
    fi
    if ! su -c "test -r $(quote_path "$SELECTED")"; then
        echo -e "${RED}FILE CANNOT BE READ!${RESET}"
        return
    fi
    if ! su -c "test -x $(quote_path "$TERMUX_BASH")"; then
        echo -e "${RED}TERMUX BASH NOT FOUND OR NOT EXECUTABLE!${RESET}"
        return
    fi
    echo
    echo -e "${RED}WARNING: THIS FILE WILL RUN WITH ROOT PRIVILEGES!${RESET}"
    echo -e "${YELLOW}Only run scripts you personally trust and have inspected.${RESET}"
    view_file
    read -r -p "TYPE YES TO CONFIRM: " confirm
    if [ "$confirm" = "YES" ]; then
        local dir="${SELECTED%/*}"
        local base="${SELECTED##*/}"
        su -c "cd $(quote_path "$dir") && export PATH=$(quote_path "$TERMUX_PATH") && exec $(quote_path "$TERMUX_BASH") $(quote_path "$base")"
        local result=$?
        if [ "$result" -eq 0 ]; then
            echo -e "${GREEN}EXECUTION COMPLETED SUCCESSFULLY!${RESET}"
        else
            echo -e "${RED}EXECUTION FAILED! EXIT CODE: $result${RESET}"
        fi
    else
        echo -e "${YELLOW}EXECUTION CANCELLED!${RESET}"
    fi
}

permission_menu() {
    echo
    echo -e "${CYAN}════════ PERMISSION CONTROL ════════${RESET}"
    echo -e "${GREEN}1. 700 - OWNER ONLY${RESET}"
    echo -e "${GREEN}2. 755 - OWNER WRITE, ALL EXECUTE${RESET}"
    echo -e "${WHITE}3. BACK${RESET}"
    echo
    read -r -p "SELECT PERMISSION: " perm
    case "$perm" in
        1) mode="700" ;;
        2) mode="755" ;;
        3) return ;;
        *) echo -e "${RED}INVALID PERMISSION!${RESET}"; return ;;
    esac
    if su -c "chmod $mode $(quote_path "$SELECTED")"; then
        echo -e "${GREEN}PERMISSION CHANGED: $mode${RESET}"
    else
        echo -e "${RED}PERMISSION CHANGE FAILED!${RESET}"
    fi
}

delete_file() {
    play_manager_audio "delete_file.mp3"
    echo
    echo -e "${RED}SELECTED FILE: ${SELECTED##*/}${RESET}"
    read -r -p "TYPE DELETE TO CONFIRM: " confirm
    if [ "$confirm" = "DELETE" ]; then
        if su -c "rm -f $(quote_path "$SELECTED")"; then
            echo -e "${GREEN}FILE DELETED SUCCESSFULLY!${RESET}"
            SELECTED=""
        else
            echo -e "${RED}DELETE FAILED!${RESET}"
        fi
    else
        echo -e "${YELLOW}DELETE CANCELLED!${RESET}"
    fi
}

download_repo_script() {
    local kind="$1" api="$2" raw="$3" list_temp="$4" temp_file="$5"
    local -n names_ref="$6"
    local label="$7"

    banner
    echo -e "${GREEN}╔════════════════════════════════════╗${RESET}"
    printf "${YELLOW}║ %-34s ║${RESET}\n" "$label"
    echo -e "${GREEN}╚════════════════════════════════════╝${RESET}"

    if ! command -v curl >/dev/null 2>&1; then
        echo -e "${RED}CURL NOT FOUND! Install: pkg install curl -y${RESET}"
        pause
        return
    fi

    echo -e "${CYAN}FETCHING FILE LIST FROM GITHUB...${RESET}"
    rm -f "$list_temp"
    if ! curl -fsSL --retry 2 -H "Accept: application/vnd.github+json" "$api" -o "$list_temp"; then
        echo -e "${RED}COULD NOT FETCH FILE LIST!${RESET}"
        rm -f "$list_temp"
        pause
        return
    fi

    mapfile -t names_ref < <(grep -oE '"name"[[:space:]]*:[[:space:]]*"[^"]+\.sh"' "$list_temp" | sed -E 's/.*"([^"]+)"$/\1/' | sort)
    rm -f "$list_temp"

    if [ "${#names_ref[@]}" -eq 0 ]; then
        echo -e "${RED}NO $kind FILES FOUND!${RESET}"
        pause
        return
    fi

    echo
    for i in "${!names_ref[@]}"; do
        printf "${YELLOW}[%02d]${RESET} ${WHITE}%s${RESET}\n" "$((i+1))" "${names_ref[$i]}"
    done
    echo
    printf "TOTAL %s FILES: %s\n" "$kind" "${#names_ref[@]}"
    read -r -p "SELECT $kind NUMBER: " chosen
    if ! [[ "$chosen" =~ ^[0-9]+$ ]] || [ "$chosen" -lt 1 ] || [ "$chosen" -gt "${#names_ref[@]}" ]; then
        echo -e "${RED}INVALID SELECTION!${RESET}"
        pause
        return
    fi

    local filename="${names_ref[$((chosen-1))]}"
    local dest
    if [[ "$kind" == "PANEL" ]]; then
        dest="$PANEL_PRIVATE_DIR/$filename"
    else
        dest="$TMP_DIR/$filename"
    fi
    local encoded="${filename//%/%25}"
    encoded="${encoded// /%20}"
    encoded="${encoded//+/%2B}"
    encoded="${encoded//(/%28}"
    encoded="${encoded//)/%29}"
    encoded="${encoded//#/%23}"

    echo
    echo -e "${YELLOW}SELECTED: $filename${RESET}"
    if [[ "$kind" == "PANEL" ]]; then
        if [[ -e "$dest" ]]; then
            read -r -p "Already exists in private storage. Type YES to overwrite: " overwrite
            [ "$overwrite" = "YES" ] || { echo "Download cancelled."; pause; return; }
        fi
    elif su -c "test -e $(quote_path "$dest")"; then
        read -r -p "Already exists. Type YES to overwrite: " overwrite
        [ "$overwrite" = "YES" ] || { echo "Download cancelled."; pause; return; }
    fi

    rm -f "$temp_file"
    local download_url
    if [[ "$kind" == "PANEL" ]]; then
        download_url="${PANEL_PROXY_URL%/}/panel?file=${encoded}"
    else
        download_url="$raw/$encoded"
    fi

    if ! curl -fL --retry 2 --connect-timeout 10 --max-time 120 "$download_url" -o "$temp_file" || [ ! -s "$temp_file" ]; then
        echo -e "${RED}DOWNLOAD FAILED OR EMPTY FILE!${RESET}"
        rm -f "$temp_file"
        pause
        return
    fi

    echo
    echo -e "${YELLOW}Review downloaded script before executing it.${RESET}"
    local install_ok=0
    if [[ "$kind" == "PANEL" ]]; then
        if mkdir -p "$PANEL_PRIVATE_DIR" &&
           install -m 600 "$temp_file" "$dest"; then
            touch "$PANEL_MANIFEST"
            if ! grep -Fqx -- "$filename" "$PANEL_MANIFEST" 2>/dev/null; then
                printf '%s\n' "$filename" >> "$PANEL_MANIFEST"
            fi
        fi
        if [[ -s "$dest" ]] && grep -Fqx -- "$filename" "$PANEL_MANIFEST" 2>/dev/null; then
            install_ok=1
            echo -e "${GREEN}PANEL SAVED IN TERMUX PRIVATE STORAGE.${RESET}"
            echo "FILE: $filename"
            echo "The private original stays saved. A TMP copy is restored at startup and removed on exit."
        fi
    elif su -c "mkdir -p $(quote_path "$TMP_DIR") && cp $(quote_path "$temp_file") $(quote_path "$dest") && chmod 700 $(quote_path "$dest")"; then
        install_ok=1
        echo -e "${GREEN}$kind DOWNLOAD SUCCESS!${RESET}"
        echo "FILE: $filename"
        echo "PERMISSION: 700"
    fi
    if [[ "$install_ok" -eq 0 ]]; then
        echo -e "${RED}INSTALLATION FAILED!${RESET}"
    fi
    rm -f "$temp_file"
    pause
}

read_panel_manifest() {
    [[ -f "$PANEL_MANIFEST" ]] || return 0
    # 统一 CRLF 换行并忽略不安全或空条目。清单仅保存基本文件名。
    local filename
    while IFS= read -r filename || [[ -n "$filename" ]]; do
        filename="${filename%$'\r'}"
        [[ -n "$filename" && "$filename" != */* && "$filename" != "." && "$filename" != ".." ]] || continue
        printf '%s\n' "$filename"
    done < "$PANEL_MANIFEST"
}

stage_private_panels_to_tmp() {
    [[ -d "$PANEL_PRIVATE_DIR" && -f "$PANEL_MANIFEST" ]] || return 0
    local filename source dest staged=0 failed=0
    while IFS= read -r filename; do
        source="$PANEL_PRIVATE_DIR/$filename"
        dest="$TMP_DIR/$filename"
        [[ -s "$source" ]] || continue
        if su -c "mkdir -p $(quote_path "$TMP_DIR") && cp -p -f $(quote_path "$source") $(quote_path "$dest") && chmod 755 $(quote_path "$dest")"; then
            staged=$((staged + 1))
        else
            echo -e "${RED}COULD NOT COPY PANEL INTO TMP: $filename${RESET}"
            failed=1
        fi
    done < <(read_panel_manifest)
    if (( staged > 0 )); then
        echo -e "${GREEN}RESTORED $staged PANEL FILE(S) FROM PRIVATE STORAGE TO TMP.${RESET}"
    fi
    (( failed == 0 ))
}

cleanup_staged_panels() {
    [[ -f "$PANEL_MANIFEST" ]] || return 0
    local filename dest removed=0 failed=0
    while IFS= read -r filename; do
        dest="$TMP_DIR/$filename"
        if su -c "rm -f $(quote_path "$dest")" >/dev/null 2>&1; then
            removed=$((removed + 1))
        else
            failed=1
        fi
    done < <(read_panel_manifest)
    if (( removed > 0 )); then
        echo -e "${GREEN}CLEANUP: REMOVED $removed REGISTERED PANEL COPY/COPIES FROM TMP.${RESET}"
    fi
    (( failed == 0 ))
}

panel_download() {
    play_manager_audio "panel_download.mp3"
    download_repo_script "PANEL" "$PANEL_API" "" "$PANEL_LIST_TEMP" "$PANEL_TEMP" PANEL_FILES "PANEL DOWNLOADER"
}

driver_download() {
    play_manager_audio "driver_download.mp3"
    download_repo_script "DRIVER" "$DRIVER_API" "$DRIVER_RAW" "$DRIVER_LIST_TEMP" "$DRIVER_TEMP" DRIVER_FILES "DRIVER DOWNLOAD"
}

file_control() {
    local file_control_audio_started=0
    while [ -n "$SELECTED" ]; do
        if (( file_control_audio_started == 0 )); then
            play_manager_audio "file_control.mp3"
            file_control_audio_started=1
        fi
        if ! su -c "test -f $(quote_path "$SELECTED")"; then
            echo -e "${RED}FILE NOT FOUND!${RESET}"
            SELECTED=""
            break
        fi
        file_control_style
        read -r -p "SELECT ACTION: " action
        case "$action" in
            1) execute_file ;;
            2) permission_menu ;;
            3) view_file ;;
            4) delete_file ;;
            5) SELECTED="" ;;
            *) echo -e "${RED}INVALID OPTION!${RESET}" ;;
        esac
    done
}


check_for_updates() {
    play_manager_audio "update.mp3"
    banner
    echo -e "${CYAN}CHECKING ONLINE UPDATES...${RESET}"

    if [[ "$GITHUB_OWNER" == "YOUR_GITHUB_USERNAME" || "$GITHUB_REPO" == "YOUR_EXISTING_REPOSITORY" ]]; then
        echo -e "${RED}GITHUB SETTINGS ARE NOT CONFIGURED.${RESET}"
        echo "Set GITHUB_OWNER and GITHUB_REPO near the top of this script."
        pause
        return
    fi
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "${RED}CURL NOT FOUND. RUN: pkg install curl -y${RESET}"
        pause
        return
    fi

    local base="https://raw.githubusercontent.com/$GITHUB_OWNER/$GITHUB_REPO/$GITHUB_BRANCH"
    local version_tmp script_tmp dest backup remote_version embedded_version
    local running_script running_backup dest_backup dest_existed=0
    version_tmp="$(mktemp)" || return
    script_tmp="$(mktemp)" || { rm -f "$version_tmp"; return; }
    dest="${PREFIX:-/data/data/com.termux/files/usr}/bin/$COMMAND_NAME"
    backup="$dest.backup"
    dest_backup="$backup"

    # Also update the exact script file the user launched, not only the
    # Termux command path. This prevents an old separately-launched .sh
    # copy from remaining in use after the command itself was updated.
    running_script="$(readlink -f -- "${BASH_SOURCE[0]}" 2>/dev/null || true)"
    [[ -n "$running_script" ]] || running_script="${BASH_SOURCE[0]}"
    running_backup="$running_script.update-backup"

    if ! curl -fsSL --retry 2 "$base/VERSION" -o "$version_tmp"; then
        echo -e "${RED}COULD NOT READ VERSION FROM GITHUB.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi
    remote_version="$(tr -d '[:space:]' < "$version_tmp")"
    if ! [[ "$remote_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo -e "${RED}INVALID VERSION FILE ON GITHUB.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi

    echo -e "${WHITE}INSTALLED VERSION: $APP_VERSION${RESET}"
    echo -e "${WHITE}ONLINE VERSION:    $remote_version${RESET}"

    local -a current_parts remote_parts
    IFS=. read -r -a current_parts <<< "$APP_VERSION"
    IFS=. read -r -a remote_parts <<< "$remote_version"
    local newer=0 i current online
    for i in 0 1 2; do
        current="${current_parts[$i]:-0}"
        online="${remote_parts[$i]:-0}"
        if (( 10#$online > 10#$current )); then newer=1; break
        elif (( 10#$online < 10#$current )); then break
        fi
    done
    if [[ "$newer" -eq 0 ]]; then
        echo -e "${GREEN}YOU ARE USING THE LATEST VERSION.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi

    play_manager_audio "new_update.mp3"
    echo -e "${YELLOW}NEW VERSION FOUND: $remote_version${RESET}"
    if ! curl -fsSL --retry 2 "$base/$PUBLIC_SCRIPT_FILE" -o "$script_tmp" ||
       [[ ! -s "$script_tmp" ]] || ! bash -n "$script_tmp"; then
        echo -e "${RED}DOWNLOAD OR SHELL CHECK FAILED. NO CHANGES MADE.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi

    # 统一 Windows CRLF 换行，并允许赋值语句周围存在无害空格。
    # 提取后仍严格比较版本号。
    embedded_version="$(tr -d '\r' < "$script_tmp" | sed -nE 's/^[[:space:]]*APP_VERSION[[:space:]]*=[[:space:]]*"([0-9]+\.[0-9]+\.[0-9]+)"[[:space:]]*$/\1/p' | head -n 1 | tr -d '[:space:]')"
    if [[ -z "$embedded_version" ]]; then
        echo -e "${RED}APP_VERSION COULD NOT BE READ FROM DOWNLOADED SCRIPT. UPDATE CANCELLED.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi
    if [[ "$embedded_version" != "$remote_version" ]]; then
        echo -e "${RED}VERSION MISMATCH: VERSION FILE=$remote_version, SCRIPT=$embedded_version. UPDATE CANCELLED.${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi
    if [[ ! -f "$dest" ]]; then
        echo -e "${YELLOW}INSTALLED COMMAND NOT FOUND; IT WILL BE CREATED: $dest${RESET}"
    fi
    if [[ ! -f "$running_script" ]]; then
        echo -e "${RED}RUNNING MANAGER FILE NOT FOUND: $running_script${RESET}"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi

    # Back up every target before replacing either one.
    if [[ -f "$dest" ]]; then
        dest_existed=1
        if ! cp -p "$dest" "$dest_backup"; then
            echo -e "${RED}COMMAND BACKUP FAILED. UPDATE CANCELLED.${RESET}"
            rm -f "$version_tmp" "$script_tmp"; pause; return
        fi
    fi
    if [[ "$running_script" != "$dest" ]] && ! cp -p "$running_script" "$running_backup"; then
        echo -e "${RED}RUNNING FILE BACKUP FAILED. UPDATE CANCELLED.${RESET}"
        [[ -f "$dest_backup" ]] && mv -f "$dest_backup" "$dest"
        rm -f "$version_tmp" "$script_tmp"; pause; return
    fi

    if install -m 700 "$script_tmp" "$dest" && {
        [[ "$running_script" == "$dest" ]] || install -m 700 "$script_tmp" "$running_script"
    }; then
        rm -f "$dest_backup" "$running_backup"
        echo -e "${GREEN}UPDATE INSTALLED SUCCESSFULLY.${RESET}"
        echo -e "${GREEN}UPDATED COMMAND: $dest${RESET}"
        echo -e "${GREEN}UPDATED RUNNING FILE: $running_script${RESET}"
        # 仅在新脚本成功安装后才清理。
        # 保留正常退出时清理暂存面板的行为。
        if [[ "$PANEL_PRIVATE_DIR" == "$HOME/.danish-army-panels" ]]; then
            rm -rf -- "$PANEL_PRIVATE_DIR"
            if [[ ! -e "$PANEL_PRIVATE_DIR" ]]; then
                echo -e "${GREEN}TERMUX PRIVATE PANEL DOWNLOADS CLEARED.${RESET}"
            else
                echo -e "${YELLOW}COULD NOT CLEAR PRIVATE PANEL DOWNLOADS.${RESET}"
            fi
        fi
        # 删除 /data/local/tmp 内的所有条目，但保留或重新创建该目录。
        # 管理器和 Android 工具需要此路径保持存在。
        if su -c "if [ -d '$TMP_DIR' ]; then find '$TMP_DIR' -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; else mkdir -p '$TMP_DIR'; fi"; then
            echo -e "${GREEN}ALL CONTENTS INSIDE $TMP_DIR CLEARED AFTER UPDATE.${RESET}"
        else
            echo -e "${RED}TMP CLEANUP FAILED. CHECK ROOT PERMISSION.${RESET}"
        fi
        echo -e "${CYAN}CLOSE AND REOPEN THE TOOL TO USE VERSION $remote_version.${RESET}"
    else
        if [[ -f "$dest_backup" ]]; then
            mv -f "$dest_backup" "$dest"
        elif (( dest_existed == 0 )); then
            rm -f "$dest"
        fi
        if [[ "$running_script" != "$dest" && -f "$running_backup" ]]; then
            mv -f "$running_backup" "$running_script"
        fi
        echo -e "${RED}UPDATE FAILED. PREVIOUS VERSION RESTORED.${RESET}"
    fi
    rm -f "$version_tmp" "$script_tmp"
    pause
}


# 比较三段式数字版本：当 $1 大于或等于 $2 时返回 0。
version_at_least() {
    local left="$1" right="$2" i a b
    local -a left_parts right_parts
    [[ "$left" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$right" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 2
    IFS=. read -r -a left_parts <<< "$left"
    IFS=. read -r -a right_parts <<< "$right"
    for i in 0 1 2; do
        a="${left_parts[$i]}"; b="${right_parts[$i]}"
        a="$((10#$a))"; b="$((10#$b))"
        (( a > b )) && return 0
        (( a < b )) && return 1
    done
    return 0
}

# 维护期间或当前安装版本低于 MIN_VERSION 时阻止启动。
# 此检查需要互联网；如果无法检查 GitHub，则拒绝访问。
remote_control_gate() {
    local response http_code maintenance min_version latest_version maintenance_message update_message release_notes
    if ! command -v curl >/dev/null 2>&1; then
        echo -e "${RED}CURL IS REQUIRED TO CHECK OWNER CONTROL SETTINGS.${RESET}"
        echo "Install it with: pkg install curl -y"
        exit 1
    fi
    if [[ "$WORKER_BASE_URL" == *"YOUR-CLOUDFLARE-WORKER"* ]]; then
        echo -e "${YELLOW}CLOUDFLARE WORKER URL IS NOT CONFIGURED YET.${RESET}"
        echo "After deploying the Worker, add its HTTPS URL near the top of this script."
        exit 1
    fi
    response="$(curl -sS --connect-timeout 8 --max-time 18 \
        -H 'Accept: application/json' "$CONTROL_API" \
        -w $'\nDANIX_HTTP_STATUS:%{http_code}' 2>/dev/null)" || {
        echo -e "${RED}OWNER CONTROL CHECK FAILED. ACCESS BLOCKED.${RESET}"; exit 1;
    }
    http_code="$(printf '%s\n' "$response" | sed -n 's/^DANIX_HTTP_STATUS://p' | tail -n1)"
    response="$(printf '%s\n' "$response" | sed '/^DANIX_HTTP_STATUS:/d')"
    if [[ "$http_code" != "200" ]] || ! printf '%s' "$response" | grep -q '"ok"[[:space:]]*:[[:space:]]*true'; then
        echo -e "${RED}INVALID OR UNAVAILABLE OWNER CONTROL API. ACCESS BLOCKED.${RESET}"
        echo "$response"
        exit 1
    fi
    json_value() {
        printf '%s' "$response" | sed -nE 's/.*"'$1'"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -n1
    }
    maintenance="$(json_value maintenance)"
    min_version="$(json_value minVersion)"
    latest_version="$(json_value latestVersion)"
    maintenance_message="$(json_value maintenanceMessage)"
    update_message="$(json_value updateMessage)"
    release_notes="$(json_value releaseNotes)"
    if [[ "$maintenance" != "ON" && "$maintenance" != "OFF" ]] || \
       ! [[ "$min_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || \
       ! [[ "$latest_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo -e "${RED}INVALID OWNER CONTROL SETTINGS. ACCESS BLOCKED.${RESET}"
        exit 1
    fi
    if [[ "$maintenance" == "ON" ]]; then
        play_manager_audio "maintenance.mp3"
        echo -e "${YELLOW}DANISH PAID PANEL UNDER MAINTENANCE.${RESET}"
        [[ -n "$maintenance_message" ]] && echo "$maintenance_message"
        exit 0
    fi
    if ! version_at_least "$APP_VERSION" "$min_version"; then
        banner
        echo -e "${RED}MANDATORY UPDATE REQUIRED.${RESET}"
        echo "Installed: $APP_VERSION | Required: $min_version"
        [[ -n "$update_message" ]] && echo "$update_message"
        [[ -n "$release_notes" ]] && echo -e "\nRELEASE NOTES:\n$release_notes"
        echo
        echo "1. UPDATE NOW"
        echo "2. EXIT"
        read -r -p "SELECT: " update_choice
        case "$update_choice" in
            1) check_for_updates; echo "Reopen DANISH PAID PANEL after update."; exit 0 ;;
            *) exit 0 ;;
        esac
    fi
    if ! version_at_least "$APP_VERSION" "$latest_version"; then
        play_manager_audio "new_update.mp3"
        echo -e "${YELLOW}NEW UPDATE AVAILABLE!${RESET}"
        [[ -n "$update_message" ]] && echo "$update_message"
        [[ -n "$release_notes" ]] && echo -e "\nRELEASE NOTES:\n$release_notes"
        echo
        read -r -p "Update now? [Y/N]: " optional_choice
        case "$optional_choice" in
            Y|y) check_for_updates ;;
            *) echo "You can update later from menu: CHECK FOR UPDATES." ;;
        esac
    fi
}

show_access_time_box() {
    local response http_code lifetime remaining days hours minutes
    response="$(curl -sS --connect-timeout 5 --max-time 8 \
        -H 'Accept: application/json' \
        "${ACCESS_CHECK_API}?userId=${DANIX_USER_ID}&appVersion=${APP_VERSION}" \
        -w $'\nDANIX_HTTP_STATUS:%{http_code}' 2>/dev/null)" || {
        echo
        echo -e "${YELLOW}╭────────────────────────╮${RESET}"
        echo -e "${YELLOW}│ ACCESS TIME: UNAVAILABLE│${RESET}"
        echo -e "${YELLOW}╰────────────────────────╯${RESET}"
        echo
        return 0
    }
    http_code="$(printf '%s\n' "$response" | sed -n 's/^DANIX_HTTP_STATUS://p' | tail -n 1)"
    response="$(printf '%s\n' "$response" | sed '/^DANIX_HTTP_STATUS:/d')"

    if [[ "$http_code" != "200" ]] || ! printf '%s' "$response" | grep -q '"approved"[[:space:]]*:[[:space:]]*true'; then
        echo
        echo -e "${YELLOW}╭────────────────────────╮${RESET}"
        echo -e "${YELLOW}│ ACCESS TIME: CHECK STATUS│${RESET}"
        echo -e "${YELLOW}╰────────────────────────╯${RESET}"
        echo
        return 0
    fi

    lifetime="$(printf '%s' "$response" | grep -o '"lifetime"[[:space:]]*:[[:space:]]*[^,}]*' | head -n1 | sed 's/.*://;s/[[:space:]]//g')"
    if [[ "$lifetime" == "true" ]]; then
        echo
        echo -e "${GREEN}╭────────────────────────╮${RESET}"
        echo -e "${GREEN}│ ACCESS TIME: LIFETIME  │${RESET}"
        echo -e "${GREEN}╰────────────────────────╯${RESET}"
        echo
        return 0
    fi

    remaining="$(printf '%s' "$response" | grep -o '"remainingSeconds"[[:space:]]*:[[:space:]]*[0-9]*' | head -n1 | grep -o '[0-9]*$')"
    [[ "$remaining" =~ ^[0-9]+$ ]] || remaining=0
    days=$((remaining / 86400))
    hours=$(((remaining % 86400) / 3600))
    minutes=$(((remaining % 3600) / 60))

    echo
    echo -e "${CYAN}╭────────────────────────╮${RESET}"
    printf "${CYAN}│ TIME LEFT: %2dD %02dH %02dM │${RESET}\n" "$days" "$hours" "$minutes"
    echo -e "${CYAN}╰────────────────────────╯${RESET}"
    echo
}

main_menu() {
    while true; do
        play_manager_audio "main_menu.mp3"
        banner
        show_access_time_box
        main_menu_style
        read -r -p "SELECT OPTION: " option
        case "$option" in
            1) banner; show_files; pause ;;
            2) if select_file; then file_control; fi; pause ;;
            3) refresh_files; echo -e "${GREEN}FILE LIST REFRESHED!${RESET}"; pause ;;
            4) open_channel; pause ;;
            5) panel_download ;;
            6) driver_download ;;
            7) stop_manager_audio; cleanup_staged_panels; echo -e "${YELLOW}DANISH PAID PANEL CLOSED!${RESET}"; exit 0 ;;
            8) check_for_updates ;;
            9) send_improvement_request ;;
            10) open_owner_info; pause ;;
            *) echo -e "${RED}INVALID OPTION!${RESET}"; pause ;;
        esac
    done
}

prepare_manager_audio
ensure_danix_user_id
remote_control_gate
channel_gate
github_access_gate
root_check
trap cleanup_staged_panels EXIT
if ! stage_private_panels_to_tmp; then
    echo -e "${RED}PANEL RESTORE FAILED. ORIGINAL PRIVATE COPY WAS KEPT.${RESET}"
    exit 1
fi
main_menu
