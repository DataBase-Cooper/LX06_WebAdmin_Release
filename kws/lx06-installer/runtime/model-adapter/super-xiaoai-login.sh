# Provider flow for Xiaomi Super XiaoAI (api.miclaw.xiaomi.net / MiMo).
# Self-contained uploadable script; never compiled into ROM.
PROVIDER=super_xiaoai
SX_HOST=https://api.miclaw.xiaomi.net
SX_CHAT_URL="$SX_HOST/osbot/pc/llm/v2/chat/completions?bizId=xiaoai_pc&featureId=common&isFirstQuery=false"
SX_QUOTA_URL="$SX_HOST/osbot/pc/user/v2/status?bizId=xiaoai_pc&featureId=common"
SX_ACCOUNT=https://account.xiaomi.com
SX_AUTH2_URL="$SX_ACCOUNT/pass/serviceLoginAuth2"
SX_SERVICE_LOGIN_URL="$SX_ACCOUNT/pass/serviceLogin"
SX_SID=miclaw
SX_ANDROID_UA='Dalvik/2.1.0 (Linux; U; Android 16; 2509FPN0BC Build/BP2A.250605.031.A3)'
SX_PC_UA='miNative PC/Normal(Apple Mac16,10) Darwin/25.6.0 SDKV/0.0.1 MK/TWFjLW1pbmkubGFu L/zh-CN DEVT/UEM= DEVS/TWFj BRA/QXBwbGU= APP/Xiaomi miclaw APPV/0.0.1-beta.114+a3e3203f Chrome/144.0.7559.111'
SX_NODE_UA='node'
SX_TTL_SECONDS=72000

provider_preconnect() { HTTP_WARM_URL="$SX_HOST/"; }

sx_helper() {
    local cache_dir="/tmp/lx06-super-xiaoai-bin/$SX_HELPER_SHA"
    SX_HELPER="$cache_dir/super-xiaoai-helper"
    if [ -x "$SX_HELPER" ]; then return 0; fi
    mkdir -p /tmp/lx06-super-xiaoai-bin
    chmod 700 /tmp/lx06-super-xiaoai-bin 2>/dev/null || :
    local tmp_dir
    tmp_dir=$(mktemp -d /tmp/lx06-super-xiaoai-bin/.unpack.XXXXXX) || fail '无法创建超级小爱运行缓存。'
    sx_emit_helper_gz > "$tmp_dir/helper.gz" &&
        gzip -dc "$tmp_dir/helper.gz" > "$tmp_dir/super-xiaoai-helper" &&
        [ "$(sha256sum "$tmp_dir/super-xiaoai-helper" | cut -d ' ' -f 1)" = "$SX_HELPER_BIN_SHA" ] || {
        rm -rf "$tmp_dir"; fail '超级小爱内置组件解码或校验失败。'
    }
    rm -f "$tmp_dir/helper.gz"
    chmod 700 "$tmp_dir/super-xiaoai-helper"
    mv -f "$tmp_dir" "$cache_dir" 2>/dev/null || rm -rf "$tmp_dir"
    [ -x "$SX_HELPER" ] || fail '超级小爱内置组件不可执行。'
}

