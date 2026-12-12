/* Unified shared-cache + fuzzy-pinyin ASR normalizer for artist, song title, and album.
 * Reads the live shared cache TSV (Bilibili + Douyin) plus canonical Chinese music tables,
 * correcting homophones and common Chinese ASR confusions (z/zh, c/ch, s/sh, n/ng, l/n, f/h)
 * BEFORE cache lookup and online search for both Xiaozhi MCP and XiaoAi official channels. */

struct asr_artist_alias { const char *heard, *canon; };
struct asr_album_entry  { const char *artist, *album; };
struct asr_song_entry   { const char *artist, *title; };

static const struct asr_artist_alias asr_phonetic_artists[] = {
    {"比昂", "Beyond"}, {"必昂", "Beyond"}, {"碧昂", "Beyond"}, {"比扬", "Beyond"},
    {"比昂乐队", "Beyond"}, {"beyond", "Beyond"}, {"BEYOND", "Beyond"},
    {"阿黛尔", "Adele"}, {"泰勒", "Taylor Swift"}, {"邓紫棋gem", "邓紫棋"},
    {"gem邓紫棋", "邓紫棋"}, {"g.e.m.邓紫棋", "邓紫棋"}, {"宝石老舅", "宝石Gem"},
    {"陈一迅", "陈奕迅"}, {"周杰轮", "周杰伦"}, {"五百", "伍佰"}, {"井龙", "井胧"},
    {NULL, NULL}
};

static const char *const asr_canon_artists[] = {
    "周杰伦", "林俊杰", "陈奕迅", "邓紫棋", "薛之谦", "毛不易", "周深", "赵雷",
    "许巍", "伍佰", "王菲", "张学友", "刘德华", "朴树", "李荣浩", "任然",
    "井胧", "戴佩妮", "孙燕姿", "蔡依林", "梁静茹", "五月天", "凤凰传奇", "许嵩",
    "汪苏泷", "李健", "张杰", "张靓颖", "林忆莲", "莫文蔚", "张国荣", "谭咏麟",
    "李克勤", "容祖儿", "杨千嬅", "陈慧娴", "刀郎", "汪峰", "郑智化", "罗大佑",
    "李宗盛", "陈粒", "房东的猫", "宋冬野", "老狼", "陶喆", "王力宏", "潘玮柏",
    "张韶涵", "田馥甄", "告五人", "周传雄", "张信哲", "齐秦", "姜育恒", "蔡琴",
    "邓丽君", "刘若英", "那英", "韩红", "孙楠", "陈楚生", "胡彦斌", "华晨宇",
    "张碧晨", "郁可唯", "单依纯", "银临", "河图", "李玉刚", "张宇", "林宥嘉",
    "杨宗纬", "苏打绿", "动力火车", "信乐团", "逃跑计划", "痛仰", "新裤子", "黑豹",
    "唐朝", "崔健", "窦唯", "黄家驹", "Beyond", "草东没有派对", "万能青年旅店",
    "鹿先森", "花粥", "马頔", "马思唯", "宝石Gem", "班得瑞", "久石让", "神秘园",
    "理查德克莱德曼", "宝宝巴士", "贝瓦儿歌", "儿歌多多", "熊奕秋", "王心凌", "张惠妹",
    "萧敬腾", "吴青峰", "古巨基", "郑中基", "郑伊健", "梅艳芳", "陈百强", "黎明",
    "郭富城", "许冠杰", "谢霆锋", "周华健", "任贤齐", "童安格", "费玉清", "张雨生",
    "林志炫", "赵传", "张震岳", "周兴哲", "韦礼安", "徐佳莹", "袁娅维", "周笔畅",
    "李宇春", "萨顶顶", "谭维维", "黄绮珊", "阿桑", "范玮琪", "郭静", "陈绮贞",
    "蔡健雅", "杨丞琳", "萧亚轩", "飞儿乐团", "水木年华", "羽泉", "筷子兄弟",
    "南拳妈妈", "大张伟", "回春丹", "二手玫瑰", "旅行团", "橘子海", "棱镜",
    "落日飞车", "陈鸿宇", "谢春花", "好妹妹", "双笙", "等什么君", "张艾嘉",
    "降央卓玛", "乌兰图雅", "云朵", "玖月奇迹", "张宇", "庄心妍", "程响",
    "阿悠悠", "海来阿木", "王贰浪", "隔壁老樊", "买辣椒也用券", "颜人中",
    "弹棉花的小花", "你的大表哥曲甲", "周柏豪", "你的上好佳", "你的二智呀",
    "是二智呀", "你的九儿", "爱写歌的小田", "带泪的鱼", "不吃鱼的猫",
    "爱唱歌的小明", "卖火柴的小女孩", "一颗狼星", "不是花火呀", "是七叔呢",
    "小阿七", "大籽", "阿冗", "半吨兄弟", "刘大拿", "傲七爷", "封茗囧菌",
    "排骨教主", "队长", "海伦", "丢火车", "夏日入侵企画", "傻子与白痴",
    "康姆士", "椅子乐团", "黑屋乐队", "周笔畅", "张韶涵", "杨幂",
    NULL
};

