# Unified MCP extension dispatcher shared by DeepSeek / Grok / ChatGPT account scripts.
# Supports all 5 standard MCP scripts (weather_mcp.sh, news_mcp.sh, mijia_mcp.sh,
# online_music_mcp.sh, kids_story_mcp.sh) plus custom # LX06-MCP-TOOL scripts.
# Honors every script's "end_dialog" setting (1=end, 0=keep open).

ACCOUNT_MCP_DEFAULT_JSON='[{"id":"mcp_1","fields":{"script":"time_mcp.sh"}},{"id":"mcp_2","fields":{"script":"weather_mcp.sh"}},{"id":"mcp_3","fields":{"script":"news_mcp.sh"}},{"id":"mcp_4","fields":{"script":"mijia_mcp.sh"}},{"id":"mcp_5","fields":{"script":"online_music_mcp.sh"}},{"id":"mcp_6","fields":{"script":"kids_story_mcp.sh"}}]'
export MODEL_MCP_SCRIPTS="${MODEL_MCP_SCRIPTS-$ACCOUNT_MCP_DEFAULT_JSON}"

account_mcp_log() {
    local _name="${0##*/}" _lf _ts _sz
    _lf="/tmp/lx06-keeper-logs/${_name}.log"
    _ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$_lf" ] && [ ! -L "$_lf" ]; then
          _sz=$(wc -c <"$_lf" 2>/dev/null || echo 0)
          case "$_sz" in ''|*[!0-9]*) _sz=0;; esac
          [ "$_sz" -le 60000 ] || mv -f "$_lf" "$_lf.1" 2>/dev/null || :
      fi
      [ ! -L "$_lf" ] && printf '%s %s\n' "$_ts" "$*" >>"$_lf" ) 2>/dev/null || :
}

account_mcp_is_valid_script() {
    local _p="$1" _b="${1##*/}"
    [ -f "$_p" ] && [ ! -L "$_p" ] && [ -O "$_p" ] || return 1
    case "$_b" in ''|.*|*[!A-Za-z0-9._-]*) return 1;; *.sh) ;; *) return 1;; esac
    head -c 2048 "$_p" 2>/dev/null | grep -Eq '^# LX06-(HOME-MCP: 1|MUSIC-MCP: 1|MCP-TOOL: )'
}

account_mcp_catalog_json() {
    local _first=1 _p _b _dir=/data/lx06/apps
    printf '{"options":{"MODEL_MCP_CATALOG":['
    if [ -d "$_dir" ]; then
        for _p in "$_dir"/*.sh; do
            account_mcp_is_valid_script "$_p" || continue
            _b="${_p##*/}"
            [ "$_first" = 1 ] || printf ','
            _first=0
            printf '{"value":"%s","label":"%s"}' "$_b" "$_b"
        done
    fi
    printf ']}}\n'
}

account_mcp_enabled_scripts() {
    local _raw="${MODEL_MCP_SCRIPTS:-}" _saved
    if [ -z "$_raw" ] && [ -x "${SETTINGS:-/usr/lib/lx06/script-settings}" ]; then
        _saved=$("${SETTINGS:-/usr/lib/lx06/script-settings}" show "$0" 2>/dev/null || :)
        _raw=$(printf '%s' "$_saved" | jsonfilter -e '@.values.MODEL_MCP_SCRIPTS' 2>/dev/null || :)
    fi
    [ -n "$_raw" ] || _raw="$ACCOUNT_MCP_DEFAULT_JSON"
    printf '%s\n' "$_raw" | grep -oE '[A-Za-z0-9._-]+\.sh' | awk '!seen[$0]++'
}