sx_trusted_url() {
    case "$1" in
        https://*) ;;
        *) return 1;;
    esac
    local rest host
    rest=${1#https://}
    host=${rest%%/*}
    host=${host%%\?*}
    host=${host%%:*}
    case "$host" in
        xiaomi.com|*.xiaomi.com|miclaw.xiaomi.net|*.miclaw.xiaomi.net|mi.com|*.mi.com|hyperos.xiaomi.com|*.hyperos.xiaomi.com) return 0;;
        *) return 1;;
    esac
}

sx_absolutize() {
    local base="$1" loc="$2" scheme_host
    case "$loc" in
        https://*) printf '%s' "$loc";;
        http://*) return 1;;
        //*) printf 'https:%s' "$loc";;
        /*)
            scheme_host=${base#https://}
            scheme_host="https://${scheme_host%%/*}"
            printf '%s%s' "$scheme_host" "$loc";;
        *)
            printf '%s/%s' "${base%/*}" "$loc";;
    esac
}

sx_jar_get() {
    local jar="$1" key="$2"
    [ -f "$jar" ] || return 1
    awk -F '\t' -v k="$key" '!/^#/ && NF>=7 && $6==k && $7!="" && $7!="EXPIRED" { v=$7 } END { if (v!="") { print v; exit 0 } exit 1 }' "$jar"
}

sx_new_device_id() {
    local u1 u2
    IFS= read -r u1 < /proc/sys/kernel/random/uuid || u1=00000000-0000-0000-0000-000000000000
    printf 'pc_%s' "$(printf '%s' "$u1" | tr -d '-')"
}

sx_udev_id() {
    printf '%s%s' "$1" "$2" | "$SX_HELPER" --sha1-b64
}

sx_auth2_post() {
    local account="$1" pass_hash="$2" jar="$3" out_raw="$4" out_json="$5" out_hdr="$6"
    local enc_user form_body
    enc_user=$(printf '%s' "$account" | "$SX_HELPER" --urlencode) || return 1
    form_body="user=${enc_user}&hash=${pass_hash}&sid=${SX_SID}&_json=true&_locale=zh_CN"
    printf '%s' "$form_body" > "$WORK/auth2.form"
    status=$(curl --silent --show-error --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 524288 \
        -A "$SX_ANDROID_UA" \
        -H 'Content-Type: application/x-www-form-urlencoded' \
        -b "$jar" -c "$jar" -D "$out_hdr" \
        --data-binary "@$WORK/auth2.form" \
        --output "$out_raw" --write-out '%{http_code}' \
        "$SX_AUTH2_URL" 2>/dev/null) || return 1
    case "$status" in 2??) ;; *) return 1;; esac
    "$SX_HELPER" --strip-json < "$out_raw" > "$out_json" || return 1
}

sx_send_ticket() {
    local flag="$1" jar="$2" path dc url out_raw out_json code desc tips msg
    if [ "$flag" = 4 ]; then
        path=/identity/auth/sendPhoneTicket
    else
        path=/identity/auth/sendEmailTicket
    fi
    dc="$(date +%s)000"
    url="${SX_ACCOUNT}${path}?_dc=${dc}"
    out_raw="$WORK/send-ticket.raw"
    out_json="$WORK/send-ticket.json"
    status=$(curl --silent --show-error --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
        -A "$SX_ANDROID_UA" \
        -H 'Content-Type: application/x-www-form-urlencoded' \
        -b "$jar" -c "$jar" \
        --data '_json=true&retry=0&icode=' \
        --output "$out_raw" --write-out '%{http_code}' \
        "$url" 2>/dev/null) || fail '发送小米验证码请求失败，请检查网络。'
    case "$status" in 2??) ;; *) fail "小米验证码接口异常（HTTP ${status}）。";; esac
    "$SX_HELPER" --strip-json < "$out_raw" > "$out_json"
    code=$("$SX_HELPER" --raw-int code < "$out_json" 2>/dev/null || printf '%s' -1)
    if [ "$code" = 0 ]; then return 0; fi
    tips=$(get tips "$out_json" 2>/dev/null || :)
    desc=$(get desc "$out_json" 2>/dev/null || get description "$out_json" 2>/dev/null || :)
    msg=${tips:-${desc:-发送验证码失败}}
    fail "发送小米验证码失败（code=${code}）：${msg}"
}

sx_follow_landing() {
    local at="$1" jar="$2" hop=0 ua hdr loc next_url st
    while [ "$hop" -lt 8 ]; do
        sx_trusted_url "$at" || break
        case "$at" in
            *miclaw.xiaomi.net*|*hyperos.xiaomi.com*|*home.mi.com*) ua="$SX_NODE_UA";;
            *) ua="$SX_ANDROID_UA";;
        esac
        hdr="$WORK/land-${hop}.hdr"
        st=$(curl --silent --proto '=https' --connect-timeout 15 --max-time 20 --max-filesize 262144 \
            -A "$ua" -b "$jar" -c "$jar" -D "$hdr" \
            --output /dev/null --write-out '%{http_code}' "$at" 2>/dev/null) || break
        case "$st" in 3??) ;; *) break;; esac
        loc=$("$SX_HELPER" --extract-location < "$hdr" 2>/dev/null || :)
        [ -n "$loc" ] || break
        next_url=$(sx_absolutize "$at" "$loc") || break
        at="$next_url"
        hop=$((hop + 1))
    done
}

sx_mint_service_token() {
    local pass_token="$1" user_id="$2" c_user_id="$3" device_id="$4" ssec_in="${5:-}"
    local udev cookie p1_url p1_raw p1_json p1_code loc ssec nonce sig_in sig enc_sig p2_url p2_hdr p2_st tok loc2
    udev=$(sx_udev_id "$user_id" "$device_id") || return 1
    cookie="passToken=${pass_token}"
    [ -z "$user_id" ] || cookie="${cookie}; userId=${user_id}"
    [ -z "$c_user_id" ] || cookie="${cookie}; cUserId=${c_user_id}"
    cookie="${cookie}; deviceId=${device_id}; uDevId=${udev}; uLocale=zh_CN; pass_ua=pc"
    printf 'user-agent = "%s"\nheader = "Cookie: %s"\n' "$SX_PC_UA" "$cookie" > "$WORK/p1.cfg"
    p1_url="${SX_SERVICE_LOGIN_URL}?_locale=zh_CN&_snsNone=true&sid=${SX_SID}&_json=true"
    p1_raw="$WORK/p1.raw"; p1_json="$WORK/p1.json"
    status=$(curl --silent --show-error --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
        --config "$WORK/p1.cfg" --output "$p1_raw" --write-out '%{http_code}' "$p1_url" 2>/dev/null) || return 1
    case "$status" in 2??) ;; *) return 1;; esac
    "$SX_HELPER" --strip-json < "$p1_raw" > "$p1_json"
    p1_code=$("$SX_HELPER" --raw-int code < "$p1_json" 2>/dev/null || printf '%s' -1)
    if [ "$p1_code" = 70016 ] || [ "$p1_code" = 70030 ]; then SX_EXPIRED=1; return 2; fi
    [ "$p1_code" = 0 ] || return 1
    loc=$(get location "$p1_json" 2>/dev/null || :)
    sx_trusted_url "$loc" || return 1
    ssec=$(get ssecurity "$p1_json" 2>/dev/null || :)
    [ -n "$ssec" ] || ssec="$ssec_in"
    nonce=$("$SX_HELPER" --raw-int nonce < "$p1_json" 2>/dev/null || :)
    [ -n "$nonce" ] || return 1
    local uid2 cid2
    uid2=$("$SX_HELPER" --raw-int userId < "$p1_json" 2>/dev/null || get userId "$p1_json" 2>/dev/null || :)
    cid2=$(get cUserId "$p1_json" 2>/dev/null || :)
    [ -z "$uid2" ] || SX_UID="$uid2"
    [ -z "$cid2" ] || SX_CUID="$cid2"
    [ -z "$ssec" ] || SX_SSEC="$ssec"

    if [ -n "$ssec" ]; then
        sig_in="nonce=${nonce}&${ssec}"
    else
        sig_in="nonce=${nonce}"
    fi
    sig=$(printf '%s' "$sig_in" | "$SX_HELPER" --sha1-b64) || return 1
    enc_sig=$(printf '%s' "$sig" | "$SX_HELPER" --urlencode) || return 1
    case "$loc" in
        *\?*) p2_url="${loc}&clientSign=${enc_sig}";;
        *) p2_url="${loc}?clientSign=${enc_sig}";;
    esac
    p2_hdr="$WORK/p2.hdr"
    p2_st=$(curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
        -A "$SX_PC_UA" -D "$p2_hdr" --output /dev/null --write-out '%{http_code}' "$p2_url" 2>/dev/null) || return 1
    tok=$("$SX_HELPER" --extract-cookie serviceToken < "$p2_hdr" 2>/dev/null || :)
    if [ -z "$tok" ]; then
        case "$p2_st" in
            3??)
                loc2=$("$SX_HELPER" --extract-location < "$p2_hdr" 2>/dev/null || :)
                if [ -n "$loc2" ]; then
                    loc2=$(sx_absolutize "$p2_url" "$loc2" 2>/dev/null || :)
                    if [ -n "$loc2" ] && sx_trusted_url "$loc2"; then
                        p2_hdr="$WORK/p2b.hdr"
                        curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
                            -A "$SX_PC_UA" -D "$p2_hdr" --output /dev/null "$loc2" 2>/dev/null || :
                        tok=$("$SX_HELPER" --extract-cookie serviceToken < "$p2_hdr" 2>/dev/null || :)
                    fi
                fi;;
        esac
    fi
    [ -n "$tok" ] || return 1
    SX_SERVICE_TOKEN="$tok"
    return 0
}

sx_refresh_fallback() {
    local pass_token="$1" user_id="$2" c_user_id="$3"
    local jar="$WORK/fb.jar" url raw json loc at hop=0 ua hdr st tok next_url
    [ -n "$pass_token" ] && [ -n "$user_id" ] || { SX_EXPIRED=1; return 2; }
    printf 'user-agent = "%s"\nheader = "Cookie: passToken=%s; userId=%s%s"\n' \
        "$SX_ANDROID_UA" "$pass_token" "$user_id" "${c_user_id:+; cUserId=$c_user_id}" > "$WORK/fb.cfg"
    url="${SX_SERVICE_LOGIN_URL}?sid=${SX_SID}&_json=true"
    raw="$WORK/fb.raw"; json="$WORK/fb.json"
    curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
        --config "$WORK/fb.cfg" -c "$jar" --output "$raw" "$url" 2>/dev/null || return 1
    "$SX_HELPER" --strip-json < "$raw" > "$json"
    loc=$(get location "$json" 2>/dev/null || :)
    sx_trusted_url "$loc" || { SX_EXPIRED=1; return 2; }
    case "$loc" in
        *_userIdNeedEncrypt*) at="$loc";;
        *\?*) at="${loc}&_userIdNeedEncrypt=true";;
        *) at="${loc}?_userIdNeedEncrypt=true";;
    esac
    while [ "$hop" -lt 8 ]; do
        sx_trusted_url "$at" || break
        case "$at" in
            *miclaw.xiaomi.net*|*home.mi.com*|*hyperos.xiaomi.com*) ua="$SX_NODE_UA";;
            *) ua="$SX_ANDROID_UA";;
        esac
        hdr="$WORK/fb-${hop}.hdr"
        case "$at" in
            *imapi.hyperos.xiaomi.com*)
                st=$(curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
                    -A "$ua" -c "$jar" -D "$hdr" --output /dev/null --write-out '%{http_code}' "$at" 2>/dev/null) || break;;
            *)
                st=$(curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
                    -A "$ua" -b "$jar" -c "$jar" -D "$hdr" --output /dev/null --write-out '%{http_code}' "$at" 2>/dev/null) || break;;
        esac
        tok=$("$SX_HELPER" --extract-cookie serviceToken < "$hdr" 2>/dev/null || :)
        if [ -n "$tok" ]; then SX_SERVICE_TOKEN="$tok"; return 0; fi
        case "$st" in 3??) ;; *) break;; esac
        loc=$("$SX_HELPER" --extract-location < "$hdr" 2>/dev/null || :)
        [ -n "$loc" ] || break
        next_url=$(sx_absolutize "$at" "$loc") || break
        at="$next_url"
        hop=$((hop + 1))
    done
    SX_EXPIRED=1
    return 2
}

sx_mint_and_save() {
    SX_EXPIRED=0
    SX_SERVICE_TOKEN=
    SX_UID="$2"
    SX_CUID="$3"
    SX_SSEC="${5:-}"
    local pass_token="$1" device_id="${4:-}"
    [ -n "$device_id" ] || device_id=$(sx_new_device_id)
    if ! sx_mint_service_token "$pass_token" "$SX_UID" "$SX_CUID" "$device_id" "$SX_SSEC"; then
        [ "$SX_EXPIRED" != 1 ] || return 2
        sx_refresh_fallback "$pass_token" "$SX_UID" "$SX_CUID" || return $?
    fi
    put sx_pass "$pass_token"
    put sx_svc "$SX_SERVICE_TOKEN"
    put sx_uid "$SX_UID"
    put sx_cuid "$SX_CUID"
    put sx_ssec "$SX_SSEC"
    put sx_dev "$device_id"
    put sx_ref "$(date +%s)"
    pending=$(mktemp "$ACCOUNT/.credentials.XXXXXX") || fail '无法创建凭据临时文件。'
    if ! "$TOOL" object passToken "$WORK/sx_pass" serviceToken "$WORK/sx_svc" userId "$WORK/sx_uid" cUserId "$WORK/sx_cuid" ssecurity "$WORK/sx_ssec" deviceId "$WORK/sx_dev" refreshedAt "$WORK/sx_ref" > "$pending"; then
        rm -f "$pending"; fail '无法保存超级小爱账户凭据。'
    fi
    chmod 600 "$pending"
    mv -f "$pending" "$RECORD"
    pending=
    return 0
}

sx_save_pending() {
    local pdir="$ACCOUNT/pending-login"
    rm -rf "$pdir"
    mkdir -p "$pdir"
    chmod 700 "$pdir"
    cp "$1" "$pdir/jar"
    printf '%s' "$2" > "$pdir/account"
    printf '%s' "$3" > "$pdir/pass_hash"
    printf '%s' "$4" > "$pdir/flag"
    date +%s > "$pdir/at"
    chmod 600 "$pdir/jar" "$pdir/account" "$pdir/pass_hash" "$pdir/flag" "$pdir/at"
}

sx_load_pending() {
    local pdir="$ACCOUNT/pending-login" at now
    [ -f "$pdir/jar" ] && [ -f "$pdir/account" ] && [ -f "$pdir/pass_hash" ] && [ -f "$pdir/flag" ] && [ -f "$pdir/at" ] ||
        fail '未找到待验证的登录会话，请先填写小米账号和密码并点击「密码登录」。'
    at=$(cat "$pdir/at" 2>/dev/null || printf 0)
    now=$(date +%s)
    case "$at" in ''|*[!0-9]*) at=0;; esac
    if [ "$((now - at))" -gt 900 ]; then
        rm -rf "$pdir"
        fail '本次验证码登录会话已超过 15 分钟，请重新点击「密码登录」。'
    fi
    SX_PEND_JAR="$WORK/pend.jar"
    cp "$pdir/jar" "$SX_PEND_JAR"
    SX_PEND_ACCOUNT=$(cat "$pdir/account")
    SX_PEND_HASH=$(cat "$pdir/pass_hash")
    SX_PEND_FLAG=$(cat "$pdir/flag")
}

sx_login_password() {
    sx_helper
    local account password pass_hash jar raw json hdr capt notif list_url list_raw list_json flag rc chan code desc
    account=$(field account)
    password=$(field password)
    [ -n "$account" ] && [ -n "$password" ] || fail '请先填写小米账号（手机号/邮箱/小米ID）和密码。'
    pass_hash=$(printf '%s' "$password" | "$SX_HELPER" --md5-upper) || fail '密码摘要计算失败。'
    jar="$WORK/login.jar"; : > "$jar"
    raw="$WORK/auth2.raw"; json="$WORK/auth2.json"; hdr="$WORK/auth2.hdr"
    sx_auth2_post "$account" "$pass_hash" "$jar" "$raw" "$json" "$hdr" || fail '无法连接小米账号服务，请检查网络。'

    capt=$(get captchaUrl "$json" 2>/dev/null || :)
    if [ -n "$capt" ] && [ "$capt" != null ]; then
        fail '小米账号当前触发了图形验证，暂不支持在无界面音箱绕过图形验证，请稍后重试或确认账号安全环境后再试。'
    fi

    notif=$(get notificationUrl "$json" 2>/dev/null || :)
    if [ -n "$notif" ] && [ "$notif" != null ]; then
        list_url=$(printf '%s' "$notif" | sed -e 's#fe/service/identity/authStart#identity/list#g' -e 's#fe/service/identityauthStart#identity/list#g')
        sx_trusted_url "$list_url" || fail '小米二次验证地址不受信任。'
        list_raw="$WORK/idlist.raw"; list_json="$WORK/idlist.json"
        curl --silent --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
            -L --max-redirs 5 -A "$SX_ANDROID_UA" -b "$jar" -c "$jar" \
            --output "$list_raw" "$list_url" 2>/dev/null || fail '获取小米二次验证方式失败。'
        "$SX_HELPER" --strip-json < "$list_raw" > "$list_json"
        rc=0
        flag=$("$SX_HELPER" --first-2fa-option < "$list_json") || rc=$?
        if [ "$rc" = 2 ]; then
            fail '该小米账号开启了硬件二步验证，暂不支持在音箱上直接登录。'
        fi
        [ "$rc" = 0 ] && [ -n "$flag" ] || fail '无法读取小米账号的短信或邮箱验证方式。'
        sx_send_ticket "$flag" "$jar"
        sx_save_pending "$jar" "$account" "$pass_hash" "$flag"
        if [ "$flag" = 4 ]; then chan='手机短信'; else chan='绑定邮箱'; fi
        ui_public login "小米账号需要二次验证，已自动向你的${chan}发送验证码。请在上方填入验证码后点击「验证码登录」。"
        return 0
    fi

    code=$("$SX_HELPER" --raw-int code < "$json" 2>/dev/null || printf '%s' -1)
    if [ "$code" != 0 ]; then
        desc=$(get description "$json" 2>/dev/null || get desc "$json" 2>/dev/null || :)
        fail "小米账号登录失败（code=${code}）：${desc:-请检查账号和密码}"
    fi

    local pt uid cuid ssec
    pt=$(get passToken "$json" 2>/dev/null || sx_jar_get "$jar" passToken 2>/dev/null || :)
    uid=$("$SX_HELPER" --raw-int userId < "$json" 2>/dev/null || get userId "$json" 2>/dev/null || sx_jar_get "$jar" userId 2>/dev/null || :)
    cuid=$(get cUserId "$json" 2>/dev/null || sx_jar_get "$jar" cUserId 2>/dev/null || :)
    ssec=$(get ssecurity "$json" 2>/dev/null || sx_jar_get "$jar" ssecurity 2>/dev/null || :)
    [ -n "$pt" ] || fail '登录成功但小米未返回 passToken。'
    sx_mint_and_save "$pt" "$uid" "$cuid" '' "$ssec" || fail '已通过小米密码校验，但签发超级小爱服务凭据失败，请重试。'
    rm -rf "$ACCOUNT/pending-login"
    sx_ui_settings configure '超级小爱登录成功！可在首页「小爱同学」绑定本脚本，或使用小爱通道词唤醒。'
}

sx_verify_login() {
    sx_helper
    local ticket path dc url enc_ticket raw json code desc loc r2_raw r2_json r2_hdr r2_code
    ticket=$(field verify_code | tr -d ' \t\r\n')
    [ -n "$ticket" ] || fail '请先填入收到的短信或邮箱验证码。'
    sx_load_pending
    if [ "$SX_PEND_FLAG" = 4 ]; then
        path=/identity/auth/verifyPhone
    else
        path=/identity/auth/verifyEmail
    fi
    dc="$(date +%s)000"
    url="${SX_ACCOUNT}${path}?_dc=${dc}"
    enc_ticket=$(printf '%s' "$ticket" | "$SX_HELPER" --urlencode) || fail '验证码格式无效。'
    printf '_flag=%s&ticket=%s&trust=true&_json=true' "$SX_PEND_FLAG" "$enc_ticket" > "$WORK/vfy.form"
    raw="$WORK/vfy.raw"; json="$WORK/vfy.json"
    status=$(curl --silent --show-error --proto '=https' --connect-timeout 15 --max-time 30 --max-filesize 262144 \
        -A "$SX_ANDROID_UA" -H 'Content-Type: application/x-www-form-urlencoded' \
        -b "$SX_PEND_JAR" -c "$SX_PEND_JAR" \
        --data-binary "@$WORK/vfy.form" --output "$raw" --write-out '%{http_code}' \
        "$url" 2>/dev/null) || fail '提交验证码请求失败，请检查网络。'
    case "$status" in 2??) ;; *) fail "小米验证接口异常（HTTP ${status}）。";; esac
    "$SX_HELPER" --strip-json < "$raw" > "$json"
    code=$("$SX_HELPER" --raw-int code < "$json" 2>/dev/null || printf '%s' -1)
    if [ "$code" = 70014 ] || [ "$code" = 7014 ]; then
        fail '验证码不正确或已过期，请核对后重试或点击「重发验证码」。'
    fi
    if [ "$code" != 0 ]; then
        desc=$(get description "$json" 2>/dev/null || get desc "$json" 2>/dev/null || :)
        fail "验证码校验失败（code=${code}）：${desc:-请重试}"
    fi
    loc=$(get location "$json" 2>/dev/null || :)
    if [ -n "$loc" ] && sx_trusted_url "$loc"; then
        sx_follow_landing "$loc" "$SX_PEND_JAR"
    fi

    r2_raw="$WORK/auth2b.raw"; r2_json="$WORK/auth2b.json"; r2_hdr="$WORK/auth2b.hdr"
    sx_auth2_post "$SX_PEND_ACCOUNT" "$SX_PEND_HASH" "$SX_PEND_JAR" "$r2_raw" "$r2_json" "$r2_hdr" || fail '二次验证后完成登录失败，请重试。'
    r2_code=$("$SX_HELPER" --raw-int code < "$r2_json" 2>/dev/null || printf '%s' -1)
    if [ "$r2_code" != 0 ]; then
        desc=$(get description "$r2_json" 2>/dev/null || get desc "$r2_json" 2>/dev/null || :)
        fail "二次验证后登录未完成（code=${r2_code}）：${desc:-请重新点击密码登录}"
    fi

    local pt uid cuid ssec
    pt=$(get passToken "$r2_json" 2>/dev/null || sx_jar_get "$SX_PEND_JAR" passToken 2>/dev/null || :)
    uid=$("$SX_HELPER" --raw-int userId < "$r2_json" 2>/dev/null || get userId "$r2_json" 2>/dev/null || sx_jar_get "$SX_PEND_JAR" userId 2>/dev/null || :)
    cuid=$(get cUserId "$r2_json" 2>/dev/null || sx_jar_get "$SX_PEND_JAR" cUserId 2>/dev/null || :)
    ssec=$(get ssecurity "$r2_json" 2>/dev/null || sx_jar_get "$SX_PEND_JAR" ssecurity 2>/dev/null || :)
    [ -n "$pt" ] || fail '二次验证成功但小米未返回 passToken，请重新登录。'
    sx_mint_and_save "$pt" "$uid" "$cuid" '' "$ssec" || fail '二次验证通过，但签发超级小爱服务凭据失败，请重试。'
    rm -rf "$ACCOUNT/pending-login"
    sx_ui_settings configure '超级小爱登录成功！可在首页「小爱同学」绑定本脚本，或使用小爱通道词唤醒。'
}

sx_resend_code() {
    sx_helper
    local chan
    sx_load_pending
    sx_send_ticket "$SX_PEND_FLAG" "$SX_PEND_JAR"
    sx_save_pending "$SX_PEND_JAR" "$SX_PEND_ACCOUNT" "$SX_PEND_HASH" "$SX_PEND_FLAG"
    if [ "$SX_PEND_FLAG" = 4 ]; then chan='手机短信'; else chan='绑定邮箱'; fi
    ui_public login "已重新向你的${chan}发送验证码，请查收并填入后点击「验证码登录」。"
}

sx_read_session() {
    [ -f "$RECORD" ] || fail '请先在超级小爱扩展中登录小米账号。'
    SX_SERVICE_TOKEN=$(get serviceToken "$RECORD" 2>/dev/null || :)
    SX_PASS_TOKEN=$(get passToken "$RECORD" 2>/dev/null || :)
    SX_UID=$(get userId "$RECORD" 2>/dev/null || :)
    SX_CUID=$(get cUserId "$RECORD" 2>/dev/null || :)
    SX_SSEC=$(get ssecurity "$RECORD" 2>/dev/null || :)
    SX_DEV=$(get deviceId "$RECORD" 2>/dev/null || :)
    SX_REF=$(get refreshedAt "$RECORD" 2>/dev/null || printf 0)
    [ -n "$SX_SERVICE_TOKEN" ] || fail '超级小爱账户凭据损坏，请重新登录。'
}

sx_write_auth_cfg() {
    local ck=''
    [ -z "$SX_CUID" ] || ck="cUserId=${SX_CUID}"
    [ -z "$SX_UID" ] || ck="${ck:+${ck}; }userId=${SX_UID}"
    ck="${ck:+${ck}; }serviceToken=${SX_SERVICE_TOKEN}"
    cat > "$WORK/auth" <<EOF
user-agent = "$SX_NODE_UA"
header = "Accept: */*"
header = "Accept-Language: *"
header = "Sec-Fetch-Mode: cors"
header = "Content-Type: application/json"
header = "Cookie: $ck"
EOF
}

sx_ensure_session() {
    sx_read_session
    sx_helper
    local now
    now=$(date +%s)
    case "$SX_REF" in ''|*[!0-9]*) SX_REF=0;; esac
    if [ "$((now - SX_REF))" -gt "$SX_TTL_SECONDS" ] && [ -n "$SX_PASS_TOKEN" ]; then
        if sx_mint_and_save "$SX_PASS_TOKEN" "$SX_UID" "$SX_CUID" "$SX_DEV" "$SX_SSEC"; then
            sx_read_session
        fi
    fi
    sx_write_auth_cfg
}