static const struct asr_album_entry asr_canon_albums[] = {
    {"周杰伦", "Jay"}, {"周杰伦", "范特西"}, {"周杰伦", "八度空间"}, {"周杰伦", "叶惠美"},
    {"周杰伦", "七里香"}, {"周杰伦", "十一月的萧邦"}, {"周杰伦", "依然范特西"},
    {"周杰伦", "我很忙"}, {"周杰伦", "魔杰座"}, {"周杰伦", "跨时代"}, {"周杰伦", "惊叹号"},
    {"周杰伦", "十二新作"}, {"周杰伦", "哎呦不错哦"}, {"周杰伦", "周杰伦的床边故事"},
    {"周杰伦", "最伟大的作品"},
    {"林俊杰", "乐行者"}, {"林俊杰", "第二天堂"}, {"林俊杰", "编号89757"}, {"林俊杰", "曹操"},
    {"林俊杰", "西界"}, {"林俊杰", "陆"}, {"林俊杰", "她说"}, {"林俊杰", "学不会"},
    {"林俊杰", "因你而在"}, {"林俊杰", "新地球"}, {"林俊杰", "伟大的渺小"}, {"林俊杰", "幸存者"},
    {"陈奕迅", "黑白灰"}, {"陈奕迅", "认了吧"}, {"陈奕迅", "不想放手"}, {"陈奕迅", "上五楼的快活"},
    {"陈奕迅", "米闪"}, {"陈奕迅", "准备中"}, {"陈奕迅", "U87"},
    {"邓紫棋", "摩天动物园"}, {"邓紫棋", "新的心跳"}, {"邓紫棋", "启示录"}, {"邓紫棋", "泡沫"},
    {"毛不易", "平凡的一天"}, {"毛不易", "小王"}, {"毛不易", "幼鸟指南"},
    {"薛之谦", "意外"}, {"薛之谦", "绅士"}, {"薛之谦", "初学者"}, {"薛之谦", "渡"},
    {"薛之谦", "怪咖"}, {"薛之谦", "尘"}, {"薛之谦", "天外来物"},
    {"李荣浩", "模特"}, {"李荣浩", "有理想"}, {"李荣浩", "耳朵"}, {"李荣浩", "麻雀"},
    {"赵雷", "赵小雷"}, {"赵雷", "吉姆餐厅"}, {"赵雷", "无法长大"}, {"赵雷", "署前街少年"},
    {"许巍", "在别处"}, {"许巍", "那一年"}, {"许巍", "时光漫步"}, {"许巍", "每一刻都是崭新的"},
    {"许巍", "爱如少年"}, {"许巍", "此时此刻"},
    {"朴树", "我去2000年"}, {"朴树", "生如夏花"}, {"朴树", "猎户星座"},
    {"王菲", "寓言"}, {"王菲", "唱游"}, {"王菲", "浮躁"}, {"王菲", "只爱陌生人"}, {"王菲", "将爱"},
    {"张学友", "吻别"}, {"张学友", "祝福"}, {"张学友", "饿狼传说"},
    {"刘德华", "忘情水"}, {"刘德华", "冰雨"}, {"刘德华", "笨小孩"},
    {"Beyond", "海阔天空"}, {"Beyond", "光辉岁月"}, {"Beyond", "真的爱你"}, {"Beyond", "乐与怒"},
    {"五月天", "后青春期的诗"}, {"五月天", "第二人生"}, {"五月天", "自传"}, {"五月天", "时光机"},
    {"五月天", "神的孩子都在跳舞"}, {"五月天", "人生海海"}, {"五月天", "爱情万岁"},
    {"凤凰传奇", "月亮之上"}, {"凤凰传奇", "最炫民族风"},
    {"许嵩", "自定义"}, {"许嵩", "寻雾启示"}, {"许嵩", "苏格拉没有底"}, {"许嵩", "梦游计"},
    {"孙燕姿", "我要的幸福"}, {"孙燕姿", "风筝"}, {"孙燕姿", "逆光"}, {"孙燕姿", "克卜勒"},
    {"蔡依林", "看我72变"}, {"蔡依林", "舞娘"}, {"蔡依林", "花蝴蝶"},
    {"梁静茹", "勇气"}, {"梁静茹", "燕尾蝶"}, {"梁静茹", "崇拜"}, {"梁静茹", "静茹情歌"},
    {"伍佰", "浪人情歌"}, {"伍佰", "爱情的尽头"}, {"伍佰", "树枝孤鸟"}, {"伍佰", "白鸽"},
    {"伍佰", "挪威的森林"},
    {"戴佩妮", "怎样"}, {"戴佩妮", "爱疯了"}, {"戴佩妮", "原谅我就是这样的女生"},
    {NULL, NULL}
};

