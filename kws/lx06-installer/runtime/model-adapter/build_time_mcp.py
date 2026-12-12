#!/usr/bin/env python3
"""Build self-contained offline perpetual Chinese calendar & time MCP: time_mcp.sh
Features:
  - Astronomically verified 1900-2100 GB/T 33661-2017 Chinese lunar table + 24 solar terms
  - Current date/time, weekday, 12h period, traditional shichen
  - Relative dates, specific Gregorian dates, Lunar->Gregorian conversion, holidays & 24 solar terms
  - Authentic Western zodiac, stem-branch (年/月/日柱), 冲煞 (clash zodiac + Sha direction), 建除十二神 & 传统宜忌
  - 4 user-configurable Web88 switches: 农历时间, 节日, 星座与冲煞, 传统宜忌 (+ timezone)
  - Embedded ARM glibc<=2.25 binary (<15 KB gz), <10 ms local execution, 0 network dependency!
"""
import datetime, gzip, hashlib, json, math, os, pathlib, re, subprocess, sys, tempfile

T283 = pathlib.Path(__file__).resolve().parents[2]
OUT_DIR = T283 / "build/rc107-mcp"
OUT_SH = OUT_DIR / "time_mcp.sh"
sys.path.insert(0, str(T283 / "runtime/model-adapter"))
from mcp_channel_words import add_channel_fields, channel_headers, channel_shell, official_handler

# ---------- 1. Generate & verify 1900..2100 GB/T 33661 lunar & 24 solar term tables ----------
def jd_from_date(y, m, d, hour=0.0):
    if m <= 2:
        y -= 1; m += 12
    A = y // 100
    B = 2 - A + A // 4
    return int(365.25 * (y + 4716)) + int(30.6001 * (m + 1)) + d + hour / 24.0 + B - 1524.5

def date_from_jd(jd):
    Z = int(jd + 0.5)
    F = (jd + 0.5) - Z
    if Z < 2299161:
        A = Z
    else:
        alpha = int((Z - 1867216.25) / 36524.25)
        A = Z + 1 + alpha - alpha // 4
    B = A + 1524
    C = int((B - 122.1) / 365.25)
    D = int(365.25 * C)
    E = int((B - D) / 30.6001)
    day = B - D - int(30.6001 * E) + F
    month = E - 1 if E < 14 else E - 13
    year = C - 4716 if month > 2 else C - 4715
    d_int = int(day)
    return datetime.date(year, month, d_int)

def sun_lon_deg(jd):
    T = (jd - 2451545.0) / 36525.0
    L0 = (280.46646 + T * (36000.76983 + 0.0003032 * T)) % 360.0
    M = math.radians((357.52911 + T * (35999.05029 - 0.0001537 * T)) % 360.0)
    C = (1.914602 - T * (0.004817 + 0.000014 * T)) * math.sin(M) \
        + (0.019993 - 0.000101 * T) * math.sin(2 * M) \
        + 0.000289 * math.sin(3 * M)
    omega = math.radians(125.04 - 1934.136 * T)
    return (L0 + C - 0.00569 - 0.00478 * math.sin(omega)) % 360.0

def new_moon_jd(k):
    T = k / 1236.85
    T2 = T * T; T3 = T2 * T; T4 = T3 * T
    JDE = 2451550.09766 + 29.530588861 * k + 0.00015437 * T2 - 0.000000150 * T3 + 0.00000000073 * T4
    E = 1.0 - 0.002516 * T - 0.0000074 * T2
    M = math.radians((2.5534 + 29.10535670 * k - 0.0000014 * T2 - 0.00000011 * T3) % 360.0)
    Mp = math.radians((201.5643 + 385.81693528 * k + 0.0107582 * T2 + 0.00001238 * T3 - 0.000000058 * T4) % 360.0)
    F = math.radians((160.7108 + 390.67050284 * k - 0.0016118 * T2 - 0.00000227 * T3 + 0.000000011 * T4) % 360.0)
    Om = math.radians((124.7746 - 1.56375588 * k + 0.0020672 * T2 + 0.00000215 * T3) % 360.0)
    corr = (
        -0.40720 * math.sin(Mp) + 0.17241 * E * math.sin(M) + 0.01608 * math.sin(2 * Mp)
        + 0.01039 * math.sin(2 * F) + 0.00739 * E * math.sin(Mp - M) - 0.00514 * E * math.sin(Mp + M)
        + 0.00208 * E * E * math.sin(2 * M) - 0.00111 * math.sin(Mp - 2 * F) - 0.00057 * math.sin(Mp + 2 * F)
        + 0.00056 * E * math.sin(2 * Mp + M) - 0.00042 * math.sin(3 * Mp) + 0.00042 * E * math.sin(M + 2 * F)
        + 0.00038 * E * math.sin(M - 2 * F) - 0.00024 * E * math.sin(2 * Mp - M) - 0.00017 * math.sin(Om)
        - 0.00007 * math.sin(Mp + 2 * M) + 0.00004 * math.sin(2 * Mp - 2 * F) + 0.00004 * math.sin(3 * M)
        + 0.00003 * math.sin(Mp + M - 2 * F) + 0.00003 * math.sin(2 * Mp + 2 * F)
        - 0.00003 * math.sin(Mp + M + 2 * F) + 0.00003 * math.sin(Mp - M + 2 * F)
        - 0.00002 * math.sin(Mp - M - 2 * F) - 0.00002 * math.sin(3 * Mp + M) + 0.00002 * math.sin(4 * Mp)
    )
    yr = 2000.0 + k / 12.3685
    dt_s = max(0.0, 64.0 + 0.4 * (yr - 2000.0)) if yr >= 2000 else max(0.0, 64.0 * ((yr - 1900.0) / 100.0))
    return JDE + corr - dt_s / 86400.0

def solar_term_jd(year, term_idx):
    target = (285 + term_idx * 15) % 360
    jd = jd_from_date(year, 1, 1) + 4.5 + term_idx * 15.2184
    for _ in range(8):
        lon = sun_lon_deg(jd)
        diff = (target - lon + 180.0) % 360.0 - 180.0
        jd += diff * (365.2422 / 360.0)
    dt_s = max(0.0, 64.0 + 0.4 * (year - 2000.0)) if year >= 2000 else max(0.0, 64.0 * ((year - 1900.0) / 100.0))
    return jd - dt_s / 86400.0

def cst_date(jd_ut):
    return date_from_jd(jd_ut + 8.0 / 24.0)