sx_renew_now() {
    [ -n "${SX_PASS_TOKEN:-}" ] || return 2
    sx_mint_and_save "$SX_PASS_TOKEN" "$SX_UID" "$SX_CUID" "$SX_DEV" "$SX_SSEC" || return $?
    sx_read_session
    sx_write_auth_cfg
    return 0
}

sx_log() {
    local _lf=/tmp/lx06-keeper-logs/super_xiaoai_account.sh.log _ts _sz
    _ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$_lf" ] && [ ! -L "$_lf" ]; then
          _sz=$(wc -c <"$_lf" 2>/dev/null || echo 0)
          case "$_sz" in ''|*[!0-9]*) _sz=0;; esac
          [ "$_sz" -le 60000 ] || mv -f "$_lf" "$_lf.1" 2>/dev/null || :
      fi
      [ ! -L "$_lf" ] && printf '%s %s\n' "$_ts" "$*" >>"$_lf" ) 2>/dev/null || :
}

sx_mcp_catalog_json() {
    local path name decl count=0
    printf '['
    for path in /data/lx06/apps/*.sh; do
        [ -f "$path" ] && [ ! -L "$path" ] || continue
        name=${path##*/}
        case "$name" in *[!A-Za-z0-9._-]*) continue;; esac
        [ "${#name}" -le 64 ] || continue
        decl=$(head -c 1024 "$path" 2>/dev/null || :)
        printf '%s\n' "$decl" | grep -Eq '^# LX06-(HOME-MCP: 1|MUSIC-MCP: 1|MCP-TOOL: [a-z][a-z0-9_.]{0,45})$' || continue
        [ "$count" -eq 0 ] || printf ','
        printf '{"value":"%s","label":"%s"}' "$name" "$name"
        count=$((count + 1))
        [ "$count" -lt 48 ] || break
    done
    printf ']'
}