static const struct asr_song_entry asr_canon_songs[] = {
    {"周杰伦", "枫"}, {"周杰伦", "晴天"}, {"周杰伦", "七里香"}, {"周杰伦", "稻香"},
    {"周杰伦", "青花瓷"}, {"周杰伦", "夜曲"}, {"周杰伦", "告白气球"}, {"周杰伦", "东风破"},
    {"周杰伦", "发如雪"}, {"周杰伦", "听妈妈的话"}, {"周杰伦", "不能说的秘密"}, {"周杰伦", "一路向北"},
    {"周杰伦", "珊瑚海"}, {"周杰伦", "简单爱"}, {"周杰伦", "双截棍"}, {"周杰伦", "安静"},
    {"周杰伦", "搁浅"}, {"周杰伦", "花海"}, {"周杰伦", "兰亭序"}, {"周杰伦", "红尘客栈"},
    {"周杰伦", "爱在西元前"}, {"周杰伦", "以父之名"}, {"周杰伦", "龙卷风"}, {"周杰伦", "彩虹"},
    {"周杰伦", "说好不哭"}, {"周杰伦", "Mojito"},
    {"林俊杰", "江南"}, {"林俊杰", "修炼爱情"}, {"林俊杰", "曹操"}, {"林俊杰", "不为谁而作的歌"},
    {"林俊杰", "可惜没如果"}, {"林俊杰", "她说"}, {"林俊杰", "醉赤壁"}, {"林俊杰", "背对背拥抱"},
    {"林俊杰", "小酒窝"}, {"林俊杰", "一千年以后"}, {"林俊杰", "豆浆油条"}, {"林俊杰", "美人鱼"},
    {"陈奕迅", "十年"}, {"陈奕迅", "孤勇者"}, {"陈奕迅", "富士山下"}, {"陈奕迅", "爱情转移"},
    {"陈奕迅", "红玫瑰"}, {"陈奕迅", "好久不见"}, {"陈奕迅", "浮夸"}, {"陈奕迅", "K歌之王"},
    {"陈奕迅", "淘汰"}, {"陈奕迅", "不要说话"}, {"陈奕迅", "因为爱情"}, {"陈奕迅", "你的背包"},
    {"邓紫棋", "泡沫"}, {"邓紫棋", "光年之外"}, {"邓紫棋", "喜欢你"}, {"邓紫棋", "倒数"},
    {"邓紫棋", "句号"}, {"邓紫棋", "来自天堂的魔鬼"}, {"邓紫棋", "多远都要在一起"}, {"邓紫棋", "画"},
    {"薛之谦", "演员"}, {"薛之谦", "丑八怪"}, {"薛之谦", "认真的雪"}, {"薛之谦", "绅士"},
    {"薛之谦", "刚刚好"}, {"薛之谦", "天外来物"}, {"薛之谦", "意外"}, {"薛之谦", "暧昧"},
    {"毛不易", "消愁"}, {"毛不易", "像我这样的人"}, {"毛不易", "借"}, {"毛不易", "平凡的一天"},
    {"毛不易", "不染"}, {"毛不易", "无名的人"}, {"毛不易", "一荤一素"},
    {"周深", "大鱼"}, {"周深", "小美满"}, {"周深", "灯火里的中国"}, {"周深", "光亮"},
    {"周深", "达拉崩吧"}, {"周深", "若梦"}, {"周深", "起风了"},
    {"赵雷", "成都"}, {"赵雷", "南方姑娘"}, {"赵雷", "画"}, {"赵雷", "理想"}, {"赵雷", "鼓楼"},
    {"许巍", "蓝莲花"}, {"许巍", "曾经的你"}, {"许巍", "故乡"}, {"许巍", "那一年"}, {"许巍", "旅行"},
    {"伍佰", "挪威的森林"}, {"伍佰", "突然的自我"}, {"伍佰", "浪人情歌"}, {"伍佰", "世界第一等"},
    {"伍佰", "泪桥"}, {"伍佰", "白鸽"}, {"伍佰", "Last Dance"},
    {"王菲", "红豆"}, {"王菲", "匆匆那年"}, {"王菲", "传奇"}, {"王菲", "容易受伤的女人"},
    {"王菲", "我愿意"}, {"王菲", "因为爱情"}, {"王菲", "如愿"},
    {"张学友", "吻别"}, {"张学友", "一路上有你"}, {"张学友", "一千个伤心的理由"}, {"张学友", "祝福"},
    {"张学友", "她来听我的演唱会"}, {"张学友", "饿狼传说"}, {"张学友", "遥远的她"},
    {"刘德华", "冰雨"}, {"刘德华", "忘情水"}, {"刘德华", "十七岁"}, {"刘德华", "练习"}, {"刘德华", "笨小孩"},
    {"朴树", "平凡之路"}, {"朴树", "那些花儿"}, {"朴树", "生如夏花"}, {"朴树", "白桦林"},
    {"李荣浩", "年少有为"}, {"李荣浩", "模特"}, {"李荣浩", "李白"}, {"李荣浩", "麻雀"}, {"李荣浩", "不将就"},
    {"任然", "凉城"}, {"任然", "飞鸟和蝉"}, {"任然", "空空如也"}, {"任然", "疑心病"}, {"任然", "后继者"},
    {"井胧", "笑吧"}, {"井胧", "丢了你"}, {"井胧", "骁"},
    {"戴佩妮", "你要的爱"}, {"戴佩妮", "怎样"}, {"戴佩妮", "街角的祝福"},
    {"熊奕秋", "妈妈的话"}, {"-", "妈妈的话"}, {"弹棉花的小花", "妈妈的话"},
    {"阿冗", "你的答案"}, {"逃跑计划", "夜空中最亮的星"}, {"-", "最美的期待"},
    {"-", "我的一个道姑朋友"}, {"-", "爱的供养"}, {"林俊杰", "爱笑的眼睛"},
    {"-", "后来我们的爱"}, {"-", "错位的时空"}, {"-", "想你的夜"},
    {"-", "我的楼兰"}, {"-", "我们的爱"}, {"-", "爱的魔法"},
    {"-", "最伟大的作品"}, {"房东的猫", "云烟成雨"}, {"房东的猫", "下一站茶山刘"},
    {"房东的猫", "美好事物"}, {"房东的猫", "爱你就像爱生命"},
    {"弹棉花的小花", "身骑白马"}, {"弹棉花的小花", "无名的人"}, {"弹棉花的小花", "顿啦爱你"},
    {"你的大表哥曲甲", "加了你的微信你不理我"}, {"你的上好佳", "白鸽"},
    {"孙燕姿", "遇见"}, {"孙燕姿", "天黑黑"}, {"孙燕姿", "我怀念的"}, {"孙燕姿", "绿光"}, {"孙燕姿", "逆光"},
    {"Beyond", "海阔天空"}, {"Beyond", "光辉岁月"}, {"Beyond", "真的爱你"}, {"Beyond", "喜欢你"}, {"Beyond", "不再犹豫"},
    {"凤凰传奇", "月亮之上"}, {"凤凰传奇", "最炫民族风"}, {"凤凰传奇", "自由飞翔"}, {"凤凰传奇", "奢香夫人"},
    {"五月天", "倔强"}, {"五月天", "温柔"}, {"五月天", "突然好想你"}, {"五月天", "知足"}, {"五月天", "你不是真正的快乐"},
    {"许嵩", "素颜"}, {"许嵩", "断桥残雪"}, {"许嵩", "清明雨上"}, {"许嵩", "玫瑰花的葬礼"}, {"许嵩", "庐州月"},
    {"汪苏泷", "有点甜"}, {"汪苏泷", "小星星"}, {"汪苏泷", "一笑倾城"}, {"汪苏泷", "年轮"},
    {"梁静茹", "勇气"}, {"梁静茹", "暖暖"}, {"梁静茹", "可惜不是你"}, {"梁静茹", "分手快乐"}, {"梁静茹", "宁夏"},
    {"刘若英", "后来"}, {"刘若英", "为爱痴狂"}, {"刘若英", "成全"},
    {"-", "两只老虎"}, {"-", "小星星"}, {"-", "数鸭子"}, {"-", "拔萝卜"}, {"-", "小兔子乖乖"},
    {"-", "虫儿飞"}, {"-", "找朋友"}, {"-", "粉刷匠"}, {"-", "葫芦娃"}, {"-", "黑猫警长"},
    {"-", "听我说谢谢你"}, {"-", "采蘑菇的小姑娘"}, {"-", "蜗牛与黄鹂鸟"}, {"-", "卖报歌"},
    {"-", "小燕子"}, {"-", "小红帽"}, {"-", "小毛驴"}, {"-", "娃哈哈"}, {"-", "上学歌"},
    {NULL, NULL}
};