account_mcp_find_kind() {
    # $1 = home | music | weather | news | story
    local _want="$1" _b _p _hdr
    for _b in $(account_mcp_enabled_scripts); do
        _p="/data/lx06/apps/$_b"
        [ -f "$_p" ] && [ ! -L "$_p" ] && [ -O "$_p" ] || continue
        _hdr=$(head -c 2048 "$_p" 2>/dev/null || :)
        case "$_want" in
            home)    printf '%s\n' "$_hdr" | grep -qx '# LX06-HOME-MCP: 1' && { printf '%s\n' "$_p"; return 0; };;
            music)   printf '%s\n' "$_hdr" | grep -qx '# LX06-MUSIC-MCP: 1' && { printf '%s\n' "$_p"; return 0; };;
            weather) printf '%s\n' "$_hdr" | grep -qx '# LX06-MCP-TOOL: self\.weather\.query' && { printf '%s\n' "$_p"; return 0; };;
            news)    printf '%s\n' "$_hdr" | grep -qx '# LX06-MCP-TOOL: self\.news\.search' && { printf '%s\n' "$_p"; return 0; };;
            story)   printf '%s\n' "$_hdr" | grep -qx '# LX06-MCP-TOOL: self\.story\.playback' && { printf '%s\n' "$_p"; return 0; };;
            time)    printf '%s\n' "$_hdr" | grep -qx '# LX06-MCP-TOOL: self\.time\.query' && { printf '%s\n' "$_p"; return 0; };;
        esac
    done
    return 1
}

account_mcp_last_user() {
    # Extract last user message from $WORK/request ({"input":[...]})
    local _req="$1" _raw
    _raw=$(jsonfilter -i "$_req" -e '@.input[-1].content' 2>/dev/null || :)
    if [ -z "$_raw" ]; then
        _raw=$(jsonfilter -i "$_req" -e '@.input[@.role="user"].content' 2>/dev/null | tail -n 1 || :)
    fi
    printf '%s' "$_raw"
}

account_mcp_json_str() {
    printf '%s' "$1" | "${TOOL:-/usr/bin/lx06-model-tool}" quote
}

account_mcp_emit_direct() {
    local _raw="$1" _default_end="${2:-0}" _silent_play="${3:-0}" _line _code _ed _msg _qmsg _will_end=0 _is_play=0
    _line=$(printf '%s\n' "$_raw" | awk '/^[[:space:]]*\{/{last=$0} END{print last}')
    _code=1; _ed=-1; _msg=
    if [ -n "$_line" ]; then
        _code=$(printf '%s' "$_line" | jsonfilter -e '@.code' 2>/dev/null || printf 1)
        _ed=$(printf '%s' "$_line" | jsonfilter -e '@.end_dialog' 2>/dev/null || printf '%s' -1)
        _msg=$(printf '%s' "$_line" | jsonfilter -e '@.query_message' 2>/dev/null || :)
        [ -n "$_msg" ] || _msg=$(printf '%s' "$_line" | jsonfilter -e '@.message' 2>/dev/null || :)
    fi
    [ -n "$_msg" ] || _msg='已执行。'
    _msg=$(printf '%s' "$_msg" | tr '\r\n\t' '   ')
    if [ "$_code" = 0 ] && [ "${LX06_ACCOUNT_END_DIALOG:-0}" = 1 ]; then
        if [ "$_ed" = 1 ] || [ "$_ed" = true ]; then
            _will_end=1
        elif [ "$_ed" = -1 ] && [ "$_default_end" = 1 ]; then
            _will_end=1
        fi
    fi
    if [ "$_code" = 0 ] && [ "$_silent_play" = 1 ]; then
        case "$_msg" in
            *播放《*|*已播放*|*已切换*|*正在准备*) _is_play=1;;
        esac
    fi
    if [ "$_will_end" = 1 ] && [ "$_is_play" = 1 ]; then
        account_mcp_log "[回复] ${_msg}（立即直切出声）"
        printf '%s\n' '{"end_dialog":true}'
        printf '%s\n' '{"done":true}'
        return 0
    fi
    if [ "$_code" = 0 ] && [ "$_default_end" = 0 ]; then
        case "$_msg" in
            *操作指令已受理*) _msg="好的，已执行。";;
        esac
    fi
    if [ "$_code" = 0 ] && [ "$_default_end" = 1 ]; then
        case "$_msg" in
            已从*播放《*》*)
                _msg="${_msg#*《}"; _msg="${_msg%%》*}"
                _msg="好的，正在播放《${_msg}》。";;
        esac
    fi
    _qmsg=$(account_mcp_json_str "$_msg")
    printf '{"delta":%s}\n' "$_qmsg"
    if [ "$_will_end" = 1 ]; then
        printf '%s\n' '{"end_dialog":true}'
    fi
    printf '%s\n' '{"done":true}'
}