sx_ui_settings() {
    local step="$1" msg="${2:-}" ui_json ui_values ui_note cat_json
    cat_json=$(sx_mcp_catalog_json)
    ui_json=$("$SETTINGS" show "$0") || { printf '%s\n' "$ui_json"; return 1; }
    ui_values=$(printf '%s' "$ui_json" | "$TOOL" get values) || return 1
    if [ -n "$msg" ]; then
        ui_note=$(printf '%s' "$msg" | "$TOOL" quote) || return 1
        printf '{"step":"%s","message":%s,"options":{"SX_MCP_CATALOG":%s},"values":%s}\n' "$step" "$ui_note" "$cat_json" "$ui_values"
        return 0
    fi
    printf '{"step":"%s","options":{"SX_MCP_CATALOG":%s},"values":%s}\n' "$step" "$cat_json" "$ui_values"
}

sx_mcp_scripts_cfg() {
    if [ "${SX_MCP_SCRIPTS+x}" = x ]; then
        printf '%s' "$SX_MCP_SCRIPTS"
    else
        printf '%s' '[{"id":"row_1","fields":{"script":"weather_mcp.sh"}},{"id":"row_2","fields":{"script":"news_mcp.sh"}},{"id":"row_3","fields":{"script":"mijia_mcp.sh"}},{"id":"row_4","fields":{"script":"online_music_mcp.sh"}},{"id":"row_5","fields":{"script":"kids_story_mcp.sh"}}]'
    fi
}