def generate_tables():
    ws_dates = {y: cst_date(solar_term_jd(y, 23)) for y in range(1898, 2102)}
    zhongqi = set()
    term_days = {}
    for y in range(1898, 2102):
        row = []
        for ti in range(24):
            d = cst_date(solar_term_jd(y, ti))
            assert d.year == y and d.month == (ti // 2) + 1
            row.append(d.day)
            if ti % 2 == 1:
                zhongqi.add(d)
        term_days[y] = row

    nm_dates = [cst_date(new_moon_jd(k)) for k in range(-1300, 1300)]
    ws_idx = {}
    for y in range(1898, 2102):
        ws = ws_dates[y]
        for i in range(len(nm_dates) - 1):
            if nm_dates[i] <= ws < nm_dates[i + 1]:
                ws_idx[y] = i; break

    by_year = {}
    for y in range(1898, 2101):
        i0, i1 = ws_idx[y], ws_idx[y + 1]
        leap_pos = None
        if i1 - i0 == 13:
            for i in range(i0 + 1, i1):
                d = nm_dates[i]; has_zq = False
                while d < nm_dates[i + 1]:
                    if d in zhongqi:
                        has_zq = True; break
                    d += datetime.timedelta(days=1)
                if not has_zq:
                    leap_pos = i; break
        cur_m, cur_y = 11, y
        for i in range(i0, i1):
            days = (nm_dates[i + 1] - nm_dates[i]).days
            if i == leap_pos:
                pm = cur_m - 1 if cur_m > 1 else 12
                py = cur_y if cur_m > 1 else cur_y - 1
                by_year.setdefault(py, []).append((pm, True, days, nm_dates[i]))
            else:
                by_year.setdefault(cur_y, []).append((cur_m, False, days, nm_dates[i]))
                cur_m += 1
                if cur_m == 13:
                    cur_m = 1; cur_y += 1

    masks = []
    cur = datetime.date(1900, 1, 31)
    for y in range(1900, 2101):
        cny = [sd for lm, il, d, sd in by_year[y] if lm == 1 and not il][0]
        assert cur == cny, f"Drift at {y}"
        mask = 0; leap_m = 0
        for lm, is_leap, days, _ in by_year[y]:
            assert days in (29, 30)
            if is_leap:
                leap_m = lm
                if days == 30: mask |= (1 << 16)
            else:
                if days == 30: mask |= (1 << (16 - lm))
        mask |= leap_m
        masks.append(mask)
        ydays = sum(30 if (mask & (1 << (16 - mm))) else 29 for mm in range(1, 13))
        if leap_m: ydays += 30 if (mask & (1 << 16)) else 29
        cur += datetime.timedelta(days=ydays)

    lines = ["#ifndef LX06_TIME_TABLES_H", "#define LX06_TIME_TABLES_H", "#include <stdint.h>"]
    lines.append("/* Verified GB/T 33661-2017 Chinese lunar table 1900..2100 (day 0 = 1900-01-31) */")
    lines.append("static const uint32_t LUNAR_INFO[201] = {")
    for i in range(0, 201, 8):
        chunk = ", ".join(f"0x{m:05x}" for m in masks[i:i+8])
        lines.append(f"    {chunk},")
    lines.append("};")
    lines.append("/* Verified 24 solar term day-of-month for 1900..2100 (ti=0 小寒 .. ti=23 冬至) */")
    lines.append("static const uint8_t SOLAR_TERM_DAYS[201][24] = {")
    for y in range(1900, 2101):
        chunk = ",".join(str(x) for x in term_days[y])
        lines.append(f"    {{{chunk}}},")
    lines.append("};")
    lines.append("#endif")
    return "\n".join(lines) + "\n"


C_SOURCE = r'''
#define _GNU_SOURCE
#include <ctype.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/stat.h>
#include <unistd.h>
#include "time_tables.h"

/* ======================== Calendar Math (1900..2100) ======================== */
static int is_leap_greg(int y) {
    return (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0);
}

static int days_in_greg_month(int y, int m) {
    static const int d[12] = {31,28,31,30,31,30,31,31,30,31,30,31};
    if (m < 1 || m > 12) return 30;
    return m == 2 && is_leap_greg(y) ? 29 : d[m - 1];
}

/* Howard Hinnant civil <-> days since 1970-01-01 (exact for all dates) */
static int64_t days_from_civil(int y, int m, int d) {
    y -= (m <= 2);
    int64_t era = (y >= 0 ? y : y - 399) / 400;
    unsigned yoe = (unsigned)(y - era * 400);
    unsigned doy = (153 * (unsigned)(m + (m > 2 ? -3 : 9)) + 2) / 5 + (unsigned)d - 1;
    unsigned doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    return era * 146097 + (int64_t)doe - 719468;
}

static void civil_from_days(int64_t z, int *oy, int *om, int *od) {
    z += 719468;
    int64_t era = (z >= 0 ? z : z - 146096) / 146097;
    unsigned doe = (unsigned)(z - era * 146097);
    unsigned yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    int64_t y = (int64_t)yoe + era * 400;
    unsigned doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    unsigned mp = (5 * doy + 2) / 153;
    unsigned d = doy - (153 * mp + 2) / 5 + 1;
    unsigned m = mp + (mp < 10 ? 3 : -9);
    y += (m <= 2);
    *oy = (int)y; *om = (int)m; *od = (int)d;
}

/* 0=Sunday, 1=Monday .. 6=Saturday */
static int weekday_from_days(int64_t z) {
    int w = (int)((z + 4) % 7);
    return w < 0 ? w + 7 : w;
}

static int lunar_leap_month(int y) {
    if (y < 1900 || y > 2100) return 0;
    return (int)(LUNAR_INFO[y - 1900] & 0xf);
}

static int lunar_leap_days(int y) {
    if (!lunar_leap_month(y)) return 0;
    return (LUNAR_INFO[y - 1900] & 0x10000) ? 30 : 29;
}

static int lunar_month_days(int y, int m) {
    if (y < 1900 || y > 2100 || m < 1 || m > 12) return 29;
    return (LUNAR_INFO[y - 1900] & (0x10000 >> m)) ? 30 : 29;
}

static int lunar_year_days(int y) {
    int sum = 0;
    for (int m = 1; m <= 12; m++) sum += lunar_month_days(y, m);
    sum += lunar_leap_days(y);
    return sum;
}

typedef struct {
    int year, month, day, is_leap, valid;
} LunarDate;

static LunarDate gregorian_to_lunar(int gy, int gm, int gd) {
    LunarDate out = {0, 0, 0, 0, 0};
    int64_t base = days_from_civil(1900, 1, 31);
    int64_t target = days_from_civil(gy, gm, gd);
    int64_t offset = target - base;
    if (offset < 0) return out;

    int ly = 1900;
    while (ly <= 2100) {
        int yd = lunar_year_days(ly);
        if (offset < yd) break;
        offset -= yd;
        ly++;
    }
    if (ly > 2100) return out;

    int leap = lunar_leap_month(ly);
    int is_leap = 0;
    int lm = 1;
    while (lm <= 12) {
        int md = lunar_month_days(ly, lm);
        if (offset < md) break;
        offset -= md;
        if (leap && lm == leap) {
            int lmd = lunar_leap_days(ly);
            if (offset < lmd) { is_leap = 1; break; }
            offset -= lmd;
        }
        lm++;
    }
    out.year = ly;
    out.month = lm;
    out.day = (int)offset + 1;
    out.is_leap = is_leap;
    out.valid = 1;
    return out;
}

static int lunar_to_gregorian(int ly, int lm, int ld, int want_leap, int *gy, int *gm, int *gd) {
    if (ly < 1900 || ly > 2100 || lm < 1 || lm > 12 || ld < 1 || ld > 30) return 0;
    int64_t offset = 0;
    for (int y = 1900; y < ly; y++) offset += lunar_year_days(y);
    int leap = lunar_leap_month(ly);
    if (want_leap && leap != lm) want_leap = 0;
    for (int m = 1; m < lm; m++) {
        offset += lunar_month_days(ly, m);
        if (leap && m == leap) offset += lunar_leap_days(ly);
    }
    int maxd = lunar_month_days(ly, lm);
    if (want_leap) {
        offset += maxd;
        maxd = lunar_leap_days(ly);
    }
    if (ld > maxd) ld = maxd; /* e.g., ask 腊月三十 on a 29-day 腊月 -> 腊月廿九 (除夕) */
    offset += (ld - 1);
    int64_t z = days_from_civil(1900, 1, 31) + offset;
    civil_from_days(z, gy, gm, gd);
    return 1;
}

/* ======================== Names & Traditional Almanac ======================== */
static const char *const STEMS[10] = {"甲","乙","丙","丁","戊","己","庚","辛","壬","癸"};
static const char *const BRANCHES[12] = {"子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"};
static const char *const ZODIAC_CN[12] = {"鼠","牛","虎","兔","龙","蛇","马","羊","猴","鸡","狗","猪"};
static const char *const WEEKDAYS[7] = {"星期日","星期一","星期二","星期三","星期四","星期五","星期六"};
static const char *const LUNAR_MONTHS[12] = {"正月","二月","三月","四月","五月","六月","七月","八月","九月","十月","冬月","腊月"};
static const char *const LUNAR_DAYS[30] = {
    "初一","初二","初三","初四","初五","初六","初七","初八","初九","初十",
    "十一","十二","十三","十四","十五","十六","十七","十八","十九","二十",
    "廿一","廿二","廿三","廿四","廿五","廿六","廿七","廿八","廿九","三十"
};
static const char *const SOLAR_TERMS[24] = {
    "小寒","大寒","立春","雨水","惊蛰","春分","清明","谷雨",
    "立夏","小满","芒种","夏至","小暑","大暑","立秋","处暑",
    "白露","秋分","寒露","霜降","立冬","小雪","大雪","冬至"
};

/* 建除十二神 (《协纪辨方书》) */
static const char *const JIANCHU_NAME[12] = {"建日","除日","满日","平日","定日","执日","破日","危日","成日","收日","开日","闭日"};
static const char *const JIANCHU_YI[12] = {
    "出行、会友、祈福、上任",
    "扫舍、沐浴、治病、出行、解除",
    "祭祀、祈福、开市、交易、纳财",
    "修造、涂泥、平治道涂、修饰垣墙",
    "嫁娶、订盟、会友、祈福、安床",
    "祭祀、捕捉、签约、立券",
    "破屋、坏垣、治病、求医",
    "安床、祈福、祭祀、立券",
    "嫁娶、开业、签约、出行、搬家、祈福",
    "纳财、签约、交易、祭祀、入学",
    "开业、出行、会友、搬家、嫁娶、求财",
    "筑堤、补垣、修填、塞穴"
};
static const char *const JIANCHU_JI[12] = {
    "动土、开仓、掘井",
    "嫁娶、搬家、远行、赴任",
    "动土、服药、栽种",
    "嫁娶、祈福、开业、出货",
    "诉讼、出行、词讼",
    "搬家、出行、开市",
    "嫁娶、开业、签约、搬家、出行",
    "登高、行船、出行、动土",
    "诉讼、词讼",
    "动土、安葬、开市",
    "安葬、动土",
    "开业、出行、嫁娶、求医"
};

static const char *western_zodiac(int m, int d) {
    static const int cutoff[12] = {20, 19, 21, 20, 21, 22, 23, 23, 23, 24, 23, 22};
    static const char *const signs[13] = {
        "摩羯座","水瓶座","双鱼座","白羊座","金牛座","双子座",
        "巨蟹座","狮子座","处女座","天秤座","天蝎座","射手座","摩羯座"
    };
    if (m < 1 || m > 12) return "摩羯座";
    return d < cutoff[m - 1] ? signs[m - 1] : signs[m];
}

static const char *day_period_cn(int hour) {
    if (hour < 5) return "凌晨";
    if (hour < 8) return "早上";
    if (hour < 11) return "上午";
    if (hour < 13) return "中午";
    if (hour < 18) return "下午";
    if (hour < 20) return "傍晚";
    return "晚上";
}

static const char *shichen_cn(int hour) {
    /* 23-0: 子时, 1-2: 丑时, ..., 21-22: 亥时 */
    int idx = ((hour + 1) / 2) % 12;
    static const char *const names[12] = {
        "子时","丑时","寅时","卯时","辰时","巳时",
        "午时","未时","申时","酉时","戌时","亥时"
    };
    return names[idx];
}

/* Exact day Stem-Branch index 0..59 (2000-01-01 = 戊午 = 54) */
static int day_gz_idx(int64_t z) {
    int64_t ref = days_from_civil(2000, 1, 1);
    int idx = (int)((54 + (z - ref)) % 60);
    return idx < 0 ? idx + 60 : idx;
}

/* Solar-term month Earthly Branch (月建: 立春->寅2, 惊蛰->卯3, ..., 大雪->子0, 小寒->丑1) */
static int solar_month_branch(int y, int m, int d) {
    if (y < 1900 || y > 2100) return (m + 1) % 12;
    /* Even solar terms ti = 0,2,4..22 are the 12 节 (Jie):
     * Jan(m=1): 小寒(ti=0) starts 丑(1), before it is 子(0)
     * Feb(m=2): 立春(ti=2) starts 寅(2), before it is 丑(1)
     * ... Dec(m=12): 大雪(ti=22) starts 子(0), before it is 亥(11) */
    int ti = (m - 1) * 2;
    int jie_day = SOLAR_TERM_DAYS[y - 1900][ti];
    int branch = (m) % 12; /* Jan after 小寒 = 1(丑), Feb after 立春 = 2(寅), ..., Dec after 大雪 = 0(子) */
    if (d < jie_day) branch = (branch + 11) % 12;
    return branch;
}

/* Return solar term index 0..23 if (y,m,d) IS a solar term, else -1 */
static int solar_term_on(int y, int m, int d) {
    if (y < 1900 || y > 2100 || m < 1 || m > 12) return -1;
    int t0 = (m - 1) * 2;
    if (SOLAR_TERM_DAYS[y - 1900][t0] == d) return t0;
    if (SOLAR_TERM_DAYS[y - 1900][t0 + 1] == d) return t0 + 1;
    return -1;
}

static int find_next_solar_term(int64_t z, int *out_ti, int *oy, int *om, int *od) {
    int y, m, d;
    civil_from_days(z, &y, &m, &d);
    for (int yr = y; yr <= y + 1 && yr <= 2100; yr++) {
        if (yr < 1900) continue;
        for (int ti = 0; ti < 24; ti++) {
            int tm = (ti / 2) + 1;
            int td = SOLAR_TERM_DAYS[yr - 1900][ti];
            int64_t tz = days_from_civil(yr, tm, td);
            if (tz > z) {
                *out_ti = ti; *oy = yr; *om = tm; *od = td;
                return (int)(tz - z);
            }
        }
    }
    return -1;
}

/* Check Mother's Day (2nd Sunday of May) and Father's Day (3rd Sunday of June) */
static int nth_weekday_day(int y, int m, int wday, int nth) {
    int w1 = weekday_from_days(days_from_civil(y, m, 1));
    int diff = (wday - w1 + 7) % 7;
    return 1 + diff + (nth - 1) * 7;
}

static void holidays_on_date(int y, int m, int d, const LunarDate *lu, char *buf, size_t cap) {
    buf[0] = '\0';
    int cnt = 0;
    #define ADD_HOL(s) do { if (cnt++) strncat(buf, "、", cap - strlen(buf) - 1); strncat(buf, s, cap - strlen(buf) - 1); } while(0)

    /* Gregorian holidays */
    if (m == 1 && d == 1) ADD_HOL("元旦");
    if (m == 2 && d == 14) ADD_HOL("情人节");
    if (m == 3 && d == 8) ADD_HOL("妇女节");
    if (m == 3 && d == 12) ADD_HOL("植树节");
    if (m == 4 && d == 1) ADD_HOL("愚人节");
    if (m == 5 && d == 1) ADD_HOL("劳动节");
    if (m == 5 && d == 4) ADD_HOL("青年节");
    if (m == 5 && d == nth_weekday_day(y, 5, 0, 2)) ADD_HOL("母亲节");
    if (m == 6 && d == 1) ADD_HOL("儿童节");
    if (m == 6 && d == nth_weekday_day(y, 6, 0, 3)) ADD_HOL("父亲节");
    if (m == 7 && d == 1) ADD_HOL("建党节");
    if (m == 8 && d == 1) ADD_HOL("建军节");
    if (m == 9 && d == 10) ADD_HOL("教师节");
    if (m == 10 && d == 1) ADD_HOL("国庆节");
    if (m == 12 && d == 24) ADD_HOL("平安夜");
    if (m == 12 && d == 25) ADD_HOL("圣诞节");

    /* Solar term holidays */
    int ti = solar_term_on(y, m, d);
    if (ti == 6) ADD_HOL("清明节");
    if (ti == 23) ADD_HOL("冬至");

    /* Lunar holidays (non-leap months only) */
    if (lu && lu->valid && !lu->is_leap) {
        if (lu->month == 1 && lu->day == 1) ADD_HOL("春节");
        if (lu->month == 1 && lu->day == 15) ADD_HOL("元宵节");
        if (lu->month == 2 && lu->day == 2) ADD_HOL("龙抬头");
        if (lu->month == 5 && lu->day == 5) ADD_HOL("端午节");
        if (lu->month == 7 && lu->day == 7) ADD_HOL("七夕节");
        if (lu->month == 7 && lu->day == 15) ADD_HOL("中元节");
        if (lu->month == 8 && lu->day == 15) ADD_HOL("中秋节");
        if (lu->month == 9 && lu->day == 9) ADD_HOL("重阳节");
        if (lu->month == 10 && lu->day == 1) ADD_HOL("寒衣节");
        if (lu->month == 12 && lu->day == 8) ADD_HOL("腊八节");
        if (lu->month == 12 && lu->day == 23) ADD_HOL("北方小年");
        if (lu->month == 12 && lu->day == 24) ADD_HOL("南方小年");
        int last_la = lunar_month_days(lu->year, 12);
        if (lu->month == 12 && lu->day == last_la) ADD_HOL("除夕");
    }
    #undef ADD_HOL
}

/* Find next major public/traditional holiday after z */
static int find_next_major_holiday(int64_t z, char *name_out, size_t ncap, int *oy, int *om, int *od) {
    int y, m, d;
    civil_from_days(z, &y, &m, &d);
    int64_t best_z = -1;
    const char *best_name = NULL;

    for (int yr = y; yr <= y + 1 && yr <= 2100; yr++) {
        if (yr < 1900) continue;
        struct { const char *name; int gy, gm, gd; } cands[10];
        int nc = 0;
        cands[nc++] = (typeof(cands[0])){"元旦", yr, 1, 1};
        cands[nc++] = (typeof(cands[0])){"清明节", yr, 4, SOLAR_TERM_DAYS[yr - 1900][6]};
        cands[nc++] = (typeof(cands[0])){"劳动节", yr, 5, 1};
        cands[nc++] = (typeof(cands[0])){"国庆节", yr, 10, 1};
        int ty, tm, td;
        if (lunar_to_gregorian(yr, 1, 1, 0, &ty, &tm, &td))
            cands[nc++] = (typeof(cands[0])){"春节", ty, tm, td};
        if (lunar_to_gregorian(yr, 1, 15, 0, &ty, &tm, &td))
            cands[nc++] = (typeof(cands[0])){"元宵节", ty, tm, td};
        if (lunar_to_gregorian(yr, 5, 5, 0, &ty, &tm, &td))
            cands[nc++] = (typeof(cands[0])){"端午节", ty, tm, td};
        if (lunar_to_gregorian(yr, 8, 15, 0, &ty, &tm, &td))
            cands[nc++] = (typeof(cands[0])){"中秋节", ty, tm, td};
        if (lunar_to_gregorian(yr, 12, 30, 0, &ty, &tm, &td))
            cands[nc++] = (typeof(cands[0])){"除夕", ty, tm, td};
        for (int i = 0; i < nc; i++) {
            int64_t cz = days_from_civil(cands[i].gy, cands[i].gm, cands[i].gd);
            if (cz > z && (best_z < 0 || cz < best_z)) {
                best_z = cz; best_name = cands[i].name;
                *oy = cands[i].gy; *om = cands[i].gm; *od = cands[i].gd;
            }
        }
    }
    if (best_z > 0 && best_name) {
        snprintf(name_out, ncap, "%s", best_name);
        return (int)(best_z - z);
    }
    return -1;
}

/* ======================== JSON Helper & NL Query Parser ======================== */
static void print_json_escaped(const char *s) {
    putchar('"');
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        if (*p == '"') fputs("\\\"", stdout);
        else if (*p == '\\') fputs("\\\\", stdout);
        else if (*p == '\n') fputs("\\n", stdout);
        else if (*p == '\r' || *p == '\t') putchar(' ');
        else if (*p >= 0x20) putchar(*p);
    }
    putchar('"');
}

/* Minimal JSON string field extractor (supports UTF-8 & \uXXXX escapes) */
static int extract_json_str(const char *json, const char *key, char *out, size_t cap) {
    out[0] = '\0';
    char pat[64];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(json, pat);
    if (!p) return 0;
    p += strlen(pat);
    while (*p == ' ' || *p == '\t' || *p == ':' || *p == '\r' || *p == '\n') p++;
    if (*p != '"') return 0;
    p++;
    size_t o = 0;
    while (*p && *p != '"' && o + 4 < cap) {
        if (*p == '\\' && p[1]) {
            p++;
            if (*p == 'u' && isxdigit((unsigned char)p[1]) && isxdigit((unsigned char)p[2]) &&
                isxdigit((unsigned char)p[3]) && isxdigit((unsigned char)p[4])) {
                char hex[5] = {p[1], p[2], p[3], p[4], 0};
                unsigned cp = (unsigned)strtoul(hex, NULL, 16);
                if (cp < 0x80) out[o++] = (char)cp;
                else if (cp < 0x800) {
                    out[o++] = (char)(0xC0 | (cp >> 6));
                    out[o++] = (char)(0x80 | (cp & 0x3F));
                } else {
                    out[o++] = (char)(0xE0 | (cp >> 12));
                    out[o++] = (char)(0x80 | ((cp >> 6) & 0x3F));
                    out[o++] = (char)(0x80 | (cp & 0x3F));
                }
                p += 5;
                continue;
            }
            if (*p == 'n' || *p == 'r' || *p == 't') out[o++] = ' ';
            else out[o++] = *p;
            p++;
        } else {
            out[o++] = *p++;
        }
    }
    out[o] = '\0';
    return o > 0;
}

static int parse_cn_num(const char *s, int *consumed) {
    /* Parse Arabic integer or Chinese numeral (一..九十九, 正=1, 冬=11, 腊=12, 初一..三十, 廿一..廿九) */
    const char *p = s;
    if (isdigit((unsigned char)*p)) {
        int v = 0;
        while (isdigit((unsigned char)*p)) { v = v * 10 + (*p - '0'); p++; }
        if (consumed) *consumed = (int)(p - s);
        return v;
    }
    if (!strncmp(p, "初", 3)) p += 3;
    if (!strncmp(p, "正", 3)) { if (consumed) *consumed = (int)(p + 3 - s); return 1; }
    if (!strncmp(p, "冬", 3)) { if (consumed) *consumed = (int)(p + 3 - s); return 11; }
    if (!strncmp(p, "腊", 3)) { if (consumed) *consumed = (int)(p + 3 - s); return 12; }
    if (!strncmp(p, "廿", 3)) {
        p += 3;
        int d = 0, c = 0;
        static const char *const dig[10] = {"零","一","二","三","四","五","六","七","八","九"};
        for (int i = 1; i <= 9; i++) {
            if (!strncmp(p, dig[i], 3)) { d = i; c = 3; break; }
        }
        if (consumed) *consumed = (int)(p + c - s);
        return 20 + d;
    }
    static const char *const dig[10] = {"零","一","二","三","四","五","六","七","八","九"};
    int val = 0, seen = 0;
    while (*p) {
        if (!strncmp(p, "十", 3)) {
            val = (val == 0) ? 10 : val * 10;
            seen = 1; p += 3;
            continue;
        }
        int matched = -1;
        if (!strncmp(p, "两", 3)) matched = 2;
        else {
            for (int i = 0; i <= 9; i++) {
                if (!strncmp(p, dig[i], 3)) { matched = i; break; }
            }
        }
        if (matched < 0) break;
        if (seen && val >= 10 && val % 10 == 0) val += matched;
        else val = val * 10 + matched;
        seen = 1; p += 3;
    }
    if (!seen) return -1;
    if (consumed) *consumed = (int)(p - s);
    return val;
}

static int parse_explicit_year(const char *q, int base_y, int *has_explicit_year) {
    *has_explicit_year = 0;
    for (const char *p = q; *p; p++) {
        if (p[0] >= '1' && p[0] <= '2' && isdigit((unsigned char)p[1]) &&
            isdigit((unsigned char)p[2]) && isdigit((unsigned char)p[3]) &&
            !isdigit((unsigned char)p[4])) {
            int y = (p[0]-'0')*1000 + (p[1]-'0')*100 + (p[2]-'0')*10 + (p[3]-'0');
            if (y >= 1900 && y <= 2100) { *has_explicit_year = 1; return y; }
        }
    }
    if (strstr(q, "大后年")) { *has_explicit_year = 1; return base_y + 3; }
    if (strstr(q, "后年"))   { *has_explicit_year = 1; return base_y + 2; }
    if (strstr(q, "明年"))   { *has_explicit_year = 1; return base_y + 1; }
    if (strstr(q, "大前年")) { *has_explicit_year = 1; return base_y - 3; }
    if (strstr(q, "前年"))   { *has_explicit_year = 1; return base_y - 2; }
    if (strstr(q, "去年"))   { *has_explicit_year = 1; return base_y - 1; }
    if (strstr(q, "今年"))   { *has_explicit_year = 1; return base_y; }
    return base_y;
}

static int flag_on(const char *env_name, int def_val) {
    const char *v = getenv(env_name);
    if (!v || !*v) return def_val;
    if (!strcmp(v, "0") || !strcmp(v, "false") || !strcmp(v, "off") || !strcmp(v, "no")) return 0;
    return 1;
}

static void sb_catf(char *buf, size_t cap, const char *fmt, ...) {
    size_t len = strlen(buf);
    if (len + 1 >= cap) return;
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf + len, cap - len, fmt, ap);
    va_end(ap);
}

#ifndef TIME_CACHE_DIR
#define TIME_CACHE_DIR "/tmp/lx06-calendar-cache"
#endif

/* The bounded cache holds calendar facts keyed by civil date and switches.
 * Time of day, relative date wording and the traditional hour stay live. */
static int calendar_cache_dir(void) {
    (void)mkdir(TIME_CACHE_DIR, 0700);
    int fd = open(TIME_CACHE_DIR, O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
    if (fd < 0) return -1;
    struct stat st;
    if (fstat(fd, &st) || st.st_uid != geteuid() || (st.st_mode & 0077)) {
        close(fd);
        return -1;
    }
    return fd;
}

static long calendar_cache_ttl(void) {
    const char *setting = getenv("TIME_CACHE_SECONDS");
    if (!setting || !*setting) return 600;
    char *end;
    long n = strtol(setting, &end, 10);
    if (*end || n < 600) return 600;
    return n > 604800 ? 604800 : n;
}

static int calendar_cache_read(int dir, const char *slot, long long key,
                               time_t now, char *detail, size_t cap) {
    int fd = openat(dir, slot, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return -1;
    char record[1664];
    struct stat st;
    ssize_t bytes = -1;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode)) bytes = read(fd, record, sizeof(record) - 1);
    close(fd);
    if (bytes <= 0 || bytes >= (ssize_t)sizeof(record) - 1) return -1;
    record[bytes] = 0;
    long long stored_key, stored_time;
    char *body = strchr(record, '\n');
    if (!body || sscanf(record, "%lld %lld", &stored_key, &stored_time) != 2 ||
        stored_key != key || stored_time > (long long)now ||
        (long long)now - stored_time >= calendar_cache_ttl() ||
        strlen(body + 1) >= cap) return -1;
    strcpy(detail, body + 1);
    return 0;
}

static int calendar_cache_write(int dir, const char *slot, long long key,
                                 time_t now, const char *detail) {
    char temp[48], record[1664];
    snprintf(temp, sizeof(temp), "%s.%ld.tmp", slot, (long)getpid());
    int n = snprintf(record, sizeof(record), "%lld %lld\n%s", key, (long long)now, detail);
    if (n <= 0 || (size_t)n >= sizeof(record)) return -1;
    int fd = openat(dir, temp, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0) return -1;
    ssize_t written = write(fd, record, (size_t)n);
    int closed = close(fd);
    if (written == n && !closed && !renameat(dir, temp, dir, slot)) return 0;
    (void)unlinkat(dir, temp, 0);
    return -1;
}

static void trace_calendar_cache(const char *event, int year, int month, int day) {
    if (getenv("LX06_NETWORK_SEARCH_TRACE"))
        fprintf(stderr, "LX06_CACHE_TRACE %s 类型=万年历 日期=%04d-%02d-%02d 来源=本机\n",
                event, year, month, day);
}

static void format_calendar_details(char *out, size_t cap, int ty, int tm, int td,
                                    int is_today, int inc_lunar, int inc_holiday,
                                    int inc_zodiac_clash, int inc_almanac) {
    out[0] = 0;
    int64_t z = days_from_civil(ty, tm, td);
    LunarDate lu = gregorian_to_lunar(ty, tm, td);
    /* 1. Lunar date and solar terms */
    if (inc_lunar && lu.valid) {
        int ygz = (lu.year - 4) % 60;
        if (ygz < 0) ygz += 60;
        sb_catf(out, cap, "农历%s%s(%s)年%s%s%s",
                STEMS[ygz % 10], BRANCHES[ygz % 12], ZODIAC_CN[ygz % 12],
                lu.is_leap ? "闰" : "", LUNAR_MONTHS[lu.month - 1], LUNAR_DAYS[lu.day - 1]);
        int ti = solar_term_on(ty, tm, td);
        if (ti >= 0) {
            sb_catf(out, cap, "，今日节气：%s", SOLAR_TERMS[ti]);
        } else {
            int nti = 0, ny = 0, nm = 0, nd = 0;
            int ndays = find_next_solar_term(z, &nti, &ny, &nm, &nd);
            if (ndays > 0 && ndays <= 20)
                sb_catf(out, cap, "，距%s还有%d天", SOLAR_TERMS[nti], ndays);
        }
        sb_catf(out, cap, "。");
    }

    /* 2. Holidays & upcoming countdown */
    if (inc_holiday) {
        char hol[128];
        holidays_on_date(ty, tm, td, &lu, hol, sizeof(hol));
        if (hol[0]) {
            sb_catf(out, cap, "%s节日：%s。", is_today ? "今天" : "当日", hol);
        } else if (is_today) {
            char nh[64]; int ny = 0, nm = 0, nd = 0;
            int ndays = find_next_major_holiday(z, nh, sizeof(nh), &ny, &nm, &nd);
            if (ndays > 0)
                sb_catf(out, cap, "距%s还有%d天（%d月%d日）。", nh, ndays, nm, nd);
        }
    }

    /* 3. Western Zodiac & Stem-Branch Clash/Sha */
    int gz = day_gz_idx(z);
    int d_stem = gz % 10, d_branch = gz % 12;
    if (inc_zodiac_clash) {
        int clash_branch = (d_branch + 6) % 12;
        const char *sha = (d_branch == 8 || d_branch == 0 || d_branch == 4) ? "南" :
                          (d_branch == 2 || d_branch == 6 || d_branch == 10) ? "北" :
                          (d_branch == 5 || d_branch == 9 || d_branch == 1) ? "东" : "西";
        sb_catf(out, cap, "%s，%s%s日，冲%s煞%s。",
                western_zodiac(tm, td), STEMS[d_stem], BRANCHES[d_branch], ZODIAC_CN[clash_branch], sha);
    }

    /* 4. Traditional Almanac (建除十二神 宜忌) */
    if (inc_almanac) {
        int mb = solar_month_branch(ty, tm, td);
        int jc = (d_branch - mb + 12) % 12;
        sb_catf(out, cap, "黄历%s，宜：%s；忌：%s。", JIANCHU_NAME[jc], JIANCHU_YI[jc], JIANCHU_JI[jc]);
    }
}

static void format_day_report(char *out, size_t cap,
                              int ty, int tm, int td,
                              int is_today, int now_h, int now_m, time_t now,
                              int64_t today_z,
                              const char *label,
                              int inc_lunar, int inc_holiday, int inc_zodiac_clash, int inc_almanac) {
    out[0] = '\0';
    int64_t z = days_from_civil(ty, tm, td);
    int wd = weekday_from_days(z);
    int64_t diff = z - today_z;

    if (label && *label) {
        sb_catf(out, cap, "%s是%d年%d月%d日%s", label, ty, tm, td, WEEKDAYS[wd]);
    } else if (is_today) {
        sb_catf(out, cap, "现在是%d年%d月%d日%s，%s%d点%02d分",
                ty, tm, td, WEEKDAYS[wd], day_period_cn(now_h), now_h, now_m);
    } else {
        sb_catf(out, cap, "%d年%d月%d日是%s", ty, tm, td, WEEKDAYS[wd]);
    }
    if (!is_today && diff != 0) {
        if (diff == 1 && (!label || strcmp(label, "明天"))) sb_catf(out, cap, "（明天）");
        else if (diff == 2 && (!label || strcmp(label, "后天"))) sb_catf(out, cap, "（后天）");
        else if (diff == -1 && (!label || strcmp(label, "昨天"))) sb_catf(out, cap, "（昨天）");
        else if (diff == -2 && (!label || strcmp(label, "前天"))) sb_catf(out, cap, "（前天）");
        else if (diff > 2 || (diff > 0 && (!label || (strcmp(label, "明天") && strcmp(label, "后天"))))) sb_catf(out, cap, "（距离今天还有%lld天）", (long long)diff);
        else if (diff < -2 || (diff < 0 && (!label || (strcmp(label, "昨天") && strcmp(label, "前天"))))) sb_catf(out, cap, "（已过去%lld天）", (long long)(-diff));
    }
    sb_catf(out, cap, "。");

    unsigned flags = (unsigned)(is_today | inc_lunar << 1 | inc_holiday << 2 |
                                inc_zodiac_clash << 3 | inc_almanac << 4);
    long long key = (long long)z * 32 + flags;
    unsigned index = ((uint32_t)key * UINT32_C(2654435761)) >> 27;
    char slot[24], detail[1536];
    snprintf(slot, sizeof(slot), "calendar-%02u", index);
    int dir = calendar_cache_dir();
    if (dir < 0 || calendar_cache_read(dir, slot, key, now, detail, sizeof(detail))) {
        trace_calendar_cache("缓存未命中", ty, tm, td);
        format_calendar_details(detail, sizeof(detail), ty, tm, td, is_today, inc_lunar, inc_holiday,
                                inc_zodiac_clash, inc_almanac);
        if (dir >= 0 && !calendar_cache_write(dir, slot, key, now, detail))
            trace_calendar_cache("缓存更新", ty, tm, td);
    } else {
        trace_calendar_cache("缓存命中", ty, tm, td);
    }
    if (dir >= 0) close(dir);
    if (is_today && inc_lunar && !strncmp(detail, "农历", strlen("农历"))) {
        const char *comma = strstr(detail, "，"), *stop = strstr(detail, "。");
        if (stop && (!comma || stop < comma)) comma = stop;
        if (comma) {
            sb_catf(out, cap, "%.*s，当前%s%s", (int)(comma - detail), detail,
                    shichen_cn(now_h), comma);
            return;
        }
    }
    sb_catf(out, cap, "%s", detail);
}

/* Try resolving query into a specific target date & optional label. Returns 1 if resolved to specific date, 0 = today. */
static int resolve_query_date(const char *q, int now_y, int now_m, int now_d,
                              int *ty, int *tm, int *td, char *label, size_t lcap) {
    label[0] = '\0';
    *ty = now_y; *tm = now_m; *td = now_d;
    if (!q || !*q) return 0;

    int64_t today_z = days_from_civil(now_y, now_m, now_d);
    int has_yr = 0;
    int yr = parse_explicit_year(q, now_y, &has_yr);

    /* 1. Named holidays */
    struct { const char *kw, *name; int kind; int m, d; } htab[] = {
        {"除夕", "除夕", 1, 12, 30},
        {"大年三十", "除夕", 1, 12, 30},
        {"春节", "春节", 1, 1, 1},
        {"过年", "春节", 1, 1, 1},
        {"大年初一", "春节", 1, 1, 1},
        {"元宵", "元宵节", 1, 1, 15},
        {"龙抬头", "龙抬头", 1, 2, 2},
        {"端午", "端午节", 1, 5, 5},
        {"七夕", "七夕节", 1, 7, 7},
        {"中元", "中元节", 1, 7, 15},
        {"中秋", "中秋节", 1, 8, 15},
        {"重阳", "重阳节", 1, 9, 9},
        {"腊八", "腊八节", 1, 12, 8},
        {"小年", "小年", 1, 12, 23},
        {"元旦", "元旦", 0, 1, 1},
        {"情人节", "情人节", 0, 2, 14},
        {"妇女节", "妇女节", 0, 3, 8},
        {"植树节", "植树节", 0, 3, 12},
        {"劳动节", "劳动节", 0, 5, 1},
        {"五一", "劳动节", 0, 5, 1},
        {"青年节", "青年节", 0, 5, 4},
        {"儿童节", "儿童节", 0, 6, 1},
        {"六一", "儿童节", 0, 6, 1},
        {"建党节", "建党节", 0, 7, 1},
        {"建军节", "建军节", 0, 8, 1},
        {"教师节", "教师节", 0, 9, 10},
        {"国庆", "国庆节", 0, 10, 1},
        {"平安夜", "平安夜", 0, 12, 24},
        {"圣诞", "圣诞节", 0, 12, 25},
        {"母亲节", "母亲节", 2, 5, 2},
        {"父亲节", "父亲节", 2, 6, 3},
    };
    for (size_t i = 0; i < sizeof(htab)/sizeof(*htab); i++) {
        if (strstr(q, htab[i].kw)) {
            int ytry = yr;
            int ry = 0, rm = 0, rd = 0;
            for (int step = 0; step < 2; step++) {
                if (htab[i].kind == 0) { ry = ytry; rm = htab[i].m; rd = htab[i].d; }
                else if (htab[i].kind == 2) { ry = ytry; rm = htab[i].m; rd = nth_weekday_day(ytry, htab[i].m, 0, htab[i].d); }
                else { if (!lunar_to_gregorian(ytry, htab[i].m, htab[i].d, 0, &ry, &rm, &rd)) break; }
                int64_t cz = days_from_civil(ry, rm, rd);
                if (has_yr || cz >= today_z) break;
                ytry++;
            }
            if (ry >= 1900 && ry <= 2100) {
                *ty = ry; *tm = rm; *td = rd;
                snprintf(label, lcap, "%d年%s", ytry, htab[i].name);
                return 1;
            }
        }
    }

    /* 2. Named 24 solar terms */
    for (int ti = 0; ti < 24; ti++) {
        if (strstr(q, SOLAR_TERMS[ti])) {
            int ytry = yr;
            int rm = (ti / 2) + 1;
            int rd = SOLAR_TERM_DAYS[ytry - 1900][ti];
            if (!has_yr && days_from_civil(ytry, rm, rd) < today_z && ytry < 2100) {
                ytry++;
                rd = SOLAR_TERM_DAYS[ytry - 1900][ti];
            }
            *ty = ytry; *tm = rm; *td = rd;
            snprintf(label, lcap, "%d年%s%s", ytry, SOLAR_TERMS[ti],
                     (ti == 6 && strstr(q, "清明节")) ? "节" : "");
            return 1;
        }
    }

    /* 3. Explicit Lunar date query: 农历/阴历 [闰] M月 D[日/号] */
    const char *lp = strstr(q, "农历");
    if (!lp) lp = strstr(q, "阴历");
    if (lp) {
        const char *p = lp + 6;
        int want_leap = 0;
        const char *rp = strstr(p, "闰");
        if (rp && rp - p < 12) { want_leap = 1; p = rp + 3; }
        /* Find "月" after lp */
        const char *mp = strstr(p, "月");
        if (mp && mp > p && mp - p < 18) {
            /* Backtrack from mp to find month number */
            int lm = -1;
            for (const char *s = p; s < mp; s++) {
                int c = 0, v = parse_cn_num(s, &c);
                if (v >= 1 && v <= 12 && s + c == mp) { lm = v; break; }
            }
            int ld = -1;
            if (lm >= 1) {
                const char *dp = mp + 3;
                int c = 0;
                ld = parse_cn_num(dp, &c);
            }
            if (lm >= 1 && ld >= 1 && ld <= 30) {
                LunarDate now_lu = gregorian_to_lunar(now_y, now_m, now_d);
                int ly = has_yr ? yr : (now_lu.valid ? now_lu.year : now_y);
                int ry, rm, rd;
                if (lunar_to_gregorian(ly, lm, ld, want_leap, &ry, &rm, &rd)) {
                    *ty = ry; *tm = rm; *td = rd;
                    snprintf(label, lcap, "%d年农历%s%s%s", ly, want_leap ? "闰" : "",
                             LUNAR_MONTHS[lm - 1], LUNAR_DAYS[ld - 1]);
                    return 1;
                }
            }
        }
    }

    /* 4. Explicit Gregorian date: YYYY-MM-DD or [YYYY年] M月 D日/号 */
    for (const char *p = q; *p; p++) {
        int y0, m0, d0;
        if (sscanf(p, "%d-%d-%d", &y0, &m0, &d0) == 3 || sscanf(p, "%d/%d/%d", &y0, &m0, &d0) == 3) {
            if (y0 >= 1900 && y0 <= 2100 && m0 >= 1 && m0 <= 12 && d0 >= 1 && d0 <= days_in_greg_month(y0, m0)) {
                *ty = y0; *tm = m0; *td = d0;
                return 1;
            }
        }
    }
    const char *mp = strstr(q, "月");
    if (mp && mp > q) {
        int gm = -1;
        const char *scan_start = mp - q > 15 ? mp - 15 : q;
        for (const char *s = scan_start; s < mp; s++) {
            int c = 0, v = parse_cn_num(s, &c);
            if (v >= 1 && v <= 12 && s + c == mp) { gm = v; break; }
        }
        if (gm >= 1) {
            int c = 0, gd = parse_cn_num(mp + 3, &c);
            if (gd >= 1 && gd <= days_in_greg_month(yr, gm)) {
                *ty = yr; *tm = gm; *td = gd;
                return 1;
            }
        }
    }

    /* 5. Relative day offsets: N天后/前, 大后天, 后天, 明天, 昨天, 前天, 大前天 */
    const char *after = strstr(q, "天后");
    const char *before = strstr(q, "天前");
    const char *anchor = after ? after : before;
    if (anchor && anchor > q) {
        const char *scan = anchor - q > 12 ? anchor - 12 : q;
        for (const char *s = scan; s < anchor; s++) {
            int c = 0, n = parse_cn_num(s, &c);
            if (n > 0 && n <= 3650 && s + c == anchor) {
                int64_t z = today_z + (after ? n : -n);
                civil_from_days(z, ty, tm, td);
                snprintf(label, lcap, "%d天%s", n, after ? "后" : "前");
                return 1;
            }
        }
    }
    if (strstr(q, "大后天")) { civil_from_days(today_z + 3, ty, tm, td); snprintf(label, lcap, "大后天"); return 1; }
    if (strstr(q, "后天"))   { civil_from_days(today_z + 2, ty, tm, td); snprintf(label, lcap, "后天"); return 1; }
    if (strstr(q, "明天") || strstr(q, "明日")) { civil_from_days(today_z + 1, ty, tm, td); snprintf(label, lcap, "明天"); return 1; }
    if (strstr(q, "大前天")) { civil_from_days(today_z - 3, ty, tm, td); snprintf(label, lcap, "大前天"); return 1; }
    if (strstr(q, "前天"))   { civil_from_days(today_z - 2, ty, tm, td); snprintf(label, lcap, "前天"); return 1; }
    if (strstr(q, "昨天") || strstr(q, "昨日")) { civil_from_days(today_z - 1, ty, tm, td); snprintf(label, lcap, "昨天"); return 1; }

    /* 6. Weekday queries: 本周/这周/下周/上周 + 一..六/日/天 */
    int wk_shift = 99;
    const char *wp = NULL;
    if ((wp = strstr(q, "下周")) || (wp = strstr(q, "下星期")) || (wp = strstr(q, "下礼拜"))) wk_shift = 1;
    else if ((wp = strstr(q, "上周")) || (wp = strstr(q, "上星期")) || (wp = strstr(q, "上礼拜"))) wk_shift = -1;
    else if ((wp = strstr(q, "本周")) || (wp = strstr(q, "这周")) || (wp = strstr(q, "本星期")) || (wp = strstr(q, "这星期"))) wk_shift = 0;
    if (wk_shift != 99 && wp) {
        static const char *const wkw[8] = {"日","天","一","二","三","四","五","六"};
        static const int wnum[8] = {7, 7, 1, 2, 3, 4, 5, 6}; /* Mon=1..Sun=7 */
        int target_w = 0;
        for (int i = 0; i < 8; i++) {
            if (strstr(wp, wkw[i])) { target_w = wnum[i]; break; }
        }
        if (target_w >= 1) {
            int cur_w = weekday_from_days(today_z);
            int cur_mon_w = (cur_w == 0) ? 7 : cur_w;
            int64_t mon_z = today_z - (cur_mon_w - 1) + wk_shift * 7;
            int64_t tz = mon_z + (target_w - 1);
            civil_from_days(tz, ty, tm, td);
            snprintf(label, lcap, "%s%s", wk_shift == 1 ? "下" : (wk_shift == -1 ? "上" : "本"),
                     WEEKDAYS[target_w % 7]);
            return 1;
        }
    }

    return 0;
}

int main(int argc, char **argv) {
    int web_mode = (argc >= 2 && !strcmp(argv[1], "--web-time"));
    const char *tz = getenv("TIME_TZ");
    if (!tz || !*tz) tz = "CST-8";
    setenv("TZ", tz, 1);
    tzset();

    int inc_lunar = flag_on("TIME_INCLUDE_LUNAR", 1);
    int inc_holiday = flag_on("TIME_INCLUDE_HOLIDAY", 1);
    int inc_zodiac_clash = flag_on("TIME_INCLUDE_ZODIAC_CLASH", 1);
    int inc_almanac = flag_on("TIME_INCLUDE_ALMANAC", 1);

    /* Read optional JSON from stdin */
    char input[4096];
    size_t n = fread(input, 1, sizeof(input) - 1, stdin);
    input[n] = '\0';

    char query[512] = "";
    if (!extract_json_str(input, "query", query, sizeof(query)))
        (void)extract_json_str(input, "date", query, sizeof(query));

    /* Allow deterministic test timestamp via TIME_NOW_EPOCH env for unit tests */
    time_t now = time(NULL);
    const char *fake = getenv("TIME_NOW_EPOCH");
    if (fake && *fake) now = (time_t)strtoll(fake, NULL, 10);

    struct tm lt;
    localtime_r(&now, &lt);
    int now_y = lt.tm_year + 1900, now_m = lt.tm_mon + 1, now_d = lt.tm_mday;
    int now_h = lt.tm_hour, now_min = lt.tm_min;
    int64_t today_z = days_from_civil(now_y, now_m, now_d);

    int ty = now_y, tm = now_m, td = now_d;
    char label[96] = "";
    int specific = resolve_query_date(query, now_y, now_m, now_d, &ty, &tm, &td, label, sizeof(label));

    /* Special year-info query (e.g., "2028年有闰月吗" / "今年是什么年") when no specific day/holiday matched */
    char msg[1536] = "";
    if (!specific && (strstr(query, "闰月") || strstr(query, "闰年") || strstr(query, "什么年") || strstr(query, "生肖"))) {
        int has_yr = 0;
        int yr = parse_explicit_year(query, now_y, &has_yr);
        if (yr >= 1900 && yr <= 2100) {
            int ygz = (yr - 4) % 60; if (ygz < 0) ygz += 60;
            int lm = lunar_leap_month(yr);
            sb_catf(msg, sizeof(msg), "农历%d年是%s%s（%s）年，公历%s，",
                    yr, STEMS[ygz % 10], BRANCHES[ygz % 12], ZODIAC_CN[ygz % 12],
                    is_leap_greg(yr) ? "是闰年（366天）" : "是平年（365天）");
            if (lm > 0) sb_catf(msg, sizeof(msg), "农历有闰%s（共%d天）。", LUNAR_MONTHS[lm - 1], lunar_year_days(yr));
            else sb_catf(msg, sizeof(msg), "农历无闰月（共%d天）。", lunar_year_days(yr));
        }
    }

    if (!msg[0]) {
        int is_today = (!specific) || (ty == now_y && tm == now_m && td == now_d && !label[0]);
        format_day_report(msg, sizeof(msg), ty, tm, td, is_today, now_h, now_min, now, today_z,
                          label, inc_lunar, inc_holiday, inc_zodiac_clash, inc_almanac);
    }

    if (web_mode) {
        fputs("{\"message\":", stdout);
        print_json_escaped(msg);
        fputs("}\n", stdout);
    } else {
        fputs("{\"code\":0,\"message\":", stdout);
        print_json_escaped(msg);
        fputs("}\n", stdout);
    }
    return 0;
}
'''

def build_arm_calendar(work):
    sysroot_lib = T283 / "sysroot/oem-glibc-2.25/lib"
    arm_bin = work / "mcp-time-tool"
    subprocess.run([
        "arm-linux-gnueabihf-gcc", "-std=gnu11", "-Os", "-Wall", "-Wextra", "-Werror", "-Wno-format-truncation",
        "-U_TIME_BITS", "-D_TIME_BITS=32",
        "-U_FILE_OFFSET_BITS", "-D_FILE_OFFSET_BITS=32",
        "-fno-asynchronous-unwind-tables", "-fno-unwind-tables",
        "-nodefaultlibs", f"-L{sysroot_lib}", f"-Wl,-rpath-link,{sysroot_lib}",
        "-Wl,--as-needed", "-Wl,--unresolved-symbols=ignore-in-shared-libs",
        "-I", str(work),
        str(work / "mcp-time-tool.c"),
        str(T283 / "hooks/robust/shim225.c"),
        str(T283 / "hooks/robust/stat225_shim.c"),
        "-o", str(arm_bin),
        "-l:libc.so.6", "-l:libgcc_s.so.1", "-lgcc",
    ], check=True)
    subprocess.run(["arm-linux-gnueabihf-strip", "-s", str(arm_bin)], check=True)

    info = subprocess.check_output(["arm-linux-gnueabihf-readelf", "-h", "-d", "-V", str(arm_bin)], text=True)
    assert re.search(r"Machine:\s+ARM\b", info)
    vers = re.findall(r"\bGLIBC_(\d+(?:\.\d+)+)", info)
    assert all(tuple(map(int, v.split("."))) <= (2, 25) for v in vers), f"GLIBC too new: {vers}"
    return arm_bin, max(vers)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    tables_h = generate_tables()
    print("Generated verified 1900-2100 time_tables.h OK")

    with tempfile.TemporaryDirectory(prefix="lx06-timemcp-", dir="/var/tmp") as td:
        work = pathlib.Path(td)
        (work / "time_tables.h").write_text(tables_h, encoding="utf-8")
        (work / "mcp-time-tool.c").write_text(C_SOURCE, encoding="utf-8")

        # 1. Host ASan + UBSan comprehensive unit tests!
        host_bin = work / "mcp-time-tool-host"
        subprocess.run([
            "gcc", "-O1", "-g", "-Wall", "-Wextra", "-Werror",
            "-fsanitize=address,undefined", f'-DTIME_CACHE_DIR="{work / "cache"}"',
            "-I", str(work), str(work / "mcp-time-tool.c"), "-o", str(host_bin)
        ], check=True)

        # Fake now = 2026-12-10 16:20:00 CST (UTC 08:20:00 -> epoch 1796890800)
        base_env = os.environ.copy()
        base_env["TIME_NOW_EPOCH"] = str(int(datetime.datetime(2026, 12, 10, 8, 20, 0, tzinfo=datetime.timezone.utc).timestamp()))

        def run_case(q, **overrides):
            env = base_env.copy()
            for k, v in overrides.items():
                env[k] = v
            r = subprocess.run([str(host_bin), "--time"], input=json.dumps({"query": q}), text=True, capture_output=True, env=env, check=True)
            d = json.loads(r.stdout)
            assert d["code"] == 0, d
            return d["message"]

        cases = [
            ("", {}, ["2026年12月10日星期四", "下午16点20分", "丙午(马)年冬月初二", "申时", "距冬至还有12天", "距元旦还有22天", "射手座", "戊午日", "冲鼠煞北", "黄历破日"]),
            ("现在几点了", {"TIME_INCLUDE_LUNAR": "false", "TIME_INCLUDE_HOLIDAY": "false", "TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["2026年12月10日星期四", "下午16点20分"]),
            ("明天农历几号", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["明天是2026年12月11日星期五", "冬月初三"]),
            ("2027年春节是哪天", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["2027年春节是2027年2月6日星期六", "丁未(羊)年正月初一", "距离今天还有58天"]),
            ("农历八月十五是几号", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["2026年农历八月十五是2026年9月25日星期五", "中秋节"]),
            ("下周三是几号", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["下星期三是2026年12月16日星期三", "冬月初八"]),
            ("2028年有闰月吗", {}, ["戊申（猴）年", "闰年", "闰五月"]),
            ("清明节是哪天", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["2027年清明节是2027年4月5日星期一"]),
            ("10天后是几号", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["10天后是2026年12月20日星期日"]),
            ("2025年农历闰六月初一", {"TIME_INCLUDE_ZODIAC_CLASH": "false", "TIME_INCLUDE_ALMANAC": "false"}, ["2025年7月25日星期五", "乙巳(蛇)年闰六月初一"]),
        ]
        print("=== Host ASan+UBSan Test Suite ===")
        for q, ov, expects in cases:
            m = run_case(q, **ov)
            print(f"  Q=[{q or '(default)'}] {ov} -> {m}")
            for ex in expects:
                assert ex in m, f"Missing '{ex}' in '{m}'"
        # Verify OFF switches actually omit those sections!
        m_min = run_case("", TIME_INCLUDE_LUNAR="false", TIME_INCLUDE_HOLIDAY="false", TIME_INCLUDE_ZODIAC_CLASH="false", TIME_INCLUDE_ALMANAC="false")
        for banned in ["农历", "距", "座", "冲", "黄历", "宜："]:
            assert banned not in m_min, f"Banned '{banned}' leaked when OFF: {m_min}"
        # A fresh cache hit preserves the cached day data while time advances.
        fixtures = work / "cache"
        before = {p.name: p.read_text().splitlines()[0] for p in fixtures.glob("calendar-*")}
        epoch = int(base_env["TIME_NOW_EPOCH"])
        next_minute = run_case("", TIME_NOW_EPOCH=str(epoch + 60))
        assert "16点21分" in next_minute and "冬月初二" in next_minute
        assert before == {p.name: p.read_text().splitlines()[0] for p in fixtures.glob("calendar-*")}
        refreshed = run_case("", TIME_NOW_EPOCH=str(epoch + 601), TIME_CACHE_SECONDS="1")
        assert "16点30分" in refreshed and "冬月初二" in refreshed
        after = {p.name: p.read_text().splitlines()[0] for p in fixtures.glob("calendar-*")}
        assert any(after[name] != header and after[name].endswith(f" {epoch+601}")
                   for name, header in before.items())
        print("ALL Host ASan+UBSan tests PASSED!")

        arm_bin, max_glibc = build_arm_calendar(work)

        # Test ARM binary under qemu-arm using OEM glibc 2.25 root!
        qres = subprocess.run(
            ["qemu-arm", "-L", str(T283 / "sysroot/oem-glibc-2.25"), str(arm_bin), "--time"],
            input='{"query":""}', text=True, capture_output=True, env=base_env, check=True
        )
        print("QEMU-ARM OK:", qres.stdout.strip())
        assert "丙午(马)年冬月初二" in qres.stdout and "冲鼠煞北" in qres.stdout

        bin_bytes = arm_bin.read_bytes()
        bin_sha = hashlib.sha256(bin_bytes).hexdigest()
        helper_short = bin_sha[:16]
        gz_bytes = gzip.compress(bin_bytes, compresslevel=9, mtime=0)
        print(f"ARM mcp-time-tool: {len(bin_bytes):,} B -> gzipped {len(gz_bytes):,} B (max_glibc={max_glibc}, sha={helper_short})")

    # 3. Emit self-contained time_mcp.sh
    ext_schema = {
        "version": 1,
        "title": "万年历 & 时间 MCP",
        "description": "离线高精度中国万年历（1900–2100），秒级播报当前时间、公历日期、星期、农历干支生肖、二十四节气、传统/法定节日及倒计时、星座冲煞与黄历宜忌，支持按需自定义开关。",
        "load": "load",
        "fields": [
            {"name": "time_include_lunar", "env": "TIME_INCLUDE_LUNAR", "label": "播报农历时间（农历日期、干支生肖、传统时辰、节气）", "type": "checkbox", "widget": "switch", "default": "true"},
            {"name": "time_include_holiday", "env": "TIME_INCLUDE_HOLIDAY", "label": "播报节日信息（传统与法定节日、节日倒计时）", "type": "checkbox", "widget": "switch", "default": "true"},
            {"name": "time_include_zodiac_clash", "env": "TIME_INCLUDE_ZODIAC_CLASH", "label": "播报星座与冲煞（西方星座、日柱干支、冲煞生肖与方位）", "type": "checkbox", "widget": "switch", "default": "true"},
            {"name": "time_include_almanac", "env": "TIME_INCLUDE_ALMANAC", "label": "播报传统宜忌（老黄历建除十二神、每日宜忌参考）", "type": "checkbox", "widget": "switch", "default": "true"},
            {"name": "time_tz", "env": "TIME_TZ", "label": "时区设置", "type": "select", "options": ["CST-8", "JST-9", "UTC0", "GMT0", "EST5EDT", "PST8PDT"], "optionLabels": ["北京时间 (UTC+8)", "东京/首尔 (UTC+9)", "世界标准时间 (UTC)", "伦敦 (UTC+0)", "美东时间", "美西时间"], "default": "CST-8", "group": "高级设置"},
            {"name": "time_cache_seconds", "env": "TIME_CACHE_SECONDS", "label": "缓存时间（秒）", "type": "number", "min": 600, "max": 604800, "step": 1, "format": "integer", "default": "600"},
        ],
        "actions": [
            {"id": "load", "label": "读取配置", "fields": []},
            {"id": "save", "label": "保存配置", "fields": ["time_include_lunar", "time_include_holiday", "time_include_zodiac_clash", "time_include_almanac", "time_tz", "time_cache_seconds"]},
            {"id": "test-time", "label": "测试查询万年历", "fields": ["time_include_lunar", "time_include_holiday", "time_include_zodiac_clash", "time_include_almanac", "time_tz", "time_cache_seconds"]},
        ],
        "flow": {
            "initial": "time",
            "steps": [{
                "id": "time",
                "title": "万年历播报设置",
                "fields": ["time_include_lunar", "time_include_holiday", "time_include_zodiac_clash", "time_include_almanac", "time_tz", "time_cache_seconds"],
                "actions": ["save", "test-time"],
                "description": "按需开关农历时间、节日、星座与冲煞、传统宜忌；关闭后日常问时间/日期将更简洁。"
            }]
        }
    }
    add_channel_fields(ext_schema, "time")
    ext_line = json.dumps(ext_schema, ensure_ascii=False, separators=(",", ":"))
    assert len(ext_line.encode("utf-8")) < 4096

    oct_lines = []
    for i in range(0, len(gz_bytes), 128):
        chunk = gz_bytes[i:i+128]
        oct_lines.append("  printf '" + "".join(f"\\{b:03o}" for b in chunk) + "'")
    emit_body = "\n".join(oct_lines)

    sh_text = f"""#!/bin/sh
# LX06-LOG-NAME: 万年历
# LX06-SCRIPT-VERSION: V20261209-rc107
# LX06-RUN: root
# LX06-MCP-TOOL: self.time.query
# LX06-MCP-DESCRIPTION: 查询本机时间、日期、农历、节气和黄历宜忌；query 填用户的时间或历法问题。
{channel_headers("time")}# LX06-EXTENSION-BEGIN
# {ext_line}
# LX06-EXTENSION-END
set -eu
umask 077
SETTINGS=/usr/lib/lx06/script-settings
TOOL=/usr/bin/lx06-model-tool
HELPER_SHA='{helper_short}'
HELPER_BIN_SHA='{bin_sha}'
export TIME_INCLUDE_LUNAR="${{TIME_INCLUDE_LUNAR-true}}"
export TIME_INCLUDE_HOLIDAY="${{TIME_INCLUDE_HOLIDAY-true}}"
export TIME_INCLUDE_ZODIAC_CLASH="${{TIME_INCLUDE_ZODIAC_CLASH-true}}"
export TIME_INCLUDE_ALMANAC="${{TIME_INCLUDE_ALMANAC-true}}"
export TIME_TZ="${{TIME_TZ-CST-8}}"

emit_helper_gz() {{
{emit_body}
}}

ensure_helper() {{
    local dir="/tmp/lx06-timemcp-bin/$HELPER_SHA"
    HELPER="$dir/mcp-time-tool"
    [ -x "$HELPER" ] && return 0
    mkdir -p /tmp/lx06-timemcp-bin
    chmod 700 /tmp/lx06-timemcp-bin 2>/dev/null || :
    local td
    td=$(mktemp -d /tmp/lx06-timemcp-bin/.unpack.XXXXXX) || return 1
    emit_helper_gz > "$td/h.gz" &&
        gzip -dc "$td/h.gz" > "$td/mcp-time-tool" &&
        [ "$(sha256sum "$td/mcp-time-tool" | cut -d ' ' -f 1)" = "$HELPER_BIN_SHA" ] || {{
        rm -rf "$td"; return 1
    }}
    rm -f "$td/h.gz"
    chmod 700 "$td/mcp-time-tool"
    mv -f "$td" "$dir" 2>/dev/null || rm -rf "$td"
    [ -x "$HELPER" ]
}}

time_log() {{
    local lf=/tmp/lx06-keeper-logs/time_mcp.sh.log ts sz
    ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$lf" ] && [ ! -L "$lf" ]; then
          sz=$(wc -c <"$lf" 2>/dev/null || echo 0)
          case "$sz" in ''|*[!0-9]*) sz=0;; esac
          [ "$sz" -le 60000 ] || mv -f "$lf" "$lf.1" 2>/dev/null || :
      fi
      [ ! -L "$lf" ] && printf '%s %s\\n' "$ts" "$*" >>"$lf" ) 2>/dev/null || :
}}

{channel_shell()}
if [ "${{1:-}}" = --configured ]; then shift; else
    if [ "${{1:-}}" = --mcp-tool ] || [ "${{1:-}}" = --official-command ]; then
        settings_script=$0
        case "$0" in
            /proc/self/fd/*)
                settings_script=/data/lx06/apps/time_mcp.sh
                [ "$0" -ef "$settings_script" ] || exit 2;;
        esac
        exec "$SETTINGS" run "$settings_script" /bin/sh "$0" --configured "$@"
    fi
fi

{official_handler("time")}
case "${{1:-}}" in
    --uninstall)
        "$SETTINGS" forget "$0" >/dev/null 2>&1 || :
        printf '%s\\n' '{{"message":"万年历 MCP 已卸载。"}}'
        exit 0;;
    --web-action)
        case "${{2:-}}" in
            load)
                cfg=$("$SETTINGS" show "$0") || {{ printf '%s\\n' "$cfg"; exit 1; }}
                vals=$(printf '%s' "$cfg" | "$TOOL" get values) || exit 1
                printf '{{"step":"time","message":"已读取万年历配置。","values":%s}}\\n' "$vals";;
            save)
                "$SETTINGS" save "$0";;
            test-time)
                req=$(cat)
                vals=$(printf '%s' "$req" | "$TOOL" get values 2>/dev/null || printf '{{}}')
                v_lunar=$(printf '%s' "$vals" | "$TOOL" get time_include_lunar 2>/dev/null || printf true)
                v_hol=$(printf '%s' "$vals" | "$TOOL" get time_include_holiday 2>/dev/null || printf true)
                v_zc=$(printf '%s' "$vals" | "$TOOL" get time_include_zodiac_clash 2>/dev/null || printf true)
                v_alm=$(printf '%s' "$vals" | "$TOOL" get time_include_almanac 2>/dev/null || printf true)
                v_tz=$(printf '%s' "$vals" | "$TOOL" get time_tz 2>/dev/null || printf CST-8)
                [ -n "$v_lunar" ] || v_lunar=true
                [ -n "$v_hol" ] || v_hol=true
                [ -n "$v_zc" ] || v_zc=true
                [ -n "$v_alm" ] || v_alm=true
                v_ttl=$(printf '%s' "$vals" | "$TOOL" get time_cache_seconds 2>/dev/null || printf 600)
                [ -n "$v_tz" ] || v_tz=CST-8
                ensure_helper || {{ printf '%s\\n' '{{"message":"万年历组件初始化失败。"}}'; exit 1; }}
                printf '{{}}' | TIME_INCLUDE_LUNAR="$v_lunar" TIME_INCLUDE_HOLIDAY="$v_hol" \\
                    TIME_INCLUDE_ZODIAC_CLASH="$v_zc" TIME_INCLUDE_ALMANAC="$v_alm" TIME_TZ="$v_tz" TIME_CACHE_SECONDS="$v_ttl" \\
                    "$HELPER" --web-time;;
            *) exit 2;;
        esac
        exit $?;;
    --mcp-tool)
        ensure_helper || {{ printf '%s\\n' '{{"code":1,"message":"万年历组件初始化失败。"}}'; exit 0; }}
        req_json="${{2:-}}"
        if [ "$req_json" = self.time.query ]; then
            [ "$#" -eq 3 ] || exit 2
            arg=$(printf '%s' "$3" | "$TOOL" quote) || exit 2
            req_json=$(printf '{{"query":%s}}' "$arg")
        fi
        [ -n "$req_json" ] || req_json='{{}}'
        time_log "[信息] 查询时间/万年历（农历=${{TIME_INCLUDE_LUNAR}} 节日=${{TIME_INCLUDE_HOLIDAY}} 冲煞=${{TIME_INCLUDE_ZODIAC_CLASH}} 宜忌=${{TIME_INCLUDE_ALMANAC}}）"
        out=$(printf '%s' "$req_json" | "$HELPER" --time) || out='{{"code":1,"message":"查询时间与万年历失败。"}}'
        printf '%s\\n' "$out"
        exit 0;;
    *)
        printf '%s\\n' '万年历 & 时间 MCP 已安装。可在小智、豆包、超级小爱及 ChatGPT/DeepSeek/Grok 的「MCP 扩展」中选择本脚本，并在配置页按需开关农历、节日、星座冲煞与传统宜忌。'
        exit 0;;
esac
"""
    OUT_SH.write_text(sh_text, encoding="utf-8", newline="\n")
    os.chmod(OUT_SH, 0o755)
    subprocess.run(["sh", "-n", str(OUT_SH)], check=True)
    sh_sha = hashlib.sha256(OUT_SH.read_bytes()).hexdigest()
    print(f"\nBUILT {OUT_SH} OK: {OUT_SH.stat().st_size:,} B, sha={sh_sha[:16]}")


if __name__ == "__main__":
    main()