static void asr_py_fuzzy_key(const char *py, char out[8]) {
    if (!py || !*py) { out[0] = 0; return; }
    char tmp[8];
    size_t n = 0;
    /* Normalize retroflex initials zh/ch/sh -> z/c/s and l->n, f->h */
    if ((py[0] == 'z' || py[0] == 'c' || py[0] == 's') && py[1] == 'h') {
        tmp[n++] = py[0];
        py += 2;
    } else if (py[0] == 'l' && py[1] != 0) {
        tmp[n++] = 'n';
        py += 1;
    } else if (py[0] == 'f' && py[1] != 0) {
        tmp[n++] = 'h';
        py += 1;
    }
    while (*py && n < 7) tmp[n++] = *py++;
    tmp[n] = 0;
    /* Collapse back nasals -ang/-eng/-ing -> -an/-en/-in */
    if (n >= 3 && tmp[n - 1] == 'g' && tmp[n - 2] == 'n' &&
        (tmp[n - 3] == 'a' || tmp[n - 3] == 'e' || tmp[n - 3] == 'i')) {
        tmp[--n] = 0;
    }
    memcpy(out, tmp, n + 1);
}

static int asr_next_cp(const unsigned char **p, unsigned *cp) {
    const unsigned char *s = *p;
    if (!*s) return 0;
    if (s[0] < 0x80) {
        *cp = (unsigned)tolower(s[0]);
        *p = s + 1;
        return 1;
    }
    if ((s[0] & 0xE0) == 0xC0 && (s[1] & 0xC0) == 0x80) {
        *cp = ((unsigned)(s[0] & 0x1F) << 6) | (unsigned)(s[1] & 0x3F);
        *p = s + 2;
        return 1;
    }
    if ((s[0] & 0xF0) == 0xE0 && (s[1] & 0xC0) == 0x80 && (s[2] & 0xC0) == 0x80) {
        *cp = ((unsigned)(s[0] & 0x0F) << 12) | ((unsigned)(s[1] & 0x3F) << 6) | (unsigned)(s[2] & 0x3F);
        *p = s + 3;
        return 1;
    }
    if ((s[0] & 0xF8) == 0xF0 && (s[1] & 0xC0) == 0x80 && (s[2] & 0xC0) == 0x80 && (s[3] & 0xC0) == 0x80) {
        *cp = ((unsigned)(s[0] & 0x07) << 18) | ((unsigned)(s[1] & 0x3F) << 12) |
              ((unsigned)(s[2] & 0x3F) << 6) | (unsigned)(s[3] & 0x3F);
        *p = s + 4;
        return 1;
    }
    *cp = s[0];
    *p = s + 1;
    return 1;
}

static int asr_decode_cps(const char *s, unsigned *out, int cap) {
    int n = 0;
    const unsigned char *p = (const unsigned char *)s;
    unsigned cp;
    while (n < cap && asr_next_cp(&p, &cp)) {
        /* Skip ASCII spaces & common punctuation when comparing */
        if (cp == ' ' || cp == '\t' || cp == '.' || cp == '-' || cp == '_' ||
            cp == 0x300A || cp == 0x300B || cp == 0x300C || cp == 0x300D ||
            cp == 0x300E || cp == 0x300F || cp == 0xFF08 || cp == 0xFF09 ||
            cp == '(' || cp == ')') continue;
        out[n++] = cp;
    }
    return n;
}

/* Close-consonant ASR pair: same final/vowel with confusable initial (b/p/m, d/t, g/k),
 * e.g. "笑马(ma)" <-> "笑吧(ba)". Used ONLY when artist is known & match is unique! */
static int asr_py_close_initial(const char *sa, const char *sb) {
    if (!sa || !sb || !*sa || !*sb) return 0;
    if (sa[0] == sb[0]) return 0;
    if (strcmp(sa + 1, sb + 1) != 0 || !sa[1]) return 0;
    char a = sa[0], b = sb[0];
    if ((a == 'b' || a == 'p' || a == 'm') && (b == 'b' || b == 'p' || b == 'm')) return 1;
    if ((a == 'd' || a == 't') && (b == 'd' || b == 't')) return 1;
    if ((a == 'g' || a == 'k') && (b == 'g' || b == 'k')) return 1;
    return 0;
}

/* Return score: 0=exact, 1..999=good phonetic match (lower=better), -1=no match */
static int asr_phonetic_score(const char *heard, const char *cand, int min_chars, int allow_1_hard) {
    unsigned a[48], b[48];
    int na = asr_decode_cps(heard, a, 48);
    int nb = asr_decode_cps(cand, b, 48);
    if (na < min_chars || na != nb) return -1;

    int cost = 0, hard = 0, fuzzy = 0, close_c = 0, py_same = 0;
    for (int i = 0; i < na; i++) {
        if (a[i] == b[i]) continue;
        int pa = (a[i] >= 0x4e00 && a[i] <= 0x9fff) ? title_pinyin_id(a[i]) : -1;
        int pb = (b[i] >= 0x4e00 && b[i] <= 0x9fff) ? title_pinyin_id(b[i]) : -1;
        if (pa >= 0 && pb >= 0) {
            if (pa == pb) {
                cost += 1;
                py_same++;
            } else {
                char ka[8], kb[8];
                asr_py_fuzzy_key(wake_py_syllables[pa], ka);
                asr_py_fuzzy_key(wake_py_syllables[pb], kb);
                if (ka[0] && strcmp(ka, kb) == 0) {
                    cost += 3;
                    fuzzy++;
                } else if (allow_1_hard && asr_py_close_initial(ka, kb)) {
                    cost += 10;
                    close_c++;
                } else {
                    cost += 20;
                    hard++;
                }
            }
        } else {
            cost += 20;
            hard++;
        }
    }
    if (cost == 0) return 0;
    if (hard == 0 && close_c == 0) {
        /* All chars exact, same-pinyin, or fuzzy-pinyin!
         * For 1-char strings: require exact same pinyin (fuzzy=0).
         * For 2-char strings: allow at most 1 fuzzy pair (or both exact pinyin). */
        if (na == 1 && fuzzy > 0) return -1;
        if (na == 2 && fuzzy > 1) return -1;
        if (fuzzy > 2) return -1;
        return cost;
    }
    if (allow_1_hard && hard == 0 && close_c == 1 && fuzzy == 0 && na >= 2) {
        /* Known artist/context + all other chars exact/same-pinyin + 1 close consonant (b/p/m, d/t, g/k) */
        return cost;
    }
    if (allow_1_hard && hard == 1 && close_c == 0 && na >= 3 && fuzzy == 0 && (py_same + (na - hard - py_same)) == na - 1) {
        /* Require at least 2 exact or same-pinyin matching characters alongside 1 char typo */
        return 50 + cost;
    }
    return -1;
}