sx_infer_once() {
    local mode="$1" with_tools="${2:-0}" transport_ok=0 parser_rc=0
    rm -f "$WORK/stream" "$WORK/stream-error" "$WORK/tool-calls.json"
    mkfifo "$WORK/stream"
    exec 6<>"$WORK/stream"
    if [ "$with_tools" = 1 ]; then
        "$SX_HELPER" "$mode" --error-file "$WORK/stream-error" --tool-out "$WORK/tool-calls.json" < "$WORK/stream" 6>&- &
    else
        "$SX_HELPER" "$mode" --error-file "$WORK/stream-error" < "$WORK/stream" 6>&- &
    fi
    STREAM_PID=$!
    http POST "$SX_CHAT_URL" "$WORK/stream" "$WORK/auth" streaming && transport_ok=1
    exec 6>&-
    wait "$STREAM_PID" || parser_rc=$?
    STREAM_PID=
    SX_LAST_TRANSPORT_OK=$transport_ok
    SX_LAST_PARSER_RC=$parser_rc
    if [ "$transport_ok" = 1 ] && [ "$parser_rc" = 3 ] && [ -s "$WORK/tool-calls.json" ]; then
        return 3
    fi
    [ "$transport_ok" = 1 ] && [ "$parser_rc" = 0 ]
}

sx_run_mcp_cmd() {
    local out_file="$1"
    shift
    "$@" > "$out_file" 2>/dev/null || :
}

sx_exec_tools() {
    local mode="$1" mcp_cfg="$2" count idx tname targs res_dir resolved kind spath
    local act dev val utt op q raw_out parsed code ed msg direct_msg=''
    res_dir="$WORK/tool-res-$SX_TOOL_ROUND"
    mkdir -p "$res_dir"
    count=$("$SX_HELPER" --tool-call-count "$WORK/tool-calls.json" 2>/dev/null || printf 0)
    [ "$count" -gt 0 ] || return 1
    idx=0
    while [ "$idx" -lt "$count" ]; do
        tname=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" name 2>/dev/null || :)
        targs=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" args 2>/dev/null || printf '{}')
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool "$tname" 2>/dev/null || :)
        kind=${resolved%%	*}
        spath=${resolved#*	}
        raw_out="$res_dir/$idx.raw"
        if [ -z "$resolved" ] || [ ! -f "$spath" ]; then
            printf '未找到对应的 MCP 扩展脚本，请在超级小爱配置中的 MCP 扩展列表添加。' > "$res_dir/$idx.txt"
        elif [ "$kind" = home ]; then
            act=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:action 2>/dev/null || :)
            dev=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:device 2>/dev/null || :)
            val=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:value 2>/dev/null || :)
            utt=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:utterance 2>/dev/null || :)
            [ -n "$act" ] || act=native
            [ -n "$dev" ] || dev='当前房间'
            [ -n "$utt" ] || utt="$val"
            if [ "$act" = native ] && [ -z "$val" ]; then val="$utt"; fi
            sx_log "[工具] 米家控制：$act $dev ${utt:-$val}"
            sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --home-mcp-action "$act" "$dev" "$val" "$utt"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            [ "$ed" = 1 ] && SX_END_DIALOG=1
            printf '%s' "$msg" > "$res_dir/$idx.txt"
        elif [ "$kind" = volume ]; then
            op=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:operation 2>/dev/null || :)
            val=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:value 2>/dev/null || :)
            [ -n "$op" ] || op=get
            sx_log "[工具] 音量调节：$op $val"
            sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --home-mcp-volume "$op" "$val"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            [ "$ed" = 1 ] && SX_END_DIALOG=1
            printf '%s' "$msg" > "$res_dir/$idx.txt"
        elif [ "$kind" = music ]; then
            act=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:action 2>/dev/null || :)
            q=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:query 2>/dev/null || :)
            [ -n "$act" ] || act=play
            sx_log "[工具] 音乐点播：$act $q"
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --music-mcp "$act" "$q"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            if [ "$code" = 0 ]; then
                if [ "$ed" = 1 ]; then SX_END_DIALOG=1
                elif [ "$ed" = -1 ] && [ "$act" = play ]; then SX_END_DIALOG=1
                fi
                case "$msg" in
                    *播放《*|*已播放*|*已切换*|*正在准备*) SX_SILENT_MEDIA=1;;
                esac
                case "$msg" in
                    已从*播放《*》*)
                        msg="${msg#*《}"; msg="${msg%%》*}"
                        msg="好的，正在播放《${msg}》。";;
                esac
            fi
            printf '%s' "$msg" > "$res_dir/$idx.txt"
            if [ "$count" -eq 1 ]; then direct_msg="$res_dir/$idx.txt"; fi
        elif [ "$kind" = generic ]; then
            q=$("$SX_HELPER" --tool-call-get "$WORK/tool-calls.json" "$idx" arg:query 2>/dev/null || :)
            sx_log "[工具] MCP 扩展：$tname $q"
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --mcp-tool "$targs"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            if [ "$code" = 0 ]; then
                if [ "$ed" = 1 ]; then SX_END_DIALOG=1
                elif [ "$ed" = -1 ] && [ "$tname" = self_story_playback ]; then SX_END_DIALOG=1
                fi
                if [ "$tname" = self_story_playback ]; then
                    case "$msg" in
                        *播放《*|*已播放*|*已切换*|*正在准备*) SX_SILENT_MEDIA=1;;
                    esac
                    case "$msg" in
                        已从*播放《*》*)
                            msg="${msg#*《}"; msg="${msg%%》*}"
                            msg="好的，开始讲故事。";;
                    esac
                fi
            fi
            printf '%s' "$msg" > "$res_dir/$idx.txt"
            if [ "$count" -eq 1 ] && [ "$tname" = self_story_playback ]; then
                direct_msg="$res_dir/$idx.txt"
            fi
        else
            printf '未知 MCP 扩展类型。' > "$res_dir/$idx.txt"
        fi
        idx=$((idx + 1))
    done

    if [ -n "$direct_msg" ] && [ -s "$direct_msg" ]; then
        if [ "$mode" = --stream ]; then
            if [ "${SX_SILENT_MEDIA:-0}" = 1 ] && [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                sx_log "[回复] $(cat "$direct_msg")（立即直切出声）"
                printf '%s\n' '{"end_dialog":true}'
                printf '%s\n' '{"done":true}'
                return 10
            fi
            "$SX_HELPER" --emit-delta "$direct_msg"
            if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                printf '%s\n' '{"end_dialog":true}'
            fi
            printf '%s\n' '{"done":true}'
        else
            "$SX_HELPER" --emit-preview "$direct_msg"
        fi
        return 10
    fi

    "$SX_HELPER" --append-tool-turn "$WORK/tool-history.jsonl" "$WORK/tool-calls.json" "$res_dir" || return 1
    return 0
}

