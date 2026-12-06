"""Exercise the actual music selection loop without starting a speaker."""
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / 'runtime/model-adapter/online_music_mcp.sh'
FUNCTIONS, ENTRY_MARKER, _ = SCRIPT.read_text(encoding='utf8').partition('\nif [ "${1:-}" = --official-music ]')
if not ENTRY_MARKER:
    raise RuntimeError('Cannot isolate music functions from executable entry')
WAKEUP = SCRIPT.parents[2] / 'hooks/xiaoai/wakeup.sh'


def run_shell(flags, source, *arguments, **kwargs):
    with tempfile.TemporaryDirectory() as temp:
        fixture = Path(temp) / 'fixture.sh'
        fixture.write_text(source, encoding='utf8')
        return subprocess.run(['sh', flags, str(fixture), *arguments], **kwargs)


class MusicSourcePriority(unittest.TestCase):
    def run_music_fixture(self, fixture, condition):
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('-e', FUNCTIONS + fixture, temp, condition,
                                    capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            return result.stdout.strip()

    def test_phrasing_preserves_song_artist_and_theme(self):
        fixture = r'''
music_scope "$2"
printf '%s|%s|%s\n' "$scope" "$artist" "$request_text"
'''
        for phrase, expected in (
            ('我要听周杰伦的歌', 'artist|周杰伦|播放周杰伦的歌'),
            ('播放周杰伦的歌', 'artist|周杰伦|播放周杰伦的歌'),
            ('来首晴天', 'search||播放晴天'),
            ('播放江南', 'search||播放江南'),
            ('来一首嗨歌', 'theme||播放嗨歌'),
            ('播放睡眠的歌', 'theme||播放助眠轻音乐'),
            ('播放利于睡眠的歌', 'theme||播放助眠轻音乐'),
            ('我要听十年', 'search||播放十年'),
            ('给我播放林俊杰的江南', 'song|林俊杰|播放林俊杰的江南'),
            ('随便播放点音乐', 'random||随机播放歌曲'),
            ('随便听听', 'random||随机播放歌曲'),
            ('随机听歌', 'random||随机播放歌曲'),
            ('抖音热曲', 'chart||播放抖音热歌'),
            ('播放抖音热曲', 'chart||播放抖音热歌'),
            ('播放抖音热歌', 'chart||播放抖音热歌'),
        ):
            with self.subTest(phrase=phrase):
                self.assertEqual(self.run_music_fixture(fixture, phrase), expected)

    def test_spoken_title_keeps_the_version_when_punctuation_is_omitted(self):
        fixture = r'''
title_matches '幻昼3.0（纯音版）' '幻昼3.0纯音版'
title_matches '晴天（现场版）' '晴天现场版'
bili_parser() {
    case "$1:$2" in
        --title-hanzi:9万字我爱你) printf '九万字我爱你';;
        --title-hanzi:九万字我爱你) printf '九万字我爱你';;
        *) return 1;;
    esac
}
title_matches '九万字（我爱你）' '9万字我爱你'
if title_matches '九万字（另一个版本）' '9万字我爱你'; then exit 13; fi
if title_matches '幻昼3.0（纯音版）' '幻昼3.0'; then exit 11; fi
if title_matches '幻昼3.0（纯音版）' '幻昼3.0现场版'; then exit 12; fi
printf 'clean'
'''
        self.assertEqual(self.run_music_fixture(fixture, 'version-text'), 'clean')

    def test_absent_current_receipt_is_a_clean_idle_state(self):
        fixture = r'''
state_dir=$1
if public_read_receipt 2>"$state_dir/stderr"; then exit 10; fi
[ ! -s "$state_dir/stderr" ]
printf 'owned a 1 pcm:100\n' >"$state_dir/current"
public_read_receipt
[ "$public_receipt" = owned ]
printf 'clean'
'''
        self.assertEqual(self.run_music_fixture(fixture, 'idle-receipt'), 'clean')

    def test_online_lx_subscriptions_try_the_next_recognized_manifest(self):
        fixture = r'''
lx_source_file="$1/subscriptions"
bad=https://raw.githubusercontent.com/pdone/lx-music-source/main/missing/latest.js
good=https://github.com/pdone/lx-music-source/blob/main/feichangdao/latest.js
lx_get() {
    case "$3" in
        */missing/latest.js) return 1;;
        */feichangdao/latest.js)
            cat <<'END'
 * @version v5
const QISHUI_H5_API = 'https://api.qishui.com/luna/h5/track_v2';
qs: musicUrl
qs: search
END
            ;;
        *) return 1;;
    esac
}
version=$(lx_source_refresh "$bad,$good")
[ "$version" = v5 ]
lx_source_read
[ "$lx_endpoint" = track_v2 ]
before=$(cat "$lx_source_file")
if lx_source_refresh 'https://raw.githubusercontent.com/pdone/lx-music-source/main/missing/latest.js'; then exit 10; fi
[ "$(cat "$lx_source_file")" = "$before" ]
if lx_source_links "http://127.0.0.1/x"; then exit 11; fi
wrapped='https\://gh-proxy.org/https\://raw\.githubusercontent.com/pdone/lx-music-source/main/qdy/latest.js\'
[ "$(lx_source_links "$wrapped")" = 'https://gh-proxy.org/raw.githubusercontent.com/pdone/lx-music-source/main/qdy/latest.js' ]
if lx_source_links 'https\://gh-proxy.org/https\://example.com/pdone/lx-music-source/main/qdy/latest.js'; then exit 13; fi
if lx_source_links "$good,$bad,https://raw.githubusercontent.com/pdone/lx-music-source/main/three/latest.js,https://raw.githubusercontent.com/pdone/lx-music-source/main/four/latest.js"; then exit 12; fi
printf 'updated'
'''
        self.assertEqual(self.run_music_fixture(fixture, 'subscriptions'), 'updated')

    def test_qishui_h5_accepts_omitted_status_only_for_the_requested_track(self):
        fixture = r'''
lx_qishui_json() { printf '%s\n' "$response"; }
get() {
    case "$1:$2" in
        'zero:@.status_code') echo 0;;
        'error:@.status_code') echo 1000005;;
        'zero:@.track.id'|'omitted:@.track.id'|'error:@.track.id') echo 202;;
        'wrong:@.track.id') echo 303;;
        *) return 1;;
    esac
}
for endpoint in track track_v2; do
    response=zero
    [ "$(lx_qishui_detail "$endpoint" 202)" = zero ]
    response=omitted
    [ "$(lx_qishui_detail "$endpoint" 202)" = omitted ]
    for response in error wrong missing; do
        if lx_qishui_detail "$endpoint" 202; then exit 11; fi
    done
done
printf 'verified'
'''
        self.assertEqual(self.run_music_fixture(fixture, 'h5-status'), 'verified')

    def test_qishui_suggestions_rank_exact_labels_and_deduplicate_ids(self):
        fixture = r'''
get() {
    case "$1:$2" in
        'suggestions:@.sugs[*]') printf '%s\n' loose exact reverse duplicate regular nontrack;;
        'loose:@.entity.track.id'|'duplicate:@.entity.track.id') echo 101;;
        'exact:@.entity.track.id') echo 202;;
        'reverse:@.entity.track.id') echo 303;;
        'regular:@.entity.track.id') echo 404;;
        'loose:@.suggestion') echo '别的歌';;
        'exact:@.suggestion'|'duplicate:@.suggestion') echo '歌手 幻昼3.0 (纯音版)';;
        'reverse:@.suggestion') echo '幻昼3.0（纯音版） 歌手';;
        *) return 1;;
    esac
}
lx_qishui_suggestions suggestions '幻昼3.0纯音版' 歌手
'''
        self.assertEqual(self.run_music_fixture(fixture, 'rank'), '1\t202\n1\t303\n1\t101\n2\t404')

    def test_qishui_homophones_require_exact_artist_and_one_distinct_title(self):
        fixture = r'''
scope=song
music_title=亲密友间
artist=张靓颖
music_trace() { :; }
uptime_seconds() { printf '100'; }
lx_source_choose() { printf 'track'; }
public_network_allowed() { :; }
lx_qishui_json() { printf 'suggestions'; }
lx_qishui_suggestions() {
    printf '2\t11\n'
    case "$2:$condition" in
        *:conflict) printf '2\t12\n';;
        *:exact) printf '1\t13\n';;
    esac
}
lx_qishui_detail() { printf '%s' "$2"; }
lx_qishui_media() { :; }
get() {
    case "$1:$2" in
        '11:@.track.name') printf '亲密有间';;
        '12:@.track.name') printf '亲密友见';;
        '13:@.track.name') printf '亲密友间';;
        *:'@.track.artists[*].name')
            [ "$condition" != different-artist ] && printf '张靓颖' || printf '其他歌手';;
        *:'@.track.duration') printf '297311';;
        *:'@.track_player.video_model') printf 'complete';;
        *) return 1;;
    esac
}
bili_parser() {
    case "$1:$2:$3" in
        --title-sound:亲密友间:亲密有间|--title-sound:亲密友间:亲密友见) return 0;;
        *) return 1;;
    esac
}
condition=$2
lx_catalog | cut -f1
'''
        for condition, expected in (
            ('single', '@qishui-speech-fallback'), ('conflict', ''),
            ('different-artist', ''), ('exact', 'qishui:13'),
        ):
            with self.subTest(condition=condition):
                self.assertEqual(self.run_music_fixture(fixture, condition), expected)

    def test_qishui_numeric_title_with_lyrics_checks_the_artist_and_lyrics(self):
        fixture = r'''
scope=song
music_title=9万字我爱你苍凉双眼留有余温
artist=张靓颖
condition=$2
if [ "$condition" = short-lyric ]; then music_title=9万字我爱你; fi
music_trace() { :; }
uptime_seconds() { printf '100'; }
lx_source_choose() { printf 'track'; }
public_network_allowed() { :; }
lx_qishui_json() {
    [ "$2:$3" = '--data-urlencode:q=张靓颖 九万字' ] || return 42
    printf 'suggestions'
}
lx_qishui_suggestions() { printf '1\t11\n'; }
lx_qishui_detail() { printf '%s' "$2"; }
lx_qishui_media() { [ "$condition" != preview ]; }
get() {
    case "$2" in
        '@.track.name') printf '九万字';;
        '@.track.artists[*].name')
            [ "$condition" != different-artist ] && printf '张靓颖' || printf '其他歌手';;
        '@.track.duration') printf '231521';;
        '@.track_player.video_model') printf 'complete';;
        '@.lyric.content')
            [ "$condition" != different-lyrics ] &&
                printf '[83000,4000]<0,123,0>我<123,222,0>爱<345,123,0>你苍凉双眼，\n[01:24.000]留有余温' || printf '别的歌词';;
        *) return 1;;
    esac
}
bili_parser() {
    case "$1:$2" in
        --title-hanzi:9万字*) printf '九%s' "${2#9}";;
        --title-hanzi:九万字*) printf '%s' "$2";;
        *) return 1;;
    esac
}
lx_catalog | cut -f1
'''
        for condition, expected in (
            ('matching', '@qishui-speech-fallback'), ('short-lyric', '@qishui-speech-fallback'),
            ('preview', '@qishui-lyric-title'),
            ('different-artist', ''), ('different-lyrics', ''),
        ):
            with self.subTest(condition=condition):
                self.assertEqual(self.run_music_fixture(fixture, condition), expected)

    def test_qishui_homophone_cannot_preempt_an_exact_bilibili_result(self):
        fixture = r'''
state_dir=$1
condition=$2
scope=song
artist=张靓颖
bili_account_ready() { :; }
can_stream() { [ "$1" = --progressive-mp4 ]; }
public_pcm_binary() { printf can_stream; }
get() {
    case "$2" in
        '@.values.lx_source_urls') printf '[{}]';;
        '@.values.source_order') printf lx_first;;
        *) return 1;;
    esac
}
music_trace() { :; }
public_clear_idle_scratch() { :; }
public_request_begin() { public_request=ticket; }
public_cancel_unheard_lane_pick() { :; }
public_request_current() { [ "${1:-}" = ticket ]; }
public_wait_pending() { :; }
public_snapshot() { :; }
public_guard_replacement() { :; }
public_lock_refill() { :; }
public_stop_owned_for_new_pick() { return 1; }
flock() { :; }
public_network() { "$@"; }
lx_catalog() {
    case "$condition" in
        lyric*) printf '@qishui-lyric-title\t九万字\n';;
        *) printf '@qishui-speech-fallback\t'
           catalog_line qishui:11 297311 "$lx_source_name" 亲密有间 张靓颖 track;;
    esac
}
public_search_pick() {
    case "$condition" in
        exact|lyric-exact) catalog_line bilibili:fixture 297311 哔哩哔哩 亲密友间 张靓颖 digest;;
    esac
}
bili_search() {
    [ "$1:$2:$3:$4" = 'song:张靓颖 九万字:九万字:张靓颖' ] || return 20
    catalog_line bilibili:verified-lyric 232000 哔哩哔哩 九万字 张靓颖 digest
}
public_begin_pick() { printf '%s\n' "$1" | cut -f1; }
begin_public_playlist() { printf '%s\n' "$1" | cut -f1; }
play_from_sources
'''
        self.assertEqual(self.run_music_fixture(fixture, 'exact'), 'bilibili:fixture')
        self.assertEqual(self.run_music_fixture(fixture, 'phonetic'), 'qishui:11')
        self.assertEqual(self.run_music_fixture(fixture, 'lyric'), 'bilibili:verified-lyric')
        self.assertEqual(self.run_music_fixture(fixture, 'lyric-exact'), 'bilibili:fixture')

    def test_luoxue_reports_declared_libraries_without_running_the_manifest(self):
        fixture = r'''
lx_source_catalogues <<'END'
const QISHUI_H5_API = 'https://api.qishui.com/luna/h5/track'
const CHKSZ_API = 'https://api.chksz.top/api'
const SUYIN_KW_API = 'https://oiapi.net/api/Kuwo'
const SUYIN_MG_API = 'https://api.xcvts.cn/api/music/migu'
send(EVENT_NAMES.inited, {
  sources: {
    wy: {name:'网易云音乐',actions:['musicUrl','search']},
    tx: {name:'QQ音乐',actions:['musicUrl']},
    kw: {name:'酷我音乐',actions:['musicUrl','search']},
    kg: {name:'酷狗音乐',actions:['musicUrl']},
    mg: {name:'咪咕音乐',actions:['musicUrl','search']},
    qs: {
        name:'汽水音乐',
        actions:[
            'musicUrl','search','lyric'
        ],
    },
    bd: {name:'百度音乐',actions:['musicUrl']},
  }
})
END
'''
        self.assertEqual(self.run_music_fixture(fixture, 'catalogues'), 'wy S\ntx P\nkw S\nkg P\nmg S\nqs A\nbd U')

    def test_luoxue_tests_all_rows_and_keeps_each_keyword_result(self):
        fixture = r'''
get() {
    case "$2" in
        '@.values.lx_source_urls') echo '[]';;
        '@.rows[0].fields.url') echo 'https://raw.githubusercontent.com/pdone/lx-music-source/main/feichangdao/latest.js';;
        '@.rows[1].fields.url') echo 'https://unsupported.example/invalid.js';;
        *) return 1;;
    esac
}
lx_get() { printf 'manifest'; }
lx_source_catalogues() { printf 'qs A\ntx P\n'; }
lx_source_probe_time() {
    case "$1:$3" in
        qs:周杰伦) echo 100;;
        qs:枫) echo 5000;;
        tx:周杰伦) echo 5001;;
        tx:枫) echo F;;
        *) return 1;;
    esac
}
lx_source_test payload
'''
        self.assertEqual(self.run_music_fixture(fixture, 'all-sources'),
                         '{"message":"LX06-CATALOG-1|/qs:A:100:5000/tx:P:5001:F|I"}')

    def test_luoxue_reads_literal_tables_and_lists_used_by_default_sources(self):
        fixture = r'''
lx_source_catalogues <<'END'
    availablePlatforms = ['wy', 'tx', 'kg', 'kw', 'mg', 'qs'];
END
lx_source_catalogues <<'END'
const KW_API = "https://oiapi.net/api/Kuwo";
const registeredSources = {
    kw: {
        name: '酷我',
        actions: ['musicUrl', 'search']
    },
    mg: {name:'咪咕',actions:['musicUrl']}
}
END
'''
        self.assertEqual(self.run_music_fixture(fixture, 'default-forms'),
                         'wy P\ntx P\nkg P\nkw P\nmg P\nqs P\nkw S\nmg P')

    def test_qishui_reuses_detail_only_for_the_same_active_request_track(self):
        fixture = r'''
get() {
    case "$1:$2" in
        'saved:@.video_list[*]') echo cached;;
        'fresh:@.video_list[*]') echo resolved;;
        'cached:@.main_url') echo 'https://a.douyinvod.com/cached';;
        'resolved:@.main_url') echo 'https://a.douyinvod.com/resolved';;
        *) return 1;;
    esac
}
lx_qishui_verified_media() { echo fresh; }
music_trace() { :; }
public_request=ticket
lx_initial_key='202:track:200000'
lx_initial_media=saved
lx_qishui_audio 202 200000 track
lx_qishui_audio 303 200000 track
public_request=
lx_qishui_audio 202 200000 track
'''
        self.assertEqual(self.run_music_fixture(fixture, 'reuse'),
                         'https://a.douyinvod.com/cached\n'
                         'https://a.douyinvod.com/resolved\n'
                         'https://a.douyinvod.com/resolved')

    def test_open_listening_uses_the_mixed_catalog(self):
        output = self.run_music_fixture(r'''
scope=random
music_trace() { :; }
public_network() { "$@"; }
bili_catalog() { exit 42; }
bili_mixed_catalog() { printf '%s\n' second third first; }
public_search_pick
''', 'random')
        self.assertEqual(output, 'second\nthird\nfirst')

    def test_douyin_synonym_uses_another_music_query_when_catalog_is_empty(self):
        output = self.run_music_fixture(r'''
music_scope 抖音热曲
bili_search() {
    case "$1:$2:$3" in
        'chart:抖音热门歌曲 原版 MV:抖音热歌') return 0;;
        'chart:抖音热歌 官方MV:抖音热歌') echo verified-topic;;
        *) exit 2;;
    esac
}
bili_catalog
''', 'chart')
        self.assertEqual(output, 'verified-topic')

    def test_search_outcomes_do_not_conflate_empty_and_unconfirmed(self):
        fixture = r'''
state_dir=$1
condition=$2
bili_account_ready() { [ "$condition" != logged-out ]; }
public_request_begin() { public_request=request; }
public_wait_pending() { [ "$condition" != pending ]; }
public_snapshot() { :; }
public_guard_replacement() { :; }
flock() { :; }
public_network() { "$@"; }
bili_catalog() {
    case "$condition" in
        provider-error) return 6;;
        cancelled) return 5;;
        no-match) return 0;;
    esac
    printf 'bilibili:id\t200000\t哔哩哔哩\tSong\tArtist\tfull\tdigest\n'
}
public_lock_refill() { :; }
public_request_current() { [ "$1:$condition" != request:stale ]; }
begin_public_playlist() {
    [ "$(printf '%s\n' "$1" | cut -f1,6)" = "bilibili:id${tab}full" ] || exit 20
    printf 'submitted '
    case "$condition" in
        cannot-fetch) return 1;;
        unconfirmed) return 2;;
        low-memory) return 3;;
        replaced) return 5;;
    esac
}
rc=0
play_from_sources || rc=$?
printf '%s\n' "$rc"
'''
        for condition, expected in (
            ('logged-out', '7'), ('pending', '4'), ('provider-error', '5'),
            ('cancelled', '9'), ('stale', '9'), ('no-match', '1'),
            ('cannot-fetch', 'submitted 8'), ('unconfirmed', 'submitted 4'),
            ('low-memory', 'submitted 3'), ('replaced', 'submitted 9'),
            ('success', 'submitted 0'),
        ):
            with self.subTest(condition=condition):
                self.assertEqual(self.run_music_fixture(fixture, condition), expected)

    def test_exact_artist_reselect_skips_unplayable_source_and_tries_new_copies(self):
        result = self.run_music_fixture(r'''
state_dir=$1
scope=song
artist=张学友
bili_account_ready() { :; }
public_request_begin() { public_request=ticket; }
public_request_current() { [ "${1:-}" = ticket ]; }
public_wait_pending() { :; }
public_snapshot() { :; }
public_guard_replacement() { :; }
public_lock_refill() { :; }
flock() { :; }
public_network() { "$@"; }
row() { printf 'bilibili:%s\t280000\t哔哩哔哩\t一路上有你\t张学友\tfull\tdigest\n' "$1"; }
bili_catalog() { row old; }
bili_search() {
    case "$1|$2|$3|$4" in
        'song|张学友 一路上有你|一路上有你|张学友') row old;;
        'song|张学友 一路上有你 原版|一路上有你|张学友') row old; row fresh; row fresh;;
        *) return 5;;
    esac
}
begin_public_playlist() {
    case "$(printf '%s\n' "$1" | cut -f1)" in
        bilibili:old) return 1;;
        bilibili:fresh) echo played;;
        *) exit 20;;
    esac
}
play_from_sources
''', 'source-retry')
        self.assertEqual(result, 'played')

    def test_memory_refusal_reclaims_only_staged_audio(self):
        fixture = r'''
state_dir=$1
condition=$2
exec 9>"$state_dir/control.lock"
flock -n 9
printf 'a\n' >"$state_dir/public-slot"
printf 'current audio' >"$state_dir/public-a.m4a"
public_request=request
public_request_current() { [ "${1:-}" = request ]; }
awk() {
    if [ "$#" -ge 2 ] && [ "$2" = /proc/meminfo ]; then
        printf '%s\n' "$condition"
    else
        command awk "$@"
    fi
}
df() { printf '%s\n' 'Filesystem 1024-blocks Used Available Capacity Mounted on' 'fixture 100000 1000 99000 1% /tmp'; }
bili_fetch_audio() {
    [ "$1:$2:$4" = 'id:150000:946176' ] || return 20
    touch "$state_dir/fetch-attempt"
    printf 'partial audio' >"$3"
    return 3
}
row=$(printf 'bilibili:id\t150000\t哔哩哔哩\tSong\tArtist\tfull\tdigest')
rc=0
begin_public_playlist "$row" || rc=$?
[ "$rc" = 3 ]
[ "$(cat "$state_dir/public-slot")" = a ]
[ "$(cat "$state_dir/public-a.m4a")" = 'current audio' ]
[ ! -e "$state_dir/public-b.m4a" ]
set -- "$state_dir"/refill.*
[ ! -e "$1" ]
if [ -e "$state_dir/fetch-attempt" ]; then printf 'attempted\n'; fi
'''
        for condition, expected in (('32000 512', ''), ('25500 2048', 'attempted')):
            with self.subTest(condition=condition):
                self.assertEqual(self.run_music_fixture(fixture, condition), expected)

    def test_search_starts_while_old_player_status_is_blocked(self):
        fixture = r'''
state_dir=$1
exec 9>"$state_dir/control.lock"
flock -n 9
bili_account_ready() { :; }
public_wait_pending() { :; }
public_snapshot() {
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
        if [ -e "$state_dir/search-started" ]; then
            return 0
        fi
        sleep 0.05
    done
    return 1
}
public_guard_replacement() { :; }
bili_catalog() {
    touch "$state_dir/search-started"
    printf 'bilibili:id\t200000\t哔哩哔哩\tSong\tArtist\tfull\tdigest\n'
}
begin_public_playlist() {
    [ "$deferred_guard" = 0 ] &&
        [ "${1%%"$tab"*}" = bilibili:id ] || return 4
    printf 'submitted\n'
}
play_from_sources
set -- "$state_dir"/pick.*
[ ! -e "$1" ]
'''
        self.assertEqual(self.run_music_fixture(fixture, ''), 'submitted')

    def test_managed_playlist_remains_during_replacement_search(self):
        fixture = r'''
state_dir=$1
exec 9>"$state_dir/control.lock"
flock -n 9
printf 'previous-receipt a 1 old-file\n' >"$state_dir/current"
printf 'previous track\n' >"$state_dir/public-queue"
bili_account_ready() { :; }
public_wait_pending() { :; }
public_snapshot() { touch "$state_dir/player-touched"; return 1; }
bili_catalog() {
    [ "$(cat "$state_dir/public-queue")" = 'previous track' ] || return 1
    printf 'bilibili:id\t200000\t哔哩哔哩\tSong\tArtist\tfull\tdigest\n'
}
begin_public_playlist() {
    [ "$deferred_guard:$deferred_receipt" = '1:previous-receipt' ] &&
        [ ! -e "$state_dir/player-touched" ] || return 4
    printf 'prepared\n'
}
play_from_sources
'''
        self.assertEqual(self.run_music_fixture(fixture, ''), 'prepared')

    def test_download_budget_outcome_is_distinct_from_network_failure(self):
        fixture = r'''
state_dir=$1
bili_cdn_url() { :; }
public_network_allowed() { :; }
uptime_seconds() { printf '10\n'; }
curl_result=$2
curl() { return "$curl_result"; }
rc=0
bili_download_audio BV0000000000 "$state_dir/audio" 2000000 'https://fixture.invalid/music' 15 || rc=$?
printf '%s\n' "$rc"
'''
        self.assertEqual(self.run_music_fixture(fixture, '63'), '3')
        self.assertEqual(self.run_music_fixture(fixture, '28'), '1')

    def test_late_confirmation_requires_matching_receipt_and_progress(self):
        fixture = r'''
state_dir=$1
condition=$2
exec 9>"$state_dir/control.lock"
printf 'b\n' >"$state_dir/pending-slot"
printf 'request-b\n' >"$state_dir/pending-id"
printf '0\n' >"$state_dir/ticks"
printf 'test audio' >"$state_dir/public-b.m4a"
printf 'other audio' >"$state_dir/public-a.m4a"
case "$condition" in
    wrong-slot) exec 8<"$state_dir/public-a.m4a";;
    alias) ln "$state_dir/public-b.m4a" "$state_dir/alias"; exec 8<"$state_dir/alias";;
    replaced) exec 8<"$state_dir/public-b.m4a"; rm "$state_dir/public-b.m4a"; printf 'test audio' >"$state_dir/public-b.m4a";;
    no-file) :;;
    *) exec 8<"$state_dir/public-b.m4a";;
esac
pidof() { [ "$1" = mediaplayer ] && printf '%s\n' "$$"; }
uptime_seconds() { cat "$state_dir/ticks"; }
uptime_millis() { printf '15000\n'; }
sleep() { printf '%s\n' "$(( $(cat "$state_dir/ticks") + 1 ))" >"$state_dir/ticks"; }
status() { printf '{}\n'; }
player_fields() {
    play_status=1 play_type=3 play_id= play_duration=269760 play_position=$((300 * $(uptime_seconds)))
    case "$condition" in
        stalled) play_position=300;;
        unstable-duration) play_duration=$((269760 + $(uptime_seconds)));;
        wrong-stream) play_id=123;;
    esac
}
row=$(printf 'bilibili:id\t273000\t哔哩哔哩\tSong\tArtist\tfull\t0')
request=request-b
[ "$condition" != stale ] || request=request-a
rc=0
public_wait_late b "$row" "$request" 3 || rc=$?
if [ "$rc" = 0 ]; then
    printf '%s\n' "$public_submission:$public_started_at:$play_position"
else
    printf '%s\n' "$rc"
fi
'''
        for condition, expected in (('advancing', 'request-b:15000:600'), ('stalled', '1'),
                                    ('stale', '1'), ('wrong-stream', '1'),
                                    ('wrong-slot', '1'), ('alias', '1'), ('replaced', '1'),
                                    ('no-file', '1'), ('unstable-duration', '1')):
            with self.subTest(condition=condition):
                self.assertEqual(self.run_music_fixture(fixture, condition), expected)

    def test_reclaims_music_cache_only_for_known_stock_track(self):
        harness = r'''
state_dir=$1
touch "$state_dir/public-a.m4a" "$state_dir/public-b.m4a" "$state_dir/current" "$state_dir/prepared.m4a"
status() { printf 'fixture\n'; }
player_fields() { play_status=1; play_type=3; play_id=$fixture_id; }
fixture_id=
if public_reclaim_native_cache; then exit 9; fi
test -f "$state_dir/public-a.m4a"
test -f "$state_dir/public-b.m4a"
fixture_id=123
public_player_holds_slot() { [ "$1" = a ]; }
if public_reclaim_native_cache; then exit 10; fi
test -f "$state_dir/public-a.m4a"
public_player_holds_slot() { return 1; }
public_reclaim_native_cache
test ! -e "$state_dir/public-a.m4a"
test ! -e "$state_dir/public-b.m4a"
test ! -e "$state_dir/current"
test ! -e "$state_dir/prepared.m4a"
'''
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('-e', '\n'.join((FUNCTIONS, harness)), temp, capture_output=True, text=True, timeout=3)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_cache_reclaim_requires_two_idle_snapshots(self):
        harness = r'''
state_dir=$1
printf 'a\n' >"$state_dir/public-slot"
touch "$state_dir/public-a.m4a" "$state_dir/public-b.m4a"
sleep() { :; }
status() {
    current=$(head -n 1 "$state_dir/status")
    tail -n +2 "$state_dir/status" >"$state_dir/next-status"
    mv "$state_dir/next-status" "$state_dir/status"
    [ "$current" != fail ] && printf '%s\n' "$current"
}
player_fields() {
    play_status=$1 play_type=3 play_id= play_position=0 play_duration=8100
    [ -n "$play_status" ]
}
public_reclaim_stopped_cache a
'''
        for statuses, reclaimed in (('3\n3\n', True), ('3\n2\n', False),
                                    ('3\n1\n', False), ('3\nfail\n', False)):
            with self.subTest(statuses=statuses), tempfile.TemporaryDirectory() as temp:
                state = Path(temp)
                (state / 'status').write_text(statuses)
                result = run_shell('-e', '\n'.join((FUNCTIONS, harness)), temp, capture_output=True, text=True, timeout=5)
                self.assertEqual(result.returncode, 0, result.stderr)
                for name in ('public-a.m4a', 'public-b.m4a', 'public-slot'):
                    self.assertEqual((state / name).exists(), not reclaimed, name)

    def test_music_follower_releases_the_ring_when_stock_reports_stopped(self):
        harness = r'''
state_dir=$1
: >"$state_dir/last-batch"
sleep() { :; }
status() { printf '{}\n'; }
player_fields() { play_status=3; play_type=; }
music_stock_light() { printf '%s\n' "$1"; }
music_follow_player
'''
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('--', '\n'.join((FUNCTIONS, harness)), temp,
                                    capture_output=True, text=True, timeout=3)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, 'off\n')

    def test_wakeup_stop_tts_preserves_an_owned_music_stream_when_status_times_out(self):
        source = WAKEUP.read_text(encoding='utf8').split('\nis_wifi_ready()', 1)[0]
        source = source.replace('/tmp/lx06-music-duck/levels', '$gain_fixture/levels')
        source = source.replace('exec ubus -t 1 call mediaplayer player_play_operation',
                                'ubus -t 1 call mediaplayer player_play_operation')
        harness = r'''
gain_fixture=$2
playing=$3
logger() { :; }
ubus() {
    if [ "$5" = player_get_play_status ]; then
        [ "$playing" != timeout ] || return 1
        printf '%s\n' "$playing"
    elif [ "$5" = player_play_operation ]; then
        printf 'tts stop\n'
    fi
}
jsonfilter() {
    IFS= read -r state || [ -n "$state" ] || return 1
    case "$2" in
        '@.info') printf '%s\n' "$state";;
        'state=@.status')
            case "$state" in
                1) printf "export state=1; export track='track'; \n";;
                direct) printf 'export state=1; export kind=3; export length=180000; \n';;
                tts) printf 'export state=1; export kind=1; \n';;
                *) printf 'export state=%s; \n' "$state";;
            esac;;
    esac
}
'''
        for state, have_gain, expected in (
            ('timeout', True, ''),
            ('timeout', False, 'tts stop\n'),
            ('1', False, ''),
            ('direct', False, ''),
            ('tts', False, 'tts stop\n'),
            ('3', True, 'tts stop\n'),
        ):
            with self.subTest(state=state, have_gain=have_gain), tempfile.TemporaryDirectory() as temp:
                if have_gain:
                    (Path(temp) / 'levels').touch()
                result = run_shell('--', '\n'.join((harness, source)), '--lx06-stop-tts', temp, state,
                                        capture_output=True, text=True, timeout=3)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout, expected)

    def test_player_snapshot_keeps_optional_fields_separate_and_preserves_long_ids(self):
        harness = r'''
jsonfilter() {
    printf '%s\n' "export state=1; export id='1674539857569927873'; export kind=3; export length=270792; "
    return 1
}
player_fields '{}'
[ "$play_status" = 1 ]
[ "$play_type" = 3 ]
[ "$play_id" = 1674539857569927873 ]
[ "$play_duration" = 270792 ]
[ -z "$play_position" ]
jsonfilter() { printf '%s\n' "export state=2; export pos='invalid'; "; }
player_fields '{}'
[ "$play_status" = 2 ]
[ -z "$play_id$play_duration$play_position$play_type" ]
jsonfilter() { printf '%s\n' 'export pos=7500; export length=8100; '; return 1; }
! player_fields '{}'
'''
        result = run_shell('--', '\n'.join((FUNCTIONS, harness)),
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_end_projection_requires_a_fresh_transition_after_the_previous_track(self):
        harness = r'''
play_status=3 play_type=3
public_track_ended 8100 4600 3500
if public_track_ended 8100 4600 50; then exit 2; fi
if public_track_ended 8100 4600 6001; then exit 3; fi
if public_track_ended 8100 8101 3500; then exit 4; fi
play_status=1 play_position=8100 play_duration=8100 play_id=
if public_track_ended 8100 8100 3500; then exit 5; fi
'''
        result = run_shell('-e', '\n'.join((FUNCTIONS, harness)),
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_bilibili_pinned_eof_is_distinct_from_buffering(self):
        harness = r'''
public_pinned_eof 哔哩哔哩 233770 233770 233770 2000 || exit 1
if public_pinned_eof 哔哩哔哩 233770 233770 233650 3000; then exit 2; fi
if public_pinned_eof 哔哩哔哩 233770 230000 230000 3000; then exit 3; fi
if public_pinned_eof 哔哩哔哩 233770 233770 233770 1999; then exit 4; fi
if public_pinned_eof 酷狗音乐 233770 233770 233770 3000; then exit 5; fi
'''
        result = run_shell('--', '\n'.join((FUNCTIONS, harness)),
                                capture_output=True, text=True, timeout=3)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_mode_switch_and_cancel_keep_the_same_queue(self):
        fixture = r'''
state_dir=$1
printf 'a\n' >"$state_dir/public-slot"
printf 'queue\n' >"$state_dir/public-queue"
printf 'receipt a 1 file\n' >"$state_dir/current"
printf 'music\n' >"$state_dir/public-a.m4a"
test "$(public_mode_word 单曲循环)" = single
test "$(public_mode_word 按顺序播放)" = ordered
test "$(public_mode_word 随机播放)" = shuffle
test "$(public_mode_word 取消单曲循环)" = cancel
! public_mode_word '播放单曲循环这首歌'
public_set_mode shuffle
public_set_mode single
public_set_mode single
public_read_mode
test "$queue_mode:$queue_resume" = single:shuffle
test "$(public_next_index "$queue_mode" 3 4)" = 3
public_set_mode cancel
public_read_mode
test "$queue_mode" = shuffle
for current in 1 2 3 4; do
    next=$(public_next_index "$queue_mode" "$current" 4)
    test "$next" -ne "$current"
    test "$next" -ge 1 && test "$next" -le 4
done
public_set_mode ordered
public_read_mode
test "$(public_next_index "$queue_mode" 3 4)" = 4
test "$(public_next_index "$queue_mode" 4 4)" = 1
'''
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('-e', '\n'.join((FUNCTIONS, fixture)), temp, capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_music_lights_rearm_after_a_blank_effect_and_leave_dialogue_in_control(self):
        source = FUNCTIONS.replace('/tmp/lx06-dialog-led', '$fixture/lease')
        source = source.replace('/tmp/lx06-music-duck', '$fixture/duck')
        source = source.replace('/tmp/silent.flag', '$fixture/silent')
        harness = r'''
fixture=$1
state_dir=$fixture
player() { printf '%s\n' "$preference"; }
jsonfilter() { cat; }
get() { printf '%s' "$effects"; }
ubus() {
    case "$4:$5" in
        led:status) printf '{}\n';;
        led:show|led:shut) printf '%s %s\n' "$5" "$6" >>"$fixture/commands";;
    esac
}
effects=
preference=1
music_stock_light 3100
[ "$(cat "$fixture/commands")" = 'show {"L":14}' ]
[ -f "$fixture/ring-present" ]
effects=14
music_stock_light 3200
[ "$(wc -l <"$fixture/commands")" -eq 1 ]
mkdir "$fixture/duck"
: >"$fixture/duck/levels"
effects=
music_stock_light 3300
rm "$fixture/duck/levels"
effects=1
music_stock_light 3400
effects=
printf '1\n' >"$fixture/silent"
music_stock_light 3700
rm "$fixture/silent"
preference=0
music_stock_light 4000
[ "$(wc -l <"$fixture/commands")" -eq 1 ]
preference=1
effects=14
music_stock_light 4300
music_stock_light off
[ "$(tail -n 1 "$fixture/commands")" = 'shut {"L":14}' ]
[ ! -e "$fixture/ring-present" ]
'''
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('--', '\n'.join((source, harness)), temp,
                                    capture_output=True, text=True, timeout=5)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_stock_music_duck_keeps_reply_gain_and_respects_managed_sessions(self):
        source = WAKEUP.read_text(encoding='utf8').split('\ncase "$1" in\n    --lx06-music-announce|', 1)[0]
        source = source.replace('/tmp/lx06-music-duck', '$fixture')
        harness = r'''
music_mixer_levels() {
    case "$1" in notifyvol) printf '205 200\n';; mysoftvol) cat "$fixture/media";; esac
}
amixer() {
    [ "$1" = cset ] && [ "$2" = name=mysoftvol ] || return 1
    printf '%s %s\n' "${3%,*}" "${3#*,}" >"$fixture/media"
}
printf '40 40\n' >"$fixture/media"
music_stock_gain active
[ "$(cat "$fixture/media")" = '157 152' ]
printf '205 200\n' >"$fixture/media"
music_stock_gain active
[ "$(cat "$fixture/media")" = '157 152' ]
music_stock_gain release
[ "$(cat "$fixture/media")" = '205 200' ]
[ ! -e "$fixture/stock-levels" ]
printf '140 135\n' >"$fixture/media"
: >"$fixture/levels"
music_stock_gain active
[ "$(cat "$fixture/media")" = '140 135' ]
[ ! -e "$fixture/stock-levels" ]
'''
        with tempfile.TemporaryDirectory() as temp:
            result = run_shell('-e', '\n'.join((source, harness)), '--lx06-music-stock', env={'fixture': temp},
                                    capture_output=True, text=True, timeout=5)
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == '__main__':
    unittest.main()