account_mcp_augment_request() {
    # Inject tool context into $WORK/request as a user turn so DeepSeek
    # (which only accepts user/assistant roles), Grok, and ChatGPT all work.
    local _req="$1" _label="$2" _result="$3" _orig _merged _qmerged _clean
    _orig=$(account_mcp_last_user "$_req")
    _clean=$(printf '%s' "$_result" | tr '\r\n\t' '   ' | "${TOOL:-/usr/bin/lx06-model-tool}" clip 1600)
    _merged="【${_label}实时返回数据】${_clean} 【要求】请严格依据以上实时返回数据，用自然、简洁的中文口语回答用户问题（数据中未提供的项如农历、节日、星座冲煞、宜忌表示用户已关闭播报，请勿自行补充或编造），严禁使用Markdown符号、星号、井号或列表排版。用户问题：${_orig}"
    _qmerged=$(account_mcp_json_str "$_merged")
    [ -n "$_qmerged" ] || return 0
    printf '{"input":[{"role":"user","content":%s}]}\n' "$_qmerged" > "${_req}.mcp" &&
        mv -f "${_req}.mcp" "$_req"
}

account_mcp_extract_city() {
    local _q="$1"
    printf '%s' "$_q" | sed -E \
        -e 's/(请问|帮我|给我|查一下|查询|看看|告诉我|一下|现在|今天|明天|后天|大后天|本周|这周|未来几天|未来三天|最近|未来|几天|出门|的|天气怎么样|天气如何|天气预报|天气情况|天气好不好|天气|气温怎么样|气温多少|气温|会不会下雨|会下雨吗|下不下雨|下雨了吗|下雨了没|下雨吗|会下雨|要不要带伞|需要带伞吗|要带伞吗|带伞吗|冷不冷|热不热|多少度|怎么样|如何|吗|呢|呀|啊|？|\?|。|！|!|，|,| )//g'
}