static void asr_strip_wrappers(const char *in, char *out, size_t cap) {
    char tmp[200];
    size_t len = 0;
    const unsigned char *p = (const unsigned char *)in;
    while (*p && len + 4 < sizeof(tmp)) {
        /* Strip 《 》 「 」 『 』 “ ” " ' */
        if (p[0] == '"' || p[0] == '\'') { p++; continue; }
        if (p[0] == 0xE3 && p[1] == 0x80 && (p[2] == 0x8A || p[2] == 0x8B || p[2] == 0x8C || p[2] == 0x8D || p[2] == 0x8E || p[2] == 0x8F)) { p += 3; continue; }
        if (p[0] == 0xE2 && p[1] == 0x80 && (p[2] == 0x9C || p[2] == 0x9D || p[2] == 0x98 || p[2] == 0x99)) { p += 3; continue; }
        tmp[len++] = (char)*p++;
    }
    tmp[len] = 0;
    char *s = tmp;
    while (*s == ' ' || *s == '\t') s++;
    size_t sl = strlen(s);
    while (sl > 0 && (s[sl - 1] == ' ' || s[sl - 1] == '\t')) s[--sl] = 0;
    snprintf(out, cap, "%s", s);
}

struct asr_cache_row {
    char artist[96];
    char title[160];
    char tag[32]; /* studio, album, cat:... */
};

static int asr_load_cache(const char *path, struct asr_cache_row *rows, int cap) {
    if (!path || !*path) return 0;
    FILE *f = fopen(path, "r");
    if (!f) return 0;
    char line[512];
    int n = 0;
    while (n < cap && fgets(line, sizeof(line), f)) {
        char *nl = strchr(line, '\n'); if (nl) *nl = 0;
        if ((nl = strchr(line, '\r'))) *nl = 0;
        char *cols[7];
        int nf = 1; cols[0] = line;
        for (char *p = line; *p; p++) {
            if (*p == '\t') {
                if (nf == 7) { nf = 8; break; }
                *p = 0;
                cols[nf++] = p + 1;
            }
        }
        if (nf != 7) continue;
        if (strcmp(cols[3], "bili") != 0 && strcmp(cols[3], "douyin-aac") != 0) continue;
        snprintf(rows[n].artist, sizeof(rows[n].artist), "%s", cols[0]);
        snprintf(rows[n].title, sizeof(rows[n].title), "%s", cols[1]);
        snprintf(rows[n].tag, sizeof(rows[n].tag), "%s", cols[2]);
        n++;
    }
    fclose(f);
    return n;
}

static int asr_match_artist(const char *heard, const struct asr_cache_row *cache, int ncache,
                            char out[96], int allow_1_hard) {
    if (!heard || !*heard || !strcmp(heard, "-")) return 0;
    /* 1. Explicit phonetic alias check (handles Beyond/GEM/etc.) */
    for (int i = 0; asr_phonetic_artists[i].heard; i++) {
        if (strcasecmp(heard, asr_phonetic_artists[i].heard) == 0) {
            snprintf(out, 96, "%s", asr_phonetic_artists[i].canon);
            return strcmp(out, heard) != 0;
        }
    }
    /* 2. Exact match in canonical artists or shared cache -> keep verbatim! */
    for (int i = 0; asr_canon_artists[i]; i++) {
        if (strcasecmp(heard, asr_canon_artists[i]) == 0) {
            snprintf(out, 96, "%s", asr_canon_artists[i]);
            return strcmp(out, heard) != 0;
        }
    }
    for (int i = 0; i < ncache; i++) {
        if (cache[i].artist[0] && strcmp(cache[i].artist, "-") != 0 &&
            strcasecmp(heard, cache[i].artist) == 0) {
            snprintf(out, 96, "%s", cache[i].artist);
            return 0;
        }
    }
    /* 3. Phonetic match across canonical artists + shared cache artists */
    int best_sc = 9999, ties = 0;
    char best[96] = "";
    for (int i = 0; asr_canon_artists[i]; i++) {
        int sc = asr_phonetic_score(heard, asr_canon_artists[i], 2, allow_1_hard);
        if (sc > 0) {
            if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", asr_canon_artists[i]); }
            else if (sc == best_sc && strcmp(best, asr_canon_artists[i]) != 0) ties++;
        }
    }
    for (int i = 0; i < ncache; i++) {
        const char *ca = cache[i].artist;
        if (!ca[0] || !strcmp(ca, "-") || strcmp(cache[i].tag, "studio") != 0) continue;
        int sc = asr_phonetic_score(heard, ca, 2, allow_1_hard);
        if (sc > 0) {
            if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", ca); }
            else if (sc == best_sc && strcmp(best, ca) != 0) ties++;
        }
    }
    if (best[0] && (ties == 0 || best_sc <= 3)) {
        snprintf(out, 96, "%s", best);
        return strcmp(out, heard) != 0;
    }
    return 0;
}

static int asr_match_album(const char *heard, const char *artist,
                           const struct asr_cache_row *cache, int ncache, char out[160]) {
    if (!heard || !*heard || !strcmp(heard, "-")) return 0;
    int has_art = artist && *artist && strcmp(artist, "-") != 0;
    /* Exact match check */
    for (int i = 0; asr_canon_albums[i].album; i++) {
        if (strcasecmp(heard, asr_canon_albums[i].album) == 0 &&
            (!has_art || strcasecmp(artist, asr_canon_albums[i].artist) == 0)) return 0;
    }
    for (int i = 0; i < ncache; i++) {
        if (!strcmp(cache[i].tag, "album") && strcasecmp(heard, cache[i].title) == 0) return 0;
    }
    /* Phonetic match: prefer albums matching artist */
    int best_sc = 9999, ties = 0;
    char best[160] = "";
    for (int pass = 0; pass < (has_art ? 2 : 1); pass++) {
        int req_art = (has_art && pass == 0);
        for (int i = 0; asr_canon_albums[i].album; i++) {
            if (req_art && strcasecmp(artist, asr_canon_albums[i].artist) != 0) continue;
            int sc = asr_phonetic_score(heard, asr_canon_albums[i].album, 2, req_art ? 1 : 0);
            if (sc > 0) {
                if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", asr_canon_albums[i].album); }
                else if (sc == best_sc && strcmp(best, asr_canon_albums[i].album) != 0) ties++;
            }
        }
        for (int i = 0; i < ncache; i++) {
            if (strcmp(cache[i].tag, "album") != 0) continue;
            if (req_art && strcasecmp(artist, cache[i].artist) != 0) continue;
            int sc = asr_phonetic_score(heard, cache[i].title, 2, req_art ? 1 : 0);
            if (sc > 0) {
                if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", cache[i].title); }
                else if (sc == best_sc && strcmp(best, cache[i].title) != 0) ties++;
            }
        }
        if (best[0]) break;
    }
    if (best[0] && ties == 0) {
        snprintf(out, 160, "%s", best);
        return strcmp(out, heard) != 0;
    }
    return 0;
}

