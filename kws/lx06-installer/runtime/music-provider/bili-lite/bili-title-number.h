/* Normalize a number and its known title unit, such as 17岁, 1001夜 or 9万字. */
static const char *const hanzi_digits[] = {"零", "一", "二", "三", "四", "五", "六", "七", "八", "九"};

enum { NUMBER_TITLE_CAP = 161 };

static int number_title(const char *title, char result[NUMBER_TITLE_CAP]) {
    static const char *const suffixes[][2] = {
        {"岁", "岁"}, {"歲", "岁"}, {"夜", "夜"}, {"天", "天"}, {"年", "年"},
        {"日", "日"}, {"月", "月"}, {"秒", "秒"}, {"号", "号"}, {"號", "号"},
    };
    size_t length = strlen(title);
    if (length < 4 || length >= NUMBER_TITLE_CAP) return 0;
    const char *suffix = NULL, *remainder = "";
    const char *end = strstr(title, "万字");
    if (!end) end = strstr(title, "萬字");
    if (end) {
        suffix = "万";
        remainder = end + 3;
    } else {
        if (length > 30) return 0;
        end = title + length - 3;
        for (size_t i = 0; i < sizeof(suffixes) / sizeof(suffixes[0]); ++i) {
            if (!strcmp(end, suffixes[i][0])) {
                suffix = suffixes[i][1];
                break;
            }
        }
    }
    if (!suffix || end == title) return 0;
    const unsigned char *p = (const unsigned char *)title;
    unsigned value = 0, count = 0;
    while ((const char *)p < end) {
        unsigned digit;
        if (*p >= '0' && *p <= '9') digit = *p++ - '0';
        else if (end - (const char *)p >= 3 && p[0] == 0xef && p[1] == 0xbc &&
                 p[2] >= 0x90 && p[2] <= 0x99) { digit = p[2] - 0x90; p += 3; }
        else break;
        if ((!count && !digit) || ++count > 4) return 0;
        value = value * 10 + digit;
    }
    char *out = result;
    if ((const char *)p == end) {
        static const char *const units[] = {"千", "百", "十", ""};
        int zero = 0;
        unsigned step = 1000;
        for (unsigned i = 0; i < 4; ++i, step /= 10) {
            unsigned digit = value / step;
            value %= step;
            if (!digit) {
                if (out != result && value) zero = 1;
                continue;
            }
            if (zero) { memcpy(out, hanzi_digits[0], 3); out += 3; zero = 0; }
            if (!(i == 2 && out == result && digit == 1)) {
                memcpy(out, hanzi_digits[digit], 3);
                out += 3;
            }
            if (*units[i]) { memcpy(out, units[i], 3); out += 3; }
        }
    } else {
        size_t prefix = (size_t)(end - title);
        if (count || prefix % 3) return 0;
        /* A written number only needs the unit's script variant folded. */
        for (const char *ch = title; ch < end; ch += 3) {
            size_t i = 0;
            while (i < 10 && memcmp(ch, hanzi_digits[i], 3)) ++i;
            if (i == 10 && memcmp(ch, "十", 3) && memcmp(ch, "百", 3) && memcmp(ch, "千", 3)) return 0;
        }
        memcpy(out, title, prefix);
        out += prefix;
    }
    size_t tail = strlen(remainder);
    if ((size_t)(out - result) + 3 + tail >= NUMBER_TITLE_CAP) return 0;
    memcpy(out, suffix, 3);
    memcpy(out + 3, remainder, tail + 1);
    return 1;
}

static int equivalent_title(const char *left, const char *right) {
    char a[NUMBER_TITLE_CAP], b[NUMBER_TITLE_CAP];
    return !strcmp(left, right) || (number_title(left, a) && number_title(right, b) && !strcmp(a, b));
}