account_mcp_match_custom_home() {
    local _q="$1" _saved _names _norm_q
    [ -x "${SETTINGS:-/usr/lib/lx06/script-settings}" ] || return 1
    _saved=$("${SETTINGS:-/usr/lib/lx06/script-settings}" show /data/lx06/apps/mijia_mcp.sh 2>/dev/null || :)
    [ -n "$_saved" ] || return 1
    _names=$(printf '%s' "$_saved" | jsonfilter -e '@.values.manual_devices' 2>/dev/null || :)
    [ -n "$_names" ] && [ "$_names" != '[]' ] || return 1
    _norm_q=$(printf '%s' "$_q" | sed -E 's/(。|！|？|，|、|[[:space:]]|[,.!?])+//g')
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

account_mcp_channel_matches() {
    local _script="$1" _text="$2" _legacy="$3"
    if head -c 1024 "$_script" | grep -q '^# LX06-MCP-CHANNEL-WORDS: '; then
        /bin/sh "$_script" --mcp-match "$_text" >/dev/null 2>&1
    else
        printf '%s\n' "$_text" | grep -Eq -e "$_legacy"
    fi
}

account_mcp_try_handle() {
    # Returns 0 if handled directly (already emitted delta/end_dialog/done);
    # Returns 1 to continue normal cloud model inference (possibly with augmented $WORK/request).
    local _req="$WORK/request" _q _clean _sp _raw _act _arg _city _msg _line
    [ -s "$_req" ] || return 1
    _q=$(account_mcp_last_user "$_req")
    _clean=$(printf '%s' "$_q" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/(。|！|？|，|、|\?|!|\.|,)+$//')
    [ -n "$_clean" ] || return 1

    # 1. Story MCP (kids_story_mcp.sh)
    if _sp=$(account_mcp_find_kind story); then
        if account_mcp_channel_matches "$_sp" "$_clean" '(讲|说|听|放|播放).*(故事)|^(下一个故事|换个故事|换一个故事|上一个故事|再讲一遍|故事循环|循环讲故事|单曲循环故事|取消故事循环|关闭故事循环|停止讲故事|不要讲故事了|别讲故事了|结束讲故事|儿童故事|睡前故事|童话故事|成语故事|寓言故事|神话故事|西游记故事|三国故事|历史故事|科普故事|恐龙故事|动物故事|绘本故事|习惯故事|民间故事|探险故事|古诗故事|名著故事)$'; then
            account_mcp_log "[工具] 故事点播：$_clean"
            _arg=$(printf '{"query":%s}' "$(account_mcp_json_str "$_clean")")
            _raw=$(LX06_MCP_SESSION=1 /bin/sh "$_sp" --mcp-tool "$_arg" 2>/dev/null || :)
            account_mcp_emit_direct "$_raw" 1 1
            return 0
        fi
    fi

    # 2. Online Music MCP (online_music_mcp.sh)
    if _sp=$(account_mcp_find_kind music); then
        _act=; _arg=
        if printf '%s\n' "$_clean" | grep -Eq '^((播放)?下一首(歌)?|切到下一首|换一首|换首歌|切歌)$'; then
            _act=next; _arg=''
        elif printf '%s\n' "$_clean" | grep -Eq '^((播放)?上一首(歌)?|切到上一首)$'; then
            _act=previous; _arg=''
        elif printf '%s\n' "$_clean" | grep -Eq '^(重播|重新播放|再放一遍|再听一遍)$'; then
            _act=replay; _arg=''
        elif printf '%s\n' "$_clean" | grep -Eq '^(继续播放(音乐)?|继续听歌)$'; then
            _act=resume; _arg=''
        elif printf '%s\n' "$_clean" | grep -Eq '^((停止|结束)播放(音乐)?|停止音乐|音乐停止|关掉音乐|关闭音乐|退出音乐播放|(不要|别)放(音乐|歌)?了)$'; then
            _act=stop; _arg=''
        elif printf '%s\n' "$_clean" | grep -Eq '^(开启|打开|这首歌)?单曲循环$|^(取消|关闭|退出|不要)单曲循环$|^(顺序播放|随机播放|按顺序播放|切换到顺序播放|切换到随机播放)$'; then
            _act=mode; _arg="$_clean"
        elif printf '%s\n' "$_clean" | grep -Eq '^(请帮我|麻烦帮我|麻烦|请|帮我|给我)?(((随机)?播放(歌曲|音乐|一首|点)?|随便(播放|放)点|我(要|想)听|(放|来)((一)?首|点)|开点|听).+|播放音乐|播放歌曲|放音乐|放首歌|放点音乐|来首歌|来点音乐|听首歌|听音乐|听歌|随便播放|随便听听|随机播放|随机听歌)|^((抖音)?热歌|热门歌曲|最火的歌|好听的歌|儿歌|粤语歌(曲)?|经典老歌|轻音乐|纯音乐|助眠音乐|车载音乐|运动歌曲|广场舞|黄梅戏)$'; then
            _act=play; _arg="$_clean"
        fi
        if [ -n "$_act" ]; then
            account_mcp_log "[工具] 音乐点播：$_act $_arg"
            _raw=$(LX06_MCP_SESSION=1 /bin/sh "$_sp" --music-mcp "$_act" "$_arg" 2>/dev/null || :)
            account_mcp_emit_direct "$_raw" 1 1
            return 0
        fi
    fi

    # 3. Mijia Smart Home & Speaker Volume MCP (mijia_mcp.sh)
    if _sp=$(account_mcp_find_kind home); then
        # Speaker volume
        if printf '%s\n' "$_clean" | grep -Eq '(音量|声音).*(调到|设为|设置|改成|变成)[0-9]+|^(大声点|声音大一点|调大音量|音量调大|小声点|声音小一点|调小音量|音量调小|现在音量多少|当前音量多少|音量是多少)$'; then
            local _vop=get _vval=''
            if printf '%s\n' "$_clean" | grep -Eq '[0-9]+'; then
                _vop=set; _vval=$(printf '%s' "$_clean" | grep -oE '[0-9]+' | head -n 1)
            elif printf '%s\n' "$_clean" | grep -Eq '(大声|大一点|调大)'; then
                _vop=adjust; _vval=15
            elif printf '%s\n' "$_clean" | grep -Eq '(小声|小一点|调小)'; then
                _vop=adjust; _vval=-15
            fi
            account_mcp_log "[工具] 音量调节：$_vop $_vval"
            _raw=$(LX06_MCP_SESSION=1 /bin/sh "$_sp" --home-mcp-volume "$_vop" "$_vval" 2>/dev/null || :)
            account_mcp_emit_direct "$_raw" 0
            return 0
        fi
        # Smart home control or custom device alias
        if account_mcp_match_custom_home "$_clean" ||
           printf '%s\n' "$_clean" | grep -Eq '^(请|帮我|麻烦)?(打开|开启|开一下|关闭|关掉|关一下|调高|调低|调亮|调暗|升高|降低|拉开|拉上|合上|暂停|启动|把).*(灯|台灯|吸顶灯|筒灯|射灯|灯带|空调|窗帘|风扇|电风扇|插座|排插|开关|加湿器|净化器|空气净化器|扫地机|电视|投影仪|浴霸|热水器|新风|地暖|门|模式|情景|回家|离家|睡眠|观影)|^(查询|查看|现在|当前)?(家里|室内|客厅|卧室|书房|厨房|阳台|主卧|次卧|卫生间).*(温度|湿度|状态|开着吗|关了吗)'; then
            account_mcp_log "[工具] 米家控制：$_clean"
            _raw=$(LX06_MCP_SESSION=1 /bin/sh "$_sp" --home-mcp-action native '当前房间' "$_clean" "$_clean" 2>/dev/null || :)
            case "$_raw" in
                *'"code":0'*'操作指令已受理'*|*'"code": 0'*'操作指令已受理'*)
                    _ed=$(printf '%s\n' "$_raw" | awk '/^[[:space:]]*\{/{last=$0} END{print last}' | jsonfilter -e '@.end_dialog' 2>/dev/null || printf '%s' -1)
                    _raw=$(printf '{"code":0,"end_dialog":%s,"message":%s}' "$([ "$_ed" = 1 ] && echo 1 || echo 0)" "$(account_mcp_json_str "好的，已帮你${_clean}。")")
                    ;;
            esac
            account_mcp_emit_direct "$_raw" 0
            return 0
        fi
    fi

    # 4. Weather MCP (weather_mcp.sh) -> fetch live data & inject into model context
    if _sp=$(account_mcp_find_kind weather); then
        if account_mcp_channel_matches "$_sp" "$_clean" '(天气|气温|下雨|带伞|降水|空气质量|雾霾|台风)' &&
           ! printf '%s\n' "$_clean" | grep -Eq '(空调|室内|家里|客厅|卧室)'; then
            _city=$(account_mcp_extract_city "$_clean")
            account_mcp_log "[工具] 查天气：${_city:-默认城市}"
            local _day=today
            case "$_clean" in
                *今天*明天*|*未来*|*这几天*|*接下来几天*|*三天*|*一周*) _day=forecast;;
                *后天*|*後天*) _day=day_after;;
                *明天*|*明日*) _day=tomorrow;;
            esac
            _arg=$(printf '{"city":%s,"day":"%s"}' "$(account_mcp_json_str "$_city")" "$_day")
            _raw=$(/bin/sh "$_sp" --mcp-tool "$_arg" 2>/dev/null || :)
            _line=$(printf '%s\n' "$_raw" | awk '/^[[:space:]]*\{/{last=$0} END{print last}')
            _msg=$(printf '%s' "$_line" | jsonfilter -e '@.message' 2>/dev/null || :)
            if [ -n "$_msg" ]; then
                account_mcp_augment_request "$_req" "天气查询（只答所问日期，用一句话，不加出门建议）" "$_msg"
            fi
            return 1
        fi
    fi

    # 5. News & Web Search MCP (news_mcp.sh) -> fetch live data & inject into model context
    if _sp=$(account_mcp_find_kind news); then
        if account_mcp_channel_matches "$_sp" "$_clean" '(新闻|头条|热点|要闻|热搜|联网搜|实时搜|实时查|今日.*金价|今天.*金价|今日.*汇率|今天.*汇率|最新消息|发生了什么大事)'; then
            case "$_clean" in *空调*|*室内*|*客厅*|*卧室*|*家里*) return 1;; esac
            account_mcp_log "[工具] 网络搜索：$_clean"
            _arg=$(printf '{"query":%s}' "$(account_mcp_json_str "$_clean")")
            _raw=$(/bin/sh "$_sp" --mcp-tool "$_arg" 2>/dev/null || :)
            _line=$(printf '%s\n' "$_raw" | awk '/^[[:space:]]*\{/{last=$0} END{print last}')
            _msg=$(printf '%s' "$_line" | jsonfilter -e '@.message' 2>/dev/null || :)
            if [ -n "$_msg" ] && [ "$(printf '%s' "$_line" | jsonfilter -e '@.direct' 2>/dev/null)" = true ]; then
                account_mcp_emit_direct "$_raw" 0
                return 0
            fi
            if [ -n "$_msg" ]; then
                account_mcp_augment_request "$_req" "新闻与联网搜索" "$_msg"
            fi
            return 1
        fi
    fi

    # 6. Time & Perpetual Calendar MCP (time_mcp.sh) -> local <15ms offline lookup
    if _sp=$(account_mcp_find_kind time); then
        if account_mcp_channel_matches "$_sp" "$_clean" '(现在几点|几点了|几点钟|现在什么时间|当前时间|报一下时间|报时|今天几号|今天几月几|今天星期几|今天周几|今天礼拜几|明天几号|明天星期几|明天周几|后天几号|后天星期几|昨天几号|昨天星期几|前天几号|农历|阴历|阳历|公历|万年历|黄历|老黄历|宜忌|忌宜|冲煞|冲什么|今天冲|什么星座|星座是什么|节气|立春|雨水|惊蛰|春分|清明|谷雨|立夏|小满|芒种|夏至|小暑|大暑|立秋|处暑|白露|秋分|寒露|霜降|立冬|小雪|大雪|冬至|春节|过年|除夕|元宵|端午|中秋|重阳|七夕|腊八|小年|元旦|劳动节|国庆节|圣诞节|母亲节|父亲节|闰月|闰年|生肖|干支|什么年|(下|本|这|上)(周|星期)(一|二|三|四|五|六|日|天)|([0-9]|一|二|两|三|四|五|六|七|八|九|十)+天(前|后))'; then
            account_mcp_log "[工具] 万年历/时间：$_clean"
            _arg=$(printf '{"query":%s}' "$(account_mcp_json_str "$_clean")")
            _raw=$(/bin/sh "$_sp" --mcp-tool "$_arg" 2>/dev/null || :)
            _line=$(printf '%s\n' "$_raw" | awk '/^[[:space:]]*\{/ {last=$0} END{print last}')
            _msg=$(printf '%s' "$_line" | jsonfilter -e '@.message' 2>/dev/null || :)
            if [ -n "$_msg" ]; then
                account_mcp_augment_request "$_req" "万年历与时间" "$_msg"
            fi
            return 1
        fi
    fi

    return 1
}