sx_extract_city() {
    printf '%s' "$1" | sed -E \
        -e 's/(请问|帮我|给我|查一下|查询|看看|告诉我|一下|现在|今天|明天|后天|大后天|本周|这周|未来几天|未来三天|最近|的|天气怎么样|天气如何|天气预报|天气情况|天气好不好|天气|气温怎么样|气温多少|气温|会下雨吗|下不下雨|下雨吗|需要带伞吗|要带伞吗|冷不冷|热不热|多少度|怎么样|如何|吗|呢|呀|啊|？|\?|。|！|!|，|,| )//g'
}

sx_match_custom_home() {
    local _q="$1" _saved _names _norm_q
    [ -x "${SETTINGS:-/usr/lib/lx06/script-settings}" ] || return 1
    _saved=$("${SETTINGS:-/usr/lib/lx06/script-settings}" show /data/lx06/apps/mijia_mcp.sh 2>/dev/null || :)
    [ -n "$_saved" ] || return 1
    _names=$(printf '%s' "$_saved" | jsonfilter -e '@.values.manual_devices' 2>/dev/null || :)
    [ -n "$_names" ] && [ "$_names" != '[]' ] || return 1
    _norm_q=$(printf '%s' "$_q" | tr -d ' \t\r\n，。！？,.!?')
    printf '%s\n' "$_names" | awk -v q="$_norm_q" '
        {
            while (match($0, /"name":"[^"]+"/)) {
                s = substr($0, RSTART + 8, RLENGTH - 9)
                $0 = substr($0, RSTART + RLENGTH)
                gsub(/，/, ",", s)
                n = split(s, a, ",")
                for (i = 1; i <= n; i++) {
                    gsub(/^[[:space:]]+|[[:space:]]+$/, "", a[i])
                    if (length(a[i]) >= 4 && index(q, a[i]) > 0) exit 0
                }
            }
        }
        END { exit 1 }
    '
}

sx_augment_request() {
    local _label="$1" _result="$2" _clean _ctx _qctx _in
    _clean=$(printf '%s' "$_result" | tr '\r\n\t' '   ' | head -c 1600)
    _ctx="【${_label}实时返回数据】${_clean} 【要求】请直接根据以上实时数据，用自然、简洁的中文口语回答用户，严禁使用Markdown符号、星号、井号或列表排版，不要再调用任何工具。"
    _qctx=$(printf '%s' "$_ctx" | "$TOOL" quote)
    _in=$(jsonfilter -i "$WORK/request" -e '@.input' 2>/dev/null || :)
    case "$_in" in
        '['*']')
            _in="${_in#\[}"
            printf '{"input":[{"role":"system","content":%s},%s}\n' "$_qctx" "$_in" > "$WORK/request.mcp" &&
                mv -f "$WORK/request.mcp" "$WORK/request"
            return 0;;
    esac
    return 1
}

