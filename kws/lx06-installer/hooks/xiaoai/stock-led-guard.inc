# LX06 dialogue light lease
# The managed session owns dialogue effects 1, 2, 3, 9, 11 and suspends the
# music pattern (14) while it holds the light lease.
case "$0:${1:-}" in
    *shut_led:1|*shut_led:2|*shut_led:3|*show_led:14|*shut_led:14)
        _lx06_led_dir=/tmp/lx06-dialog-led
        if [ -x /usr/bin/flock ]; then
            (umask 077; mkdir "$_lx06_led_dir") 2>/dev/null || :
            if [ -d "$_lx06_led_dir" ] && [ ! -L "$_lx06_led_dir" ] &&
               [ -O "$_lx06_led_dir" ] && [ ! -L "$_lx06_led_dir/lease" ]; then
                umask 077
                exec 9>>"$_lx06_led_dir/lease"
                /usr/bin/flock -n -x 9 || exit 0
            fi
        fi
        ;;
    *show_led:1|*show_led:2|*show_led:3|*show_led:9|*shut_led:9|*show_led:11|*shut_led:11)
        _lx06_led_dir=/tmp/lx06-dialog-led
        if [ -x /usr/bin/flock ]; then
            (umask 077; mkdir "$_lx06_led_dir") 2>/dev/null || :
            if [ -d "$_lx06_led_dir" ] && [ ! -L "$_lx06_led_dir" ] &&
               [ -O "$_lx06_led_dir" ] && [ ! -L "$_lx06_led_dir/lease" ]; then
                umask 077
                exec 9>>"$_lx06_led_dir/lease"
                if ! /usr/bin/flock -n -x 9; then
                    [ -x /usr/lib/lx06/xiaoai/session-run ] &&
                        /usr/lib/lx06/xiaoai/session-run busy >/dev/null 2>&1 && exit 0
                fi
            fi
        fi
        ;;
esac