static int asr_match_title(const char *heard, const char *artist,
                           const struct asr_cache_row *cache, int ncache, char out[160]) {
    if (!heard || !*heard || !strcmp(heard, "-")) return 0;
    if (music_asr_versioned(heard)) return 0;
    int has_art = artist && *artist && strcmp(artist, "-") != 0;

    /* 1. Exact match check across shared cache + canon songs + music_asr_index */
    for (int i = 0; i < ncache; i++) {
        if (strcmp(cache[i].tag, "album") == 0) continue;
        if (has_art && strcmp(cache[i].artist, "-") != 0 && !credit_matches(cache[i].artist, cache[i].artist + strlen(cache[i].artist), artist)) continue;
        if (equivalent_title(cache[i].title, heard)) return 0;
    }
    for (int i = 0; asr_canon_songs[i].title; i++) {
        if (has_art && strcmp(asr_canon_songs[i].artist, "-") != 0 && strcasecmp(asr_canon_songs[i].artist, artist) != 0) continue;
        if (equivalent_title(asr_canon_songs[i].title, heard)) return 0;
    }
    for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
        if (has_art && strcasecmp(music_asr_index[i].artist, artist) != 0) continue;
        if (equivalent_title(music_asr_index[i].title, heard)) return 0;
    }

    /* 2. Phonetic match: with artist allow 1+ chars; without artist require 3+ chars */
    int min_ch = has_art ? 1 : 3;
    int allow_hard = has_art ? 1 : 0;
    int best_sc = 9999, ties = 0;
    char best[160] = "";

    /* Search shared cache first */
    for (int i = 0; i < ncache; i++) {
        if (strcmp(cache[i].tag, "album") == 0) continue;
        if (music_asr_versioned(cache[i].title)) continue;
        if (has_art) {
            if (!cache[i].artist[0] || !strcmp(cache[i].artist, "-") ||
                !credit_matches(cache[i].artist, cache[i].artist + strlen(cache[i].artist), artist)) continue;
        }
        int sc = asr_phonetic_score(heard, cache[i].title, min_ch, allow_hard);
        if (sc > 0) {
            if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", cache[i].title); }
            else if (sc == best_sc && strcmp(best, cache[i].title) != 0) ties++;
        }
    }
    /* Search canonical songs */
    for (int i = 0; asr_canon_songs[i].title; i++) {
        if (has_art) {
            if (strcmp(asr_canon_songs[i].artist, "-") == 0 || strcasecmp(asr_canon_songs[i].artist, artist) != 0) continue;
        }
        int sc = asr_phonetic_score(heard, asr_canon_songs[i].title, min_ch, allow_hard);
        if (sc > 0) {
            if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", asr_canon_songs[i].title); }
            else if (sc == best_sc && strcmp(best, asr_canon_songs[i].title) != 0) ties++;
        }
    }
    /* Search built-in music_asr_index */
    for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
        if (music_asr_versioned(music_asr_index[i].title)) continue;
        if (has_art && strcasecmp(music_asr_index[i].artist, artist) != 0) continue;
        int sc = asr_phonetic_score(heard, music_asr_index[i].title, min_ch, allow_hard);
        if (sc > 0) {
            if (sc < best_sc) { best_sc = sc; ties = 0; snprintf(best, sizeof(best), "%s", music_asr_index[i].title); }
            else if (sc == best_sc && strcmp(best, music_asr_index[i].title) != 0) ties++;
        }
    }

    if (best[0] && ties == 0) {
        snprintf(out, 160, "%s", best);
        return strcmp(out, heard) != 0;
    }
    return 0;
}

