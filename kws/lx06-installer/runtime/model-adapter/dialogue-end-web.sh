# Apply the same end word to the password-free settings shown by Web88.
lx06_dialogue_end_web() (
    _lx06_key=$1 _lx06_values=$2
    _lx06_value=$(printf '%s' "$_lx06_values" | /usr/bin/lx06-model-tool get "$_lx06_key") || return 1
    lx06_add_dialogue_end "$_lx06_value" "$3"
    if [ "$_lx06_end_words" = "$_lx06_value" ]; then
        printf '%s\n' "$_lx06_values"
        return
    fi
    set +u
    . /usr/share/libubox/jshn.sh
    json_load "$_lx06_values" || return 1
    json_get_type _lx06_type "$_lx06_key" && [ "$_lx06_type" = string ] || return 1
    # Update the existing root field without appending its key a second time.
    _json_get_var _lx06_root JSON_CUR
    _json_set_var "${_lx06_root}_$_lx06_key" "$_lx06_end_words"
    json_dump
)
