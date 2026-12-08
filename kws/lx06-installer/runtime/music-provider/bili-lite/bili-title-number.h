/* Normalize numbers across Arabic, lowercase Chinese, and uppercase Chinese. */
static const char *const hanzi_digits[] = {"零", "一", "二", "三", "四", "五", "六", "七", "八", "九"};
static const char *const upper_digits[] = {"零", "壹", "贰", "叁", "肆", "伍", "陆", "柒", "捌", "玖"};

enum { NUMBER_TITLE_CAP = 161 };

static int number_title(const char *title, char result[NUMBER_TITLE_CAP]) {
    static const char *const suffixes[][2] = {
        {"年以后", "年以后"}, {"年以後", "年以后"},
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
        for (size_t i = 0; i < sizeof(suffixes) / sizeof(suffixes[0]); ++i) {
            size_t suffix_length = strlen(suffixes[i][0]);
            if (length > suffix_length && !strcmp(title + length - suffix_length, suffixes[i][0])) {
                end = title + length - suffix_length;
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
    size_t suffix_length = strlen(suffix);
    if ((size_t)(out - result) + suffix_length + tail >= NUMBER_TITLE_CAP) return 0;
    memcpy(out, suffix, suffix_length);
    memcpy(out + suffix_length, remainder, tail + 1);
    return 1;
}

/* Classify one UTF-8 token inside a number span.
 * Returns byte length (1 or 3) if numeric, 0 otherwise.
 * *val: 0..9 for digits, 10/100/1000/10000 for units. *is_unit: 1 for units. */
static size_t num_token(const char *p, unsigned *val, int *is_unit, int *is_cn) {
    unsigned char c = (unsigned char)p[0];
    if (c >= '0' && c <= '9') { *val = (unsigned)(c - '0'); *is_unit = 0; *is_cn = 0; return 1; }
    if (!p[0] || !p[1] || !p[2]) return 0;
    if (c == 0xef && (unsigned char)p[1] == 0xbc && (unsigned char)p[2] >= 0x90 && (unsigned char)p[2] <= 0x99) {
        *val = (unsigned)((unsigned char)p[2] - 0x90); *is_unit = 0; *is_cn = 0; return 3;
    }
    if (!memcmp(p, "〇", 3) || !memcmp(p, "零", 3)) { *val = 0; *is_unit = 0; *is_cn = 1; return 3; }
    for (unsigned d = 1; d < 10; ++d) {
        if (!memcmp(p, hanzi_digits[d], 3) || !memcmp(p, upper_digits[d], 3)) {
            *val = d; *is_unit = 0; *is_cn = 1; return 3;
        }
    }
    if (!memcmp(p, "貳", 3)) { *val = 2; *is_unit = 0; *is_cn = 1; return 3; }
    if (!memcmp(p, "參", 3)) { *val = 3; *is_unit = 0; *is_cn = 1; return 3; }
    if (!memcmp(p, "陸", 3)) { *val = 6; *is_unit = 0; *is_cn = 1; return 3; }
    if (!memcmp(p, "十", 3) || !memcmp(p, "拾", 3)) { *val = 10; *is_unit = 1; *is_cn = 1; return 3; }
    if (!memcmp(p, "百", 3) || !memcmp(p, "佰", 3)) { *val = 100; *is_unit = 1; *is_cn = 1; return 3; }
    if (!memcmp(p, "千", 3) || !memcmp(p, "仟", 3)) { *val = 1000; *is_unit = 1; *is_cn = 1; return 3; }
    if (!memcmp(p, "万", 3) || !memcmp(p, "萬", 3)) { *val = 10000; *is_unit = 1; *is_cn = 1; return 3; }
    return 0;
}

static int parse_number_span(const char *start, const char *end, unsigned *out_value, int *had_unit, int *digit_count) {
    unsigned total = 0, section = 0, cur = 0;
    int has_cur = 0, any_unit = 0, any_cn = 0, any_ascii = 0, count = 0;
    const char *p = start;
    while (p < end) {
        unsigned v = 0; int u = 0, cn = 0;
        size_t len = num_token(p, &v, &u, &cn);
        if (!len || p + len > end) return 0;
        if (cn) any_cn = 1; else any_ascii = 1;
        if (u) any_unit = 1;
        count++;
        p += len;
    }
    if (!count || count > 8 || (any_cn && any_ascii)) return 0;
    p = start;
    if (!any_unit) {
        unsigned val = 0;
        while (p < end) {
            unsigned v = 0; int u = 0, cn = 0;
            size_t len = num_token(p, &v, &u, &cn);
            if (val > 9999999U) return 0;
            val = val * 10U + v;
            p += len;
        }
        *out_value = val;
        if (had_unit) *had_unit = 0;
        if (digit_count) *digit_count = count;
        return 1;
    }
    while (p < end) {
        unsigned v = 0; int u = 0, cn = 0;
        size_t len = num_token(p, &v, &u, &cn);
        if (!u) {
            cur = v; has_cur = 1;
        } else if (v == 10000U) {
            section += has_cur ? cur : 0U;
            if (!section) section = 1U;
            if (total > 9999U || section > 9999U) return 0;
            total += section * 10000U;
            section = 0; cur = 0; has_cur = 0;
        } else {
            unsigned factor = has_cur ? cur : 1U;
            if (section > 99999U || factor > 9U) return 0;
            section += factor * v;
            cur = 0; has_cur = 0;
        }
        p += len;
    }
    total += section + (has_cur ? cur : 0U);
    if (!total) return 0;
    *out_value = total;
    if (had_unit) *had_unit = 1;
    if (digit_count) *digit_count = count;
    return 1;
}

static int canonicalize_numbers(const char *src, char dst[NUMBER_TITLE_CAP]) {
    const char *p = src;
    char *out = dst;
    char *limit = dst + NUMBER_TITLE_CAP - 1;
    int changed = 0;
    while (*p) {
        unsigned v = 0; int u = 0, cn = 0;
        size_t len = num_token(p, &v, &u, &cn);
        if (len) {
            const char *span_start = p;
            while (*p) {
                size_t step = num_token(p, &v, &u, &cn);
                if (!step) break;
                p += step;
            }
            unsigned value = 0;
            if (parse_number_span(span_start, p, &value, NULL, NULL)) {
                char buf[16];
                int n = snprintf(buf, sizeof(buf), "%u", value);
                if (n <= 0 || out + n >= limit) return 0;
                memcpy(out, buf, (size_t)n);
                out += n;
                changed = 1;
                continue;
            }
            if (out + (size_t)(p - span_start) >= limit) return 0;
            memcpy(out, span_start, (size_t)(p - span_start));
            out += (size_t)(p - span_start);
            continue;
        }
        /* Fold common traditional characters adjacent to numbers. */
        if (!strncmp(p, "歲", 3)) { if (out + 3 >= limit) return 0; memcpy(out, "岁", 3); out += 3; p += 3; changed = 1; continue; }
        if (!strncmp(p, "後", 3)) { if (out + 3 >= limit) return 0; memcpy(out, "后", 3); out += 3; p += 3; changed = 1; continue; }
        if (!strncmp(p, "號", 3)) { if (out + 3 >= limit) return 0; memcpy(out, "号", 3); out += 3; p += 3; changed = 1; continue; }
        if (out + 1 >= limit) return 0;
        *out++ = *p++;
    }
    *out = 0;
    return changed;
}

static int format_cn_number(unsigned value, int uppercase, int digit_by_digit, char out[64]) {
    const char *const *digits = uppercase ? upper_digits : hanzi_digits;
    const char *const units_lo[] = {"", "十", "百", "千"};
    const char *const units_hi[] = {"", "拾", "佰", "仟"};
    const char *const *units = uppercase ? units_hi : units_lo;
    char *dst = out;
    if (digit_by_digit) {
        char buf[16];
        int n = snprintf(buf, sizeof(buf), "%u", value);
        if (n <= 0 || (size_t)n * 3 >= 64) return 0;
        for (int i = 0; i < n; ++i) {
            memcpy(dst, digits[buf[i] - '0'], 3);
            dst += 3;
        }
        *dst = 0;
        return 1;
    }
    if (!value || value > 99999U) return 0;
    if (value >= 10000U) {
        unsigned wan = value / 10000U, rem = value % 10000U;
        if (wan > 9U) return 0;
        memcpy(dst, digits[wan], 3); dst += 3;
        memcpy(dst, uppercase ? "萬" : "万", 3); dst += 3;
        if (!rem) { *dst = 0; return 1; }
        if (rem < 1000U) { memcpy(dst, digits[0], 3); dst += 3; }
        value = rem;
    }
    unsigned step = 1000U;
    int zero = 0;
    for (int i = 3; i >= 0; --i, step /= 10U) {
        unsigned d = value / step;
        value %= step;
        if (!d) {
            if (dst != out && value) zero = 1;
            continue;
        }
        if (zero) { memcpy(dst, digits[0], 3); dst += 3; zero = 0; }
        if (!(i == 1 && dst == out && d == 1)) {
            memcpy(dst, digits[d], 3); dst += 3;
        }
        if (*units[i]) { memcpy(dst, units[i], 3); dst += 3; }
    }
    *dst = 0;
    return dst != out;
}

static void add_variant(char list[5][NUMBER_TITLE_CAP], int *count, const char *cand) {
    if (!cand || !*cand || strlen(cand) >= NUMBER_TITLE_CAP || *count >= 5) return;
    for (int i = 0; i < *count; ++i) if (!strcmp(list[i], cand)) return;
    strcpy(list[(*count)++], cand);
}

static int number_variants(const char *title, char list[5][NUMBER_TITLE_CAP]) {
    int count = 0;
    add_variant(list, &count, title);
    const char *p = title, *span_start = NULL, *span_end = NULL;
    while (*p) {
        unsigned v = 0; int u = 0, cn = 0;
        if (num_token(p, &v, &u, &cn)) {
            span_start = p;
            while (*p && num_token(p, &v, &u, &cn)) p += num_token(p, &v, &u, &cn);
            span_end = p;
            break;
        }
        p++;
    }
    if (!span_start) return count;
    unsigned value = 0; int had_unit = 0, dcount = 0;
    if (!parse_number_span(span_start, span_end, &value, &had_unit, &dcount) || value == 0) return count;
    size_t pre_len = (size_t)(span_start - title);
    const char *post = span_end;
    int year_style = (!had_unit && value >= 1900U && value <= 2099U && !*post) ||
                     (!had_unit && dcount == 4 && value >= 1900U && value <= 2099U);
    char buf[NUMBER_TITLE_CAP], cn_lo[64], cn_hi[64];
    /* 1. Arabic form */
    if (snprintf(buf, sizeof(buf), "%.*s%u%s", (int)pre_len, title, value, post) < NUMBER_TITLE_CAP)
        add_variant(list, &count, buf);
    /* 2. Lowercase Chinese form */
    if (format_cn_number(value, 0, year_style, cn_lo) &&
        snprintf(buf, sizeof(buf), "%.*s%s%s", (int)pre_len, title, cn_lo, post) < NUMBER_TITLE_CAP)
        add_variant(list, &count, buf);
    /* 3. Uppercase Chinese form */
    if (format_cn_number(value, 1, year_style, cn_hi) &&
        snprintf(buf, sizeof(buf), "%.*s%s%s", (int)pre_len, title, cn_hi, post) < NUMBER_TITLE_CAP)
        add_variant(list, &count, buf);
    /* 4. Bare uppercase numeral when suffix is 岁/歲 (e.g. 十七岁 -> 拾柒) */
    if (!pre_len && (!strcmp(post, "岁") || !strcmp(post, "歲")) &&
        format_cn_number(value, 1, 0, cn_hi))
        add_variant(list, &count, cn_hi);
    return count;
}

static int equivalent_title(const char *left, const char *right) {
    char a[NUMBER_TITLE_CAP], b[NUMBER_TITLE_CAP];
    if (!strcmp(left, right)) return 1;
    if (number_title(left, a) && number_title(right, b) && !strcmp(a, b)) return 1;
    int ca = canonicalize_numbers(left, a), cb = canonicalize_numbers(right, b);
    if ((ca || cb) && !strcmp(ca ? a : left, cb ? b : right)) return 1;
    return 0;
}

static __attribute__((unused)) int arabic_title(const char *title, char result[NUMBER_TITLE_CAP]) {
    char normalized[NUMBER_TITLE_CAP], check[NUMBER_TITLE_CAP];
    if (!number_title(title, normalized)) return 0;
    const char *rest = normalized;
    unsigned value = 0, digit = 0;
    while (strlen(rest) >= 3) {
        unsigned i = 0;
        while (i < 10 && memcmp(rest, hanzi_digits[i], 3)) ++i;
        if (i < 10) digit = i;
        else {
            unsigned unit = !memcmp(rest, "千", 3) ? 1000 :
                            !memcmp(rest, "百", 3) ? 100 :
                            !memcmp(rest, "十", 3) ? 10 : 0;
            if (!unit) break;
            value += (digit ? digit : 1) * unit;
            digit = 0;
        }
        rest += 3;
    }
    int written = snprintf(result, NUMBER_TITLE_CAP, "%u%s", value + digit, rest);
    return written > 0 && written < NUMBER_TITLE_CAP &&
           number_title(result, check) && !strcmp(normalized, check);
}