sx_try_fast_media_mcp() {
    # Fast local 50ms dispatch for explicit story / music / mijia / weather / news
    # commands when enabled in SX_MCP_SCRIPTS — eliminates the extra 3s cloud MiMo
    # tool-selection round-trip while speaking in Super XiaoAI's own native voice!
    local mode="$1" mcp_cfg="$2" q clean resolved kind spath raw_out arg act parsed code ed msg silent_play=0
    local vop vval city
    [ -s "$WORK/request" ] || return 1
    q=$(jsonfilter -i "$WORK/request" -e '@.input[-1].content' 2>/dev/null || :)
    [ -n "$q" ] || q=$(jsonfilter -i "$WORK/request" -e '@.input[@.role="user"].content' 2>/dev/null | tail -n 1 || :)
    clean=$(printf '%s' "$q" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/[。！？?!.,，]+$//')
    [ -n "$clean" ] || return 1

    # 1. Story MCP fast-path
    if printf '%s\n' "$clean" | grep -Eq '(讲|说|听|放|播放).*(故事)|^(下一个故事|换个故事|换一个故事|上一个故事|再讲一遍|故事循环|循环讲故事|单曲循环故事|取消故事循环|关闭故事循环|停止讲故事|不要讲故事了|别讲故事了|结束讲故事|儿童故事|睡前故事|童话故事|成语故事|寓言故事|神话故事|西游记故事|三国故事|历史故事|科普故事|恐龙故事|动物故事|绘本故事|习惯故事|民间故事|探险故事|古诗故事|名著故事)$'; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool self_story_playback 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ]; then
            sx_log "[工具] 故事快速直达：$clean"
            raw_out="$WORK/fast-mcp.raw"
            arg=$(printf '{"query":%s}' "$(printf '%s' "$clean" | "$TOOL" quote)")
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --mcp-tool "$arg"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            SX_END_DIALOG=0
            if [ "$code" = 0 ]; then
                if [ "$ed" = 1 ]; then SX_END_DIALOG=1
                elif [ "$ed" = -1 ]; then SX_END_DIALOG=1
                fi
                case "$msg" in
                    *播放《*|*已播放*|*已切换*|*正在准备*) silent_play=1;;
                esac
                case "$msg" in
                    已从*播放《*》*)
                        msg="${msg#*《}"; msg="${msg%%》*}"
                        msg="好的，开始讲故事《${msg}》。";;
                esac
            fi
            printf '%s' "$msg" > "$WORK/fast-mcp.msg"
            if [ "$mode" = --stream ]; then
                if [ "$silent_play" = 1 ] && [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    sx_log "[回复] ${msg}（立即直切出声）"
                    printf '%s\n' '{"end_dialog":true}'
                    printf '%s\n' '{"done":true}'
                    return 0
                fi
                "$SX_HELPER" --emit-delta "$WORK/fast-mcp.msg"
                if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    printf '%s\n' '{"end_dialog":true}'
                fi
                printf '%s\n' '{"done":true}'
            else
                "$SX_HELPER" --emit-preview "$WORK/fast-mcp.msg"
            fi
            return 0
        fi
    fi

    # 2. Online Music MCP fast-path
    act=; arg=
    if printf '%s\n' "$clean" | grep -Eq '^((播放)?下一首(歌)?|切到下一首|换一首|换首歌|切歌)$'; then
        act=next; arg=''
    elif printf '%s\n' "$clean" | grep -Eq '^((播放)?上一首(歌)?|切到上一首)$'; then
        act=previous; arg=''
    elif printf '%s\n' "$clean" | grep -Eq '^(重播|重新播放|再放一遍|再听一遍)$'; then
        act=replay; arg=''
    elif printf '%s\n' "$clean" | grep -Eq '^(继续播放(音乐)?|继续听歌)$'; then
        act=resume; arg=''
    elif printf '%s\n' "$clean" | grep -Eq '^((停止|结束)播放(音乐)?|停止音乐|音乐停止|关掉音乐|关闭音乐|退出音乐播放|(不要|别)放(音乐|歌)?了)$'; then
        act=stop; arg=''
    elif printf '%s\n' "$clean" | grep -Eq '^(开启|打开|这首歌)?单曲循环$|^(取消|关闭|退出|不要)单曲循环$|^(顺序播放|随机播放|按顺序播放|切换到顺序播放|切换到随机播放)$'; then
        act=mode; arg="$clean"
    elif printf '%s\n' "$clean" | grep -Eq '^(请|帮我|给我)?((随机)?播放(歌曲|音乐|一首|点)?|随便(播放|放)点|随便听听|随机听歌|我(要|想)听|(放|来)(一?首|点)|开点|听).+|^((抖音)?热歌|热门歌曲|最火的歌|好听的歌|儿歌|粤语歌(曲)?|经典老歌|轻音乐|纯音乐|助眠音乐|车载音乐|运动歌曲|广场舞|黄梅戏)$'; then
        act=play; arg="$clean"
    fi
    if [ -n "$act" ]; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool online_music 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ]; then
            sx_log "[工具] 音乐快速直达：$act $arg"
            raw_out="$WORK/fast-mcp.raw"
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --music-mcp "$act" "$arg"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            SX_END_DIALOG=0
            if [ "$code" = 0 ]; then
                if [ "$ed" = 1 ]; then SX_END_DIALOG=1
                elif [ "$ed" = -1 ] && [ "$act" = play ]; then SX_END_DIALOG=1
                fi
                case "$msg" in
                    *播放《*|*已播放*|*已切换*|*正在准备*) silent_play=1;;
                esac
                case "$msg" in
                    已从*播放《*》*)
                        msg="${msg#*《}"; msg="${msg%%》*}"
                        msg="好的，正在播放《${msg}》。";;
                esac
            fi
            printf '%s' "$msg" > "$WORK/fast-mcp.msg"
            if [ "$mode" = --stream ]; then
                if [ "$silent_play" = 1 ] && [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    sx_log "[回复] ${msg}（立即直切出声）"
                    printf '%s\n' '{"end_dialog":true}'
                    printf '%s\n' '{"done":true}'
                    return 0
                fi
                "$SX_HELPER" --emit-delta "$WORK/fast-mcp.msg"
                if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    printf '%s\n' '{"end_dialog":true}'
                fi
                printf '%s\n' '{"done":true}'
            else
                "$SX_HELPER" --emit-preview "$WORK/fast-mcp.msg"
            fi
            return 0
        fi
    fi

    # 3. Speaker Volume & Mijia Smart Home fast-path (0 cloud round-trips!)
    if printf '%s\n' "$clean" | grep -Eq '(音量|声音).*(调到|设为|设置|改成|变成)[0-9]+|^(大声点|声音大一点|调大音量|音量调大|小声点|声音小一点|调小音量|音量调小|现在音量多少|当前音量多少|音量是多少)$'; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool speaker_volume 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ]; then
            vop=get; vval=''
            if printf '%s\n' "$clean" | grep -Eq '[0-9]+'; then
                vop=set; vval=$(printf '%s' "$clean" | grep -oE '[0-9]+' | head -n 1)
            elif printf '%s\n' "$clean" | grep -Eq '(大声|大一点|调大)'; then
                vop=adjust; vval=15
            elif printf '%s\n' "$clean" | grep -Eq '(小声|小一点|调小)'; then
                vop=adjust; vval=-15
            fi
            sx_log "[工具] 音量快速直达：$vop $vval"
            raw_out="$WORK/fast-mcp.raw"
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --home-mcp-volume "$vop" "$vval"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            SX_END_DIALOG=0; [ "$code" = 0 ] && [ "$ed" = 1 ] && SX_END_DIALOG=1
            printf '%s' "$msg" > "$WORK/fast-mcp.msg"
            if [ "$mode" = --stream ]; then
                "$SX_HELPER" --emit-delta "$WORK/fast-mcp.msg"
                if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    printf '%s\n' '{"end_dialog":true}'
                fi
                printf '%s\n' '{"done":true}'
            else
                "$SX_HELPER" --emit-preview "$WORK/fast-mcp.msg"
            fi
            return 0
        fi
    fi

    if sx_match_custom_home "$clean" ||
       printf '%s\n' "$clean" | grep -Eq '^(请|帮我|麻烦)?(打开|开启|开一下|关闭|关掉|关一下|调高|调低|调亮|调暗|升高|降低|拉开|拉上|合上|暂停|启动|把).*(灯|台灯|吸顶灯|筒灯|射灯|灯带|空调|窗帘|风扇|电风扇|插座|排插|开关|加湿器|净化器|空气净化器|扫地机|电视|投影仪|浴霸|热水器|新风|地暖|门|模式|情景|回家|离家|睡眠|观影)|^(查询|查看|现在|当前)?(家里|室内|客厅|卧室|书房|厨房|阳台|主卧|次卧|卫生间).*(温度|湿度|状态|开着吗|关了吗)'; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool mijia_home_control 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ]; then
            sx_log "[工具] 米家快速直达：$clean"
            raw_out="$WORK/fast-mcp.raw"
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --home-mcp-action native '当前房间' "$clean" "$clean"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            SX_END_DIALOG=0; [ "$code" = 0 ] && [ "$ed" = 1 ] && SX_END_DIALOG=1
            if [ "$code" = 0 ]; then
                case "$msg" in
                    *操作指令已受理*) msg="好的，已帮你${clean}。";;
                esac
            fi
            printf '%s' "$msg" > "$WORK/fast-mcp.msg"
            if [ "$mode" = --stream ]; then
                "$SX_HELPER" --emit-delta "$WORK/fast-mcp.msg"
                if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                    printf '%s\n' '{"end_dialog":true}'
                fi
                printf '%s\n' '{"done":true}'
            else
                "$SX_HELPER" --emit-preview "$WORK/fast-mcp.msg"
            fi
            return 0
        fi
    fi

    # 4. Weather fast-path (prefetch locally, skip 1st cloud round-trip!)
    if printf '%s\n' "$clean" | grep -Eq '(天气|气温|下雨|带伞|降水|空气质量|雾霾|台风)' &&
       ! printf '%s\n' "$clean" | grep -Eq '(空调|室内|家里|客厅|卧室)'; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool self_weather_query 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ]; then
            city=$(sx_extract_city "$clean")
            sx_log "[工具] 天气快速直达：${city:-默认城市}"
            raw_out="$WORK/fast-mcp.raw"
            arg=$(printf '{"city":%s}' "$(printf '%s' "$city" | "$TOOL" quote)")
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --mcp-tool "$arg"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            if [ "$code" = 0 ] && [ -n "$msg" ]; then
                if sx_augment_request "天气查询" "$msg"; then
                    SX_PREFETCHED_MCP=1
                fi
            fi
            return 1
        fi
    fi

    # 5. News & Web Search fast-path
    if ! printf '%s\n' "$clean" | grep -Eq '(空调|室内|家里|客厅|卧室)'; then
        resolved=$(printf '%s' "$mcp_cfg" | "$SX_HELPER" --resolve-mcp-tool self_news_search 2>/dev/null || :)
        spath=${resolved#*	}
        if [ -n "$resolved" ] && [ -f "$spath" ] && {
            if head -c 1024 "$spath" | grep -q '^# LX06-MCP-CHANNEL-WORDS: '; then
                /bin/sh "$spath" --mcp-match "$clean" >/dev/null 2>&1
            else
                printf '%s\n' "$clean" | grep -Eq '(新闻|头条|热点|要闻|热搜|联网搜|实时搜|实时查|今日.*金价|今天.*金价|今日.*汇率|今天.*汇率|最新消息|发生了什么大事)'
            fi
        }; then
            sx_log "[工具] 网络搜索快速直达：$clean"
            raw_out="$WORK/fast-mcp.raw"
            arg=$(printf '{"query":%s}' "$(printf '%s' "$clean" | "$TOOL" quote)")
            LX06_MCP_SESSION=1 sx_run_mcp_cmd "$raw_out" /bin/sh "$spath" --mcp-tool "$arg"
            parsed=$("$SX_HELPER" --parse-mcp-reply < "$raw_out")
            code=${parsed%%	*}; parsed=${parsed#*	}
            ed=${parsed%%	*}; msg=${parsed#*	}
            if [ "$code" = 0 ] && [ -n "$msg" ]; then
                if [ "$(jsonfilter -i "$raw_out" -e '@.direct' 2>/dev/null)" = true ]; then
                    printf '%s' "$msg" > "$WORK/fast-mcp.msg"
                    if [ "$mode" = --stream ]; then
                        "$SX_HELPER" --emit-delta "$WORK/fast-mcp.msg"
                        printf '%s\n' '{"done":true}'
                    else
                        "$SX_HELPER" --emit-preview "$WORK/fast-mcp.msg"
                    fi
                    return 0
                fi
                if sx_augment_request "新闻与联网搜索" "$msg"; then
                    SX_PREFETCHED_MCP=1
                fi
            fi
            return 1
        fi
    fi

    return 1
}

sx_infer() {
    local mode="$1" model="${2:-${MODEL_ID:-xiaomi/mimo-v2.6-flash}}" no_sys="${3:-}"
    local use_tools=0 mcp_cfg='' rc=0 ex_rc=0
    [ -n "$model" ] || model='xiaomi/mimo-v2.6-flash'
    sx_helper

    SX_END_DIALOG=0
    SX_SILENT_MEDIA=0
    SX_PREFETCHED_MCP=0
    SX_TOOL_ROUND=0
    rm -f "$WORK/tools.json" "$WORK/tool-history.jsonl"
    if [ "$no_sys" != 1 ]; then
        mcp_cfg=$(sx_mcp_scripts_cfg)
        if sx_try_fast_media_mcp "$mode" "$mcp_cfg"; then
            return 0
        fi
        if [ "$SX_PREFETCHED_MCP" != 1 ]; then
            printf '%s' "$mcp_cfg" | "$SX_HELPER" --build-tools-json > "$WORK/tools.json" 2>/dev/null || printf '[]\n' > "$WORK/tools.json"
            if [ -s "$WORK/tools.json" ] && [ "$(tr -d ' \t\r\n' < "$WORK/tools.json")" != '[]' ]; then
                use_tools=1
            fi
        fi
    fi
    sx_ensure_session

    while [ "$SX_TOOL_ROUND" -lt 3 ]; do
        if [ "$no_sys" = 1 ]; then
            "$SX_HELPER" --build-chat "$model" --no-sys < "$WORK/request" > "$WORK/form" || fail '超级小爱请求格式无效。'
        elif [ "$use_tools" = 1 ] && [ "$SX_TOOL_ROUND" -lt 2 ]; then
            "$SX_HELPER" --build-chat "$model" --tools-file "$WORK/tools.json" --tool-history "$WORK/tool-history.jsonl" < "$WORK/request" > "$WORK/form" || fail '超级小爱请求格式无效。'
        else
            "$SX_HELPER" --build-chat "$model" --tool-history "$WORK/tool-history.jsonl" < "$WORK/request" > "$WORK/form" || fail '超级小爱请求格式无效。'
        fi

        rc=0
        if [ "$use_tools" = 1 ] && [ "$SX_TOOL_ROUND" -lt 2 ]; then
            sx_infer_once "$mode" 1 || rc=$?
        else
            sx_infer_once "$mode" 0 || rc=$?
        fi

        if [ "$rc" = 1 ] && [ "${status:-}" = 401 ]; then
            if sx_renew_now; then
                rc=0
                if [ "$use_tools" = 1 ] && [ "$SX_TOOL_ROUND" -lt 2 ]; then
                    sx_infer_once "$mode" 1 || rc=$?
                else
                    sx_infer_once "$mode" 0 || rc=$?
                fi
                if [ "$rc" != 0 ] && [ "$rc" != 3 ]; then
                    [ "${status:-}" = 401 ] && fail '小米登录已失效，请到超级小爱脚本配置中重新登录。'
                    request_failed
                fi
            else
                fail '小米登录已失效，请到超级小爱脚本配置中重新登录。'
            fi
        fi

        if [ "$rc" = 3 ]; then
            ex_rc=0
            sx_exec_tools "$mode" "$mcp_cfg" || ex_rc=$?
            if [ "$ex_rc" = 10 ]; then
                return 0
            fi
            [ "$ex_rc" = 0 ] || fail '超级小爱调用扩展工具失败。'
            SX_TOOL_ROUND=$((SX_TOOL_ROUND + 1))
            continue
        fi

        if [ "$rc" != 0 ]; then
            if [ -s "$WORK/stream-error" ]; then
                fail "超级小爱返回错误：$(head -c 160 "$WORK/stream-error")"
            fi
            [ "$SX_LAST_TRANSPORT_OK" = 1 ] || request_failed
            fail '超级小爱流式回复未完整结束，已停止后续播报。'
        fi

        if [ "$mode" = --stream ]; then
            if [ "$SX_END_DIALOG" = 1 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
                printf '%s\n' '{"end_dialog":true}'
            fi
            printf '%s\n' '{"done":true}'
        fi
        return 0
    done
    fail '超级小爱工具调用轮次过多。'
}

model_request() {
    prepare
    local m
    m=$(field model)
    [ -n "$m" ] || m="${MODEL_ID:-xiaomi/mimo-v2.6-flash}"
    sx_infer --stream "$m"
}

sx_text_test() {
    local question model
    question=$(field question)
    model=$(field MODEL_ID)
    [ -n "$model" ] || model="${MODEL_ID:-xiaomi/mimo-v2.6-flash}"
    [ -n "$question" ] && [ "${#question}" -le 1800 ] || fail '请输入不超过 1800 字节的测试问题。'
    put question "$question"; put role user
    "$TOOL" object role "$WORK/role" content "$WORK/question" > "$WORK/user-input"
    { printf '{"input":['; cat "$WORK/user-input"; printf ']}'; } > "$WORK/request"
    public '音箱正在直连超级小爱进行文字测试…'
    sx_infer --preview "$model" 0
}

structured_account_ready() { sx_ensure_session; }
structured_text_infer() {
    local model="${MODEL_ID:-xiaomi/mimo-v2.6-flash}"
    { printf '{"input":[{"role":"system","content":'; "$TOOL" quote < "$WORK/structured-system"
      printf '},{"role":"user","content":'; "$TOOL" quote < "$WORK/structured-request"; printf '}]}'
    } > "$WORK/request"
    sx_infer --preview "$model" 1 > "$WORK/s-preview"
    get message "$WORK/s-preview" > "$WORK/s-msg" || fail '超级小爱未返回结构化正文。'
    "$TOOL" object text "$WORK/s-msg" > "$WORK/structured-answer"
}

sx_check_quota() {
    sx_ensure_session
    local q_out="$WORK/quota.json" q_st summary
    q_st=$(curl --silent --proto '=https' --connect-timeout 12 --max-time 20 --max-filesize 131072 \
        --config "$WORK/auth" --output "$q_out" --write-out '%{http_code}' "$SX_QUOTA_URL" 2>/dev/null) || q_st=0
    if [ "$q_st" = 401 ]; then
        if sx_renew_now; then
            q_st=$(curl --silent --proto '=https' --connect-timeout 12 --max-time 20 --max-filesize 131072 \
                --config "$WORK/auth" --output "$q_out" --write-out '%{http_code}' "$SX_QUOTA_URL" 2>/dev/null) || q_st=0
        else
            ui_public login '小米登录已失效，请重新登录超级小爱。'
            return 0
        fi
    fi
    if [ "$q_st" = 401 ]; then
        ui_public login '小米登录已失效，请重新登录超级小爱。'
        return 0
    fi
    if [ "$q_st" = 200 ] && summary=$("$SX_HELPER" --quota-summary < "$q_out" 2>/dev/null) && [ -n "$summary" ]; then
        ui_public configure "$summary"
        return 0
    fi
    ui_public configure '超级小爱登录凭据存在（暂未取得额度详情，可点击「文字测试」验证对话）。'
}

account_load() {
    if [ ! -f "$ROOT/$PROVIDER/credentials.json" ]; then
        if [ -f "$ROOT/$PROVIDER/pending-login/at" ]; then
            sx_ui_settings login '已发送小米验证码，请直接填入验证码并点击「验证码登录」（或重新点击「密码登录」）。'
        else
            sx_ui_settings login
        fi
        return
    fi
    sx_ui_settings configure
}

account_status() {
    if [ ! -f "$RECORD" ]; then
        ui_public login '尚未登录超级小爱。请填写小米账号与密码登录。'
        return 0
    fi
    sx_check_quota
}

logout() {
    rm -f "$RECORD"
    rm -rf "$ACCOUNT/pending-login"
    ui_public login '已退出本地超级小爱账户。'
}

dispatch() {
    prepare
    case "$1" in
        login) sx_login_password;;
        verify_login) sx_verify_login;;
        resend_code) sx_resend_code;;
        status) account_status;;
        test) sx_text_test;;
        logout) logout;;
        *) fail '未知操作。';;
    esac
}