static int cmd_asr_normalize(const char *cache_path, const char *in_scope,
                             const char *in_artist, const char *in_title, const char *in_album) {
    char scope[32], artist[96], title[160], album[160];
    snprintf(scope, sizeof(scope), "%s", in_scope ? in_scope : "");
    asr_strip_wrappers(in_artist && strcmp(in_artist, "-") != 0 ? in_artist : "", artist, sizeof(artist));
    asr_strip_wrappers(in_title && strcmp(in_title, "-") != 0 ? in_title : "", title, sizeof(title));
    asr_strip_wrappers(in_album && strcmp(in_album, "-") != 0 ? in_album : "", album, sizeof(album));

    static struct asr_cache_row cache[1024];
    int ncache = asr_load_cache(cache_path, cache, 1024);

    int changed = 0;
    if (strcmp(artist, in_artist && strcmp(in_artist, "-") != 0 ? in_artist : "") != 0) changed = 1;
    if (strcmp(title, in_title && strcmp(in_title, "-") != 0 ? in_title : "") != 0) changed = 1;
    if (strcmp(album, in_album && strcmp(in_album, "-") != 0 ? in_album : "") != 0) changed = 1;

    /* 0. Artist scope ending with "的歌" may actually be a song whose title ends in "的歌",
     * e.g. "林俊杰的不为谁而作的歌" -> song(林俊杰, 不为谁而作的歌) or "不为谁而作的歌" -> search("", 不为谁而作的歌). */
    if (!strcmp(scope, "artist") && title[0]) {
        size_t tl = strlen(title);
        if (tl > 6 && strcmp(title + tl - 6, "的歌") == 0) {
            int full_song = 0;
            for (int i = 0; asr_canon_songs[i].title; i++) {
                if (strcasecmp(title, asr_canon_songs[i].title) == 0) { full_song = 1; break; }
            }
            if (!full_song) {
                for (int i = 0; i < ncache; i++) {
                    if (cache[i].title[0] && strcasecmp(title, cache[i].title) == 0) { full_song = 1; break; }
                }
            }
            if (!full_song) {
                for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
                    if (strcasecmp(title, music_asr_index[i].title) == 0) { full_song = 1; break; }
                }
            }
            if (full_song) {
                snprintf(scope, sizeof(scope), "search");
                artist[0] = 0;
                changed = 1;
            } else {
                for (const char *p = strstr(title, "的"); p; p = strstr(p + 3, "的")) {
                    size_t alen = (size_t)(p - title);
                    const char *tp = p + 3;
                    if (alen == 0 || alen >= sizeof(artist) || !*tp) continue;
                    char a_cand[96], matched[96] = "";
                    memcpy(a_cand, title, alen);
                    a_cand[alen] = 0;
                    int art_ok = 0;
                    for (int i = 0; asr_canon_artists[i]; i++) {
                        if (strcasecmp(a_cand, asr_canon_artists[i]) == 0) {
                            snprintf(matched, sizeof(matched), "%s", asr_canon_artists[i]);
                            art_ok = 1; break;
                        }
                    }
                    if (!art_ok && asr_match_artist(a_cand, cache, ncache, matched, 0)) art_ok = 1;
                    if (!art_ok) continue;
                    int tit_ok = 0;
                    for (int i = 0; asr_canon_songs[i].title; i++) {
                        if (strcasecmp(tp, asr_canon_songs[i].title) == 0) { tit_ok = 1; break; }
                    }
                    if (!tit_ok) {
                        for (int i = 0; i < ncache; i++) {
                            if (cache[i].title[0] && strcasecmp(tp, cache[i].title) == 0) { tit_ok = 1; break; }
                        }
                    }
                    if (!tit_ok) {
                        for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
                            if (strcasecmp(tp, music_asr_index[i].title) == 0) { tit_ok = 1; break; }
                        }
                    }
                    if (tit_ok) {
                        snprintf(scope, sizeof(scope), "song");
                        snprintf(artist, sizeof(artist), "%s", matched[0] ? matched : a_cand);
                        memmove(title, tp, strlen(tp) + 1);
                        changed = 1;
                        break;
                    }
                }
            }
        }
    }

    /* 1. Multi-"的" & song-only-"的" resolver:
     * Reconstruct full = artist + "的" + title and compare:
     *   (a) Every "的" split (artist_cand, title_cand), e.g. "弹棉花的小花" + "妈妈的话", "房东的猫" + "云烟成雨"
     *   (b) Treating the entire phrase as a song-only search title, e.g. "妈妈的话", "你的答案", "平凡的一天", "挪威的森林". */
    if (!strcmp(scope, "song") && artist[0] && title[0]) {
        char full[260];
        snprintf(full, sizeof(full), "%s的%s", artist, title);
        int best_score = -10000;
        int best_art_known = 0;
        char best_a[96] = "", best_t[160] = "";
        int de_count = 0;
        for (const char *p = strstr(full, "的"); p; p = strstr(p + 3, "的")) {
            de_count++;
            size_t alen = (size_t)(p - full);
            const char *tp = p + 3;
            size_t tlen = strlen(tp);
            if (alen == 0 || alen >= sizeof(best_a) || tlen == 0 || tlen >= sizeof(best_t)) continue;
            char a_cand[96], t_cand[160], matched[96] = "";
            memcpy(a_cand, full, alen);
            a_cand[alen] = 0;
            memcpy(t_cand, tp, tlen + 1);
            int score = 0;
            int art_known = 0;
            for (int i = 0; asr_canon_artists[i]; i++) {
                if (strcasecmp(a_cand, asr_canon_artists[i]) == 0) {
                    snprintf(matched, sizeof(matched), "%s", asr_canon_artists[i]);
                    art_known = 1; break;
                }
            }
            if (!art_known) {
                for (int i = 0; i < ncache; i++) {
                    if (cache[i].artist[0] && strcmp(cache[i].artist, "-") != 0 &&
                        strcasecmp(a_cand, cache[i].artist) == 0) {
                        snprintf(matched, sizeof(matched), "%s", cache[i].artist);
                        art_known = 1; break;
                    }
                }
            }
            if (!art_known && asr_match_artist(a_cand, cache, ncache, matched, 0)) art_known = 1;
            if (art_known) score += 100;

            int tit_known = 0;
            for (int i = 0; asr_canon_songs[i].title; i++) {
                if (strcasecmp(t_cand, asr_canon_songs[i].title) == 0) { tit_known = 1; break; }
            }
            if (!tit_known) {
                for (int i = 0; i < ncache; i++) {
                    if (cache[i].title[0] && strcasecmp(t_cand, cache[i].title) == 0) { tit_known = 1; break; }
                }
            }
            if (!tit_known) {
                for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
                    if (strcasecmp(t_cand, music_asr_index[i].title) == 0) { tit_known = 1; break; }
                }
            }
            if (tit_known) score += 60;

            if (tlen <= 3) score -= 40;
            if (alen <= 3) score -= 20;
            if (strcmp(a_cand, artist) == 0 && strcmp(t_cand, title) == 0) score += 5;

            if (score > best_score) {
                best_score = score;
                best_art_known = art_known;
                snprintf(best_a, sizeof(best_a), "%s", matched[0] ? matched : a_cand);
                snprintf(best_t, sizeof(best_t), "%s", t_cand);
            }
        }

        int full_is_known_song = 0;
        for (int i = 0; asr_canon_songs[i].title; i++) {
            if (strcasecmp(full, asr_canon_songs[i].title) == 0) { full_is_known_song = 1; break; }
        }
        if (!full_is_known_song) {
            for (int i = 0; i < ncache; i++) {
                if (cache[i].title[0] && strcasecmp(full, cache[i].title) == 0) { full_is_known_song = 1; break; }
            }
        }
        if (!full_is_known_song) {
            for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); i++) {
                if (strcasecmp(full, music_asr_index[i].title) == 0) { full_is_known_song = 1; break; }
            }
        }
        int non_artist_prefix = 0;
        if (!best_art_known && best_a[0]) {
            static const char *const non_art[] = {
                "你", "我", "他", "她", "它", "我们", "你们", "他们", "妈妈", "爸爸",
                "爱", "爱你", "想你", "爱笑", "平凡", "最美", "最后", "最好", "简单",
                "温柔", "孤独", "失眠", "错位", "挪威", "后来我们", "夜空中最亮",
                "青春", "岁月", "世界", "时间", "记忆", "回忆", "曾经", "昨天", "今天", "明天",
                "风吹过", "远方", "一个", "没有", "不是", "如果", NULL
            };
            for (int i = 0; non_art[i]; i++) {
                if (strcmp(best_a, non_art[i]) == 0) { non_artist_prefix = 1; break; }
            }
            /* Chinese locative/temporal phrases before "的" (e.g. 魔鬼中的天使, 雨中的恋人们, 梦中的婚礼, 月光下的凤尾竹) */
            if (!non_artist_prefix) {
                size_t bal = strlen(best_a);
                static const char *const loc_suffix[] = {
                    "中", "里", "裡", "下", "上", "前", "后", "後", "边", "邊", "间", "間", NULL
                };
                for (int i = 0; loc_suffix[i]; i++) {
                    size_t sl = strlen(loc_suffix[i]);
                    if (bal > sl && strcmp(best_a + bal - sl, loc_suffix[i]) == 0) {
                        non_artist_prefix = 1;
                        break;
                    }
                }
            }
        }
        if (!best_art_known && (full_is_known_song || (de_count == 1 && (non_artist_prefix || strlen(best_t) <= 3)))) {
            snprintf(scope, sizeof(scope), "search");
            artist[0] = 0;
            snprintf(title, sizeof(title), "%s", full);
            changed = 1;
        } else if (best_a[0] && best_t[0] && (strcmp(best_a, artist) != 0 || strcmp(best_t, title) != 0)) {
            snprintf(artist, sizeof(artist), "%s", best_a);
            snprintf(title, sizeof(title), "%s", best_t);
            changed = 1;
        } else if (de_count == 1) {
            /* 1b. Space inside artist when Xiaozhi passed "戴佩妮 你要的爱" -> artist="戴佩妮 你要", title="爱" */
            const char *sp = strchr(artist, ' ');
            if (sp && sp > artist) {
                char left[96], matched[96] = "";
                size_t llen = (size_t)(sp - artist);
                const char *rest = sp + 1;
                while (*rest == ' ') rest++;
                if (*rest && llen < sizeof(left)) {
                    memcpy(left, artist, llen);
                    left[llen] = 0;
                    int ok = 0;
                    for (int i = 0; asr_canon_artists[i]; i++) {
                        if (strcasecmp(left, asr_canon_artists[i]) == 0) {
                            snprintf(matched, sizeof(matched), "%s", asr_canon_artists[i]);
                            ok = 1; break;
                        }
                    }
                    if (!ok) {
                        for (int i = 0; i < ncache; i++) {
                            if (cache[i].artist[0] && strcmp(cache[i].artist, "-") != 0 &&
                                strcasecmp(left, cache[i].artist) == 0) {
                                snprintf(matched, sizeof(matched), "%s", cache[i].artist);
                                ok = 1; break;
                            }
                        }
                    }
                    if (!ok && asr_match_artist(left, cache, ncache, matched, 0)) ok = 1;
                    if (ok && matched[0]) {
                        char t_part[160];
                        snprintf(t_part, sizeof(t_part), "%s的%s", rest, title);
                        snprintf(artist, sizeof(artist), "%s", matched);
                        snprintf(title, sizeof(title), "%s", t_part);
                        changed = 1;
                    }
                }
            }
        }
    }

    /* 2. In search scope, split "歌手 歌名" or "歌手-歌名" if prefix is a known/cached/phonetic artist! */
    if (!strcmp(scope, "search") && !artist[0] && title[0]) {
        const char *sep = strpbrk(title, " -");
        if (sep && sep > title) {
            char left[96], right[160], matched[96] = "";
            size_t llen = (size_t)(sep - title);
            if (llen > 0 && llen < sizeof(left)) {
                memcpy(left, title, llen);
                left[llen] = 0;
                const char *r = sep + 1;
                while (*r == ' ' || *r == '-') r++;
                if (*r) {
                    snprintf(right, sizeof(right), "%s", r);
                    /* Check exact or phonetic artist match */
                    int is_exact = 0;
                    for (int i = 0; asr_canon_artists[i]; i++) {
                        if (strcasecmp(left, asr_canon_artists[i]) == 0) {
                            snprintf(matched, sizeof(matched), "%s", asr_canon_artists[i]);
                            is_exact = 1; break;
                        }
                    }
                    if (!is_exact) {
                        for (int i = 0; i < ncache; i++) {
                            if (cache[i].artist[0] && strcmp(cache[i].artist, "-") != 0 &&
                                strcasecmp(left, cache[i].artist) == 0) {
                                snprintf(matched, sizeof(matched), "%s", cache[i].artist);
                                is_exact = 1; break;
                            }
                        }
                    }
                    if (!is_exact) asr_match_artist(left, cache, ncache, matched, 0);
                    if (matched[0]) {
                        snprintf(scope, sizeof(scope), "song");
                        snprintf(artist, sizeof(artist), "%s", matched);
                        snprintf(title, sizeof(title), "%s", right);
                        changed = 1;
                    }
                }
            }
        }
    }

    /* 3. Artist phonetic correction */
    if (artist[0]) {
        char fixed_art[96] = "";
        if (asr_match_artist(artist, cache, ncache, fixed_art, 1)) {
            snprintf(artist, sizeof(artist), "%s", fixed_art);
            changed = 1;
        }
    }

    /* 4. Album phonetic correction */
    if (album[0]) {
        char fixed_alb[160] = "";
        if (asr_match_album(album, artist, cache, ncache, fixed_alb)) {
            snprintf(album, sizeof(album), "%s", fixed_alb);
            changed = 1;
        }
    } else if (!strcmp(scope, "album") && title[0]) {
        char fixed_alb[160] = "";
        if (asr_match_album(title, artist, cache, ncache, fixed_alb)) {
            snprintf(title, sizeof(title), "%s", fixed_alb);
            changed = 1;
        }
    }

    /* 5. Song title phonetic correction (uses corrected artist!) */
    if ((!strcmp(scope, "song") || !strcmp(scope, "search")) && title[0]) {
        char fixed_tit[160] = "";
        if (asr_match_title(title, artist, cache, ncache, fixed_tit)) {
            snprintf(title, sizeof(title), "%s", fixed_tit);
            changed = 1;
        }
    }

    if (!changed) return 1;
    printf("%s\t%s\t%s\t%s\n",
           scope,
           artist[0] ? artist : "-",
           title[0] ? title : "-",
           album[0] ? album : "-");
    return fflush(stdout) == EOF ? 1 : 0;
}
