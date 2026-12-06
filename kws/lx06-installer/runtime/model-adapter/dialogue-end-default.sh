# Extend the effective list in memory. Keep the saved settings unchanged.
lx06_add_dialogue_end() {
    _lx06_end_words=$1
    if printf '%s\n' "$1" | sed 's/，/,/g;s/、/,/g' | tr ',;\r' '\n' |
        sed 's/^[[:blank:]]*//;s/[[:blank:]]*$//' | grep -Fxq '结束对话'; then
        return 0
    fi
    _lx06_end_words=${1:+$1,}结束对话
    if [ -n "${2:-}" ] && [ "$(printf %s "$_lx06_end_words" | wc -c)" -gt "$2" ]; then
        # Older cores reject oversized settings at startup. Keep the old list usable.
        _lx06_end_words=$1
    fi
}
