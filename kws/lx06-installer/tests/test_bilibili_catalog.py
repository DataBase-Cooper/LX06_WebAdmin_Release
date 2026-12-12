import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


class BilibiliCatalog(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        runtime = Path(__file__).resolve().parents[1] / 'runtime'
        shared = runtime / 'doubao/src'
        scratch = tempfile.TemporaryDirectory()
        cls.addClassCleanup(scratch.cleanup)
        cls.binary = Path(scratch.name) / 'catalog'
        subprocess.run([os.environ.get('CC', 'cc'), '-O2', '-Wall', '-Wextra', '-Werror',
                        '-Wno-format-truncation',
                        '-DXZ_JSON_ENABLE_EVENTS', '-DXZ_JSON_EVENT_MAX_TOKENS=131072',
                        '-DXZ_JSON_MAX_TOKENS=16',
                        '-I', str(shared), '-o', str(cls.binary),
                        str(runtime / 'music-provider/bili-lite/bilibili-catalog.c'),
                        str(shared / 'json.c')], check=True)

    def search(self, mode, requested, *titles, artist='周杰伦'):
        records = [dict(bvid=f'BV{idx:010}', typename='MV', duration='4:26', title=title)
                   for idx, title in enumerate(titles, 1)]
        result = subprocess.run([self.binary, mode, requested, artist],
                                input=json.dumps({'code': 0, 'data': {'result': records}},
                                                 ensure_ascii=False).encode(),
                                stdout=subprocess.PIPE, check=True)
        return [line.split('	') for line in result.stdout.decode().splitlines()]

    def test_audio_manifest_keeps_complete_aac_tiers_and_rejects_preview(self):
        def track(tier, rate, base, **fields):
            return dict(id=tier, bandwidth=rate, codecs='mp4a.40.2', baseUrl=base, **fields)

        low = 'https://one.bilivideo.com/low.m4s'
        normal = 'https://one.bilivideo.com/normal.m4s'
        backup = 'https://two.bilivideo.com/backup.m4s'
        high = 'https://three.bilivideo.com/high.m4s'
        manifest = dict(code=0, data=dict(timelength=317850, is_preview=False, dash=dict(audio=[
            track(30216, 64000, low),
            track(30232, 152000, normal, unrelated=list(range(400))),
            track(30280, 127200, high, backupUrl=[
                'https://other.example@one.bilivideo.com/not-allowed', backup]),
        ])))

        def parse(expected='318000'):
            return subprocess.run([self.binary, '--audio', expected],
                                  input=json.dumps(manifest).encode(), capture_output=True)

        result = parse()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.decode().splitlines(), [normal, high, backup, low])
        rate = subprocess.run([self.binary, '--audio-rate', '318000'],
                              input=json.dumps(manifest).encode(), capture_output=True)
        self.assertEqual((rate.returncode, rate.stdout), (0, b'152000\n'))
        def prefer(bandwidth):
            return subprocess.run([self.binary, '--audio', '318000', str(bandwidth)],
                                  input=json.dumps(manifest).encode(), capture_output=True)

        result = prefer(150000)
        self.assertEqual((result.returncode, result.stdout.decode().splitlines()), (0, [normal]))
        result = prefer(192000)
        self.assertEqual((result.returncode, result.stdout), (10, b''))
        result = parse('320351')
        self.assertEqual((result.returncode, result.stdout), (1, b''))
        manifest['data']['dash']['audio'] = [track(30216, 64000, low)]
        self.assertEqual(parse().stdout.decode().splitlines(), [low])
        manifest['data']['is_preview'] = True
        result = parse()
        self.assertEqual((result.returncode, result.stdout), (1, b''))
        self.assertEqual(prefer(192000).returncode, 1)

    def test_numeric_amount_in_title_keeps_the_requested_subtitle(self):
        for heard, expected in (
            ('9万字（我爱你苍凉双眼留有余温）', '九万字（我爱你苍凉双眼留有余温）'),
            ('９萬字', '九万字'),
            ('17岁', '十七岁'),
            ('1001夜', '一千零一夜'),
        ):
            with self.subTest(heard=heard):
                result = subprocess.run([self.binary, '--title-hanzi', heard],
                                        capture_output=True, text=True)
                self.assertEqual((result.returncode, result.stdout.strip()), (0, expected))
        for heard in ('约9万字', '09万字', '9万人', 'x9万字'):
            result = subprocess.run([self.binary, '--title-hanzi', heard], capture_output=True)
            self.assertEqual((result.returncode, result.stdout), (1, b''))

    def test_title_homophone_requires_one_hanzi_and_a_complete_unambiguous_shape(self):
        for spoken, catalog, expected in (
            ('亲密友间', '亲密有间', 0),
            ('后会有期', '后会友期', 0),
            ('亲密有间', '亲密有间', 1),
            ('亲密友见', '亲密有间', 1),
            ('亲密有缘', '亲密有间', 1),
            ('小杏运', '小幸运', 1),
            ('亲密友间2026', '亲密有间2026', 1),
        ):
            with self.subTest(spoken=spoken, catalog=catalog):
                result = subprocess.run([self.binary, '--title-sound', spoken, catalog])
                self.assertEqual(result.returncode, expected)

    def test_exact_song_credits(self):
        rows = self.search('song', '晴天', '周杰伦 - 晴天', '《晴天》（周杰倫）',
                           '【晴天 | 官方MV】周杰伦', '【晴天｜官方mv】周杰倫')
        self.assertEqual([row[0] for row in rows],
                         [f'bilibili:BV{i:010}' for i in (3, 4, 1, 2)])
        self.assertTrue(all(row[3:6] == ['晴天', '周杰伦', 'full'] for row in rows))

    def test_exact_credit_and_track_can_both_contain_possessives(self):
        title = '加了你的微信你不理我'
        rows = self.search('song', title,
                           f'你的大表哥曲甲 // {title}', f'其他歌手 // {title}',
                           '你的大表哥曲甲 // 微信你不理我', artist='你的大表哥曲甲')
        self.assertEqual([row[3:5] for row in rows], [[title, '你的大表哥曲甲']])

    def test_numeric_song_title_is_exact_and_preserves_artist_filter(self):
        rows = self.search('song', '一千零一夜', '邰正宵《1001夜》官方MV', '邰正宵 - １００１夜',
                           '刘德华《1001夜》官方MV', '邰正宵《1002夜》官方MV', artist='邰正宵')
        self.assertEqual([row[0] for row in rows], ['bilibili:BV0000000001', 'bilibili:BV0000000002'])
        self.assertTrue(all(row[3:6] == ['一千零一夜', '邰正宵', 'full'] for row in rows))
        self.assertEqual(subprocess.check_output([self.binary, '--title-hanzi', '17歲']).decode().strip(), '十七岁')

    def test_artist_list_keeps_only_credited_studio_tracks(self):
        rows = self.search('artist', '', '【晴天 | 官方MV】周杰伦', '【花海｜官方mv】周杰倫',
                           '【江南 | 官方MV】林俊杰 推荐给周杰伦歌迷',
                           '【稻香】周杰伦【花海 | 官方MV】其他人',
                           '【夜曲 | 官方MV】周杰伦 现场版',
                           '【简单爱 | 官方MV】周杰伦 翻唱',
                           '【东风破 | 官方MV】周杰伦 试听')
        self.assertEqual([row[3] for row in rows], ['晴天', '花海'])

    def test_album_requires_exact_release_and_uses_verified_parts(self):
        album = '最伟大的作品'
        search = [
            dict(bvid='BV0000000001', typename='MV', duration='52:01',
                 title='周杰伦《最伟大的作品》专辑官方MV'),
            dict(bvid='BV0000000002', typename='MV', duration='4:03',
                 title='周杰伦《爷爷泡的茶》MV', tag=album),
            dict(bvid='BV0000000003', typename='MV', duration='43:01',
                 title='周杰伦《叶惠美》专辑', tag=album),
            dict(bvid='BV0000000004', typename='MV', duration='50:01',
                 title='其他歌手《最伟大的作品》专辑'),
        ]
        def parse(args, data):
            return subprocess.check_output([self.binary, *args],
                input=json.dumps({'code': 0, 'data': data}, ensure_ascii=False).encode()).decode().splitlines()

        self.assertEqual(parse(['album', album, '周杰伦'], {'result': search}),
                         ['BV0000000001\t周杰伦'])
        parts = [
            dict(cid=120, part='1-还在流浪', duration=266),
            dict(cid=42496887614, part='2-错过的烟火', duration=256),
            dict(cid=122, part='3-错过的烟火现场版', duration=256),
            dict(cid=123, part='4-错过的烟火', duration=90),
            dict(cid=124, part='专辑整轨', duration=3000),
        ]
        args = ['--album-parts', '错过的烟火', '周杰伦', 'BV0000000001']
        self.assertEqual(parse(args, parts), [
            'bilibili:BV0000000001.42496887614\t256000\t哔哩哔哩\t错过的烟火\t周杰伦\tfull\t'])
        args[1] = '爷爷泡的茶'
        self.assertEqual(parse(args, parts), [])
        args[1] = ''
        self.assertEqual([x.split('\t')[3] for x in parse(args, parts)], ['还在流浪', '错过的烟火'])
        self.assertEqual(parse(args, parts[1:2]), [])

    def test_mixed_playlist_shuffles_popular_distinct_tracks_and_excludes_previous_pick(self):
        names = ('周杰伦', '林俊杰', '孙燕姿', '陈奕迅', '邓紫棋')
        songs = ('晴天', '江南', '遇见', '十年', '光年之外')
        catalog = self.search('page-random', '',
            *(f'{artist}《{title}》官方MV' for artist,title in zip(names,songs)),
            '周杰倫《晴天》官方MV', '孙燕姿《遇见》现场', artist='')
        self.assertEqual(len(catalog), 6)
        self.assertTrue(set(names) <= {row[4] for row in catalog})
        original = next(row for row in catalog if row[0].endswith('1'))
        data = ''.join('\t'.join(row)+'\n' for row in catalog).encode()
        def mix(seed):
            result = subprocess.run([self.binary, '--mix', str(seed), '\t'.join(original[:7])],
                                    input=data, capture_output=True, check=True)
            return [line.split('\t') for line in result.stdout.decode().splitlines()]
        first = mix(1)
        self.assertEqual({row[3] for row in first}, set(songs[1:]))
        self.assertGreater(len({mix(seed)[0][3] for seed in range(1, 25)}), 1)
        self.assertGreater(len({tuple(row[3] for row in mix(seed)) for seed in range(1, 25)}), 2)
        older = next(row for row in catalog if row[0].endswith('2'))
        history = '\n'.join('\t'.join(row[:7]) for row in (original, older))
        for seed in range(4):
            mixed = subprocess.run([self.binary, '--mix', str(seed), history],input=data,
                                   capture_output=True,check=True).stdout.decode().splitlines()
            self.assertNotIn(mixed[0].split('\t')[3], ('晴天','江南'))

    def test_artist_shuffle_keeps_requested_title_first_and_reshuffles_cached_tail(self):
        songs = ('稻香','晴天','夜曲','枫','简单爱','花海')
        catalog = self.search('page-artist','',
                              *(f'【{title} | 官方MV】周杰伦' for title in songs))
        fixed = next(row for row in catalog if row[3]=='稻香')[:7]
        data = ''.join('\t'.join(row)+'\n' for row in [fixed,*catalog]).encode()
        merged = subprocess.run([self.binary,'--merge-shuffle','20'],input=data,
                                capture_output=True,check=True).stdout
        titles = lambda rows: [line.split('\t')[3] for line in rows.decode().splitlines()]
        self.assertEqual(titles(merged)[0],'稻香')
        self.assertEqual(set(titles(merged)),set(songs))
        cached = subprocess.run([self.binary,'--shuffle-tail','45'],input=merged,
                                capture_output=True,check=True).stdout
        self.assertEqual(titles(cached)[0],'稻香')
        self.assertNotEqual(titles(cached),titles(merged))

    def test_artist_mv_credits_allow_description_after_the_performer(self):
        rows = self.search('artist', '', '【湘女多情 | 官方MV 】周杰伦 一幅古代工筆畫般',
                           '【太阳之子 | 官方MV】周杰倫 太陽，所到之處即帶來無限創意',
                           '【花海 | 官方MV】林俊杰 推荐给周杰伦',
                           '【稻香 | 官方MV】周杰伦歌迷 有新的翻唱',
                           '【江南 | 官方MV】推荐 周杰伦')
        self.assertEqual([row[3:6] for row in rows],
                         [['湘女多情', '周杰伦', 'full'], ['太阳之子', '周杰伦', 'full']])

    def test_soundtrack_request_matches_show_and_keeps_the_actual_title(self):
        rows = self.search('theme', '电视剧射雕英雄的主题曲',
                           '83版《射雕英雄传》主题曲《世间始终你好》',
                           '《神雕侠侣》主题曲《神话情话》',
                           '射雕英雄传 OST 主题曲《铁血丹心》演唱会', artist='')
        self.assertEqual([row[3] for row in rows], ['世间始终你好'])

    def test_open_ended_theme_excludes_compilations_and_keeps_matching_track(self):
        rows = self.search('theme', '嗨歌', '热血励志歌曲《我的天空》',
                           '高燃歌单合集《青春》', '现场演出《热血》', artist='')
        self.assertEqual([row[3] for row in rows], ['我的天空'])

    def test_exact_song_does_not_match_description_or_different_title(self):
        rows = self.search('song', '晴天', '【花海 | 官方MV】周杰伦', '【晴天 | 官方MV】周杰伦歌迷',
                           '《晴天》（其他人）致敬周杰伦', '周杰伦 - 不是晴天',
                           '【晴天 | 官方MV】周杰伦 LIVE')
        self.assertEqual(rows, [])

    def test_project_large_nested_response_and_validate_before_emitting(self):
        records = [dict(bvid=f'BV{i:010}', typename='MV', duration='4:26',
                        title=f'【歌曲{i} | 官方MV】周杰伦', play=i,
                        metadata=[{'title': '【伪造 | 官方MV】周杰伦', 'bvid': 'BV9999999999',
                                   'play': 10000, 'code': -1} for _ in range(20)])
                   for i in range(1, 21)]
        def encode(code):
            return json.dumps({'data': {'result': records}, 'code': code},
                              ensure_ascii=False).encode()
        def parse(data):
            return subprocess.run([self.binary, 'page-artist', '', '周杰伦'],
                                  input=data, capture_output=True)
        result = parse(encode(0))
        self.assertEqual(result.returncode, 0, result.stderr)
        rows = [line.split('	') for line in result.stdout.decode().splitlines()]
        self.assertEqual([(row[0], row[3]) for row in rows],
                         [(f'bilibili:BV{i:010}', f'歌曲{i}') for i in range(20, 0, -1)])
        for invalid in (encode(0)[:-1], encode(-1)):
            result = parse(invalid)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, b'')


    def test_merge_keeps_first_then_orders_unique_tracks_by_heat(self):
        def row(idx, title, heat=None):
            fields = [f'bilibili:BV{idx:010}', '266000', '哔哩哔哩', title, '周杰伦', 'full', '']
            if heat is not None:
                fields += [str(heat), '0']
            return '\t'.join(fields)

        lines = [row(1, '晴天'), row(501, '晴天', 9999), row(1, '冲突', 9998)]
        lines.extend(row(i, f'歌曲{i}', i) for i in range(2, 111))
        lines.append(row(502, '歌曲110', 10))
        result = subprocess.run([self.binary, '--merge'], input=('\n'.join(lines) + '\n').encode(),
                                capture_output=True, check=True)
        rows = [line.split('\t') for line in result.stdout.decode().splitlines()]
        self.assertEqual([r[3] for r in rows], ['晴天'] + [f'歌曲{i}' for i in range(110, 11, -1)])
        self.assertEqual(rows[1][0], 'bilibili:BV0000000110')

    def test_studio_filters_live_stage_remix_and_tags_across_modes(self):
        records = [
            dict(bvid='BV0000000001', typename='MV', duration='4:37',
                 title='李荣浩《年少有为》官方MV', tag='华语流行,MV'),
            dict(bvid='BV0000000002', typename='音乐现场', duration='4:20',
                 title='李荣浩《年少有为》', tag='音乐现场'),
            dict(bvid='BV0000000003', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》2024巡演直拍', tag='李荣浩'),
            dict(bvid='BV0000000004', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》', tag='演唱会现场,直拍'),
            dict(bvid='BV0000000005', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》跨年纯享版', tag='华语'),
            dict(bvid='BV0000000006', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》降调慢放版', tag='华语'),
            dict(bvid='BV0000000007', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》AI翻唱', tag='华语'),
            dict(bvid='BV0000000008', typename='音乐综合', duration='4:37',
                 title='李荣浩 - 年少有为 录音室原版', tag='华语流行'),
        ]
        result = subprocess.run([self.binary, 'song', '年少有为', '李荣浩'],
                                input=json.dumps({'code': 0, 'data': {'result': records}},
                                                 ensure_ascii=False).encode(),
                                stdout=subprocess.PIPE, check=True)
        rows = [line.split('\t') for line in result.stdout.decode().splitlines()]
        self.assertEqual([r[0] for r in rows], ['bilibili:BV0000000001', 'bilibili:BV0000000008'])

        # Theme mode must also reject 音乐现场 category and live/stage titles
        theme_records = [
            dict(bvid='BV0000000011', typename='音乐现场', duration='4:20',
                 title='李荣浩《年少有为》', tag='流行歌曲'),
            dict(bvid='BV0000000012', typename='音乐综合', duration='4:20',
                 title='李荣浩《年少有为》音乐节大合唱', tag='流行歌曲'),
            dict(bvid='BV0000000013', typename='MV', duration='4:37',
                 title='李荣浩《年少有为》官方MV', tag='华语流行'),
        ]
        theme_res = subprocess.run([self.binary, 'theme', '流行歌曲', ''],
                                   input=json.dumps({'code': 0, 'data': {'result': theme_records}},
                                                    ensure_ascii=False).encode(),
                                   stdout=subprocess.PIPE, check=True)
        theme_rows = [line.split('\t') for line in theme_res.stdout.decode().splitlines()]
        self.assertEqual([r[0] for r in theme_rows], ['bilibili:BV0000000013'])

        # Word-boundary check: "Alive" must not be false-rejected by "live"
        alive_rows = self.search('song', 'Alive', 'Sia - Alive 官方MV',
                                 'Sia - Alive (Live)', artist='Sia')
        self.assertEqual([r[0] for r in alive_rows], ['bilibili:BV0000000001'])

        # Vocal-style parenthesized note inside 《...》 & unparenthesized trailing credit
        mama_rows = self.search('song', '妈妈的话',
                                '弹棉花的小花《妈妈的话 (烟嗓版)》',
                                '弹棉花的小花《妈妈的话》现场版',
                                artist='弹棉花的小花')
        self.assertEqual([r[0] for r in mama_rows], ['bilibili:BV0000000001'])

        trailing_rows = self.search('song', '身骑白马',
                                    '【Hi-Res】《身骑白马》弹棉花的小花「我身骑白马走三关」动态歌词',
                                    artist='弹棉花的小花')
        self.assertEqual([r[0] for r in trailing_rows], ['bilibili:BV0000000001'])

        for scope_in, art_in, tit_in, exp_scope, exp_art, exp_tit in (
            ('song', '弹棉花', '小花的妈妈的话', 'song', '弹棉花的小花', '妈妈的话'),
            ('song', '弹棉花的小花', '妈妈的话', 'song', '弹棉花的小花', '妈妈的话'),
            ('song', '弹棉花的小花的妈妈', '话', 'song', '弹棉花的小花', '妈妈的话'),
            ('song', '房东', '猫的云烟成雨', 'song', '房东的猫', '云烟成雨'),
            ('song', '戴佩妮的你要', '爱', 'song', '戴佩妮', '你要的爱'),
            ('song', '妈妈', '话', 'search', '-', '妈妈的话'),
            ('song', '你', '答案', 'search', '-', '你的答案'),
            ('song', '挪威', '森林', 'search', '-', '挪威的森林'),
            ('song', '魔鬼中', '天使', 'search', '-', '魔鬼中的天使'),
            ('song', '梦中', '婚礼', 'search', '-', '梦中的婚礼'),
            ('song', '月光下', '凤尾竹', 'search', '-', '月光下的凤尾竹'),
            ('artist', '林俊杰的不为谁而作', '林俊杰的不为谁而作的歌', 'song', '林俊杰', '不为谁而作的歌'),
            ('artist', '房东的猫', '房东的猫的歌', 'artist', '房东的猫', '房东的猫的歌'),
        ):
            res = subprocess.run([self.binary, '--asr-normalize', '/nonexistent',
                                  scope_in, art_in, tit_in, '-'],
                                 capture_output=True, text=True)
            if (scope_in, art_in, tit_in) == (exp_scope, exp_art, exp_tit):
                self.assertEqual(res.returncode, 1, (scope_in, art_in, tit_in, res.stdout))
            else:
                self.assertEqual(res.returncode, 0, (scope_in, art_in, tit_in, res.stderr))
                cols = res.stdout.strip().split('\t')
                self.assertEqual((cols[0], cols[1], cols[2]), (exp_scope, exp_art, exp_tit), (art_in, tit_in, cols))

    def test_douyin_song_mp3_without_dash_audio(self):
        with tempfile.TemporaryDirectory() as tmp:
            exe = Path(tmp) / 'douyin-helper'
            src = Path(__file__).resolve().parents[1] / 'runtime/music-provider/douyin/douyin-helper.c'
            subprocess.run([os.environ.get('CC', 'cc'), '-O2', '-o', exe, src], check=True)
            def hit(aid, seconds=171, singer='弹棉花的小花', host='audio.douyinstatic.com', video=171805):
                return {'aweme_info': {'aweme_id': str(aid), 'desc': '妈妈的话 - ' + singer,
                        'music': {'duration': seconds, 'play_url': {'url_list': [
                            'https://' + host + '/ies-music/test.mp3']}},
                        'video': {'duration': video}}}
            data = [hit(101), hit(102, 15), hit(103, singer='其他歌手'), hit(104,host='invalid.example'),
                    hit(105, 150),hit(106,video=14000)]
            result = subprocess.run([exe,'parse-search','song','妈妈的话','弹棉花的小花',tmp],
                input=json.dumps({'status_code':0,'data':data},ensure_ascii=False),text=True,
                capture_output=True,check=True)
            self.assertEqual(len(result.stdout.splitlines()),1)
            self.assertEqual(result.stdout.split('\t')[:5],['douyin-aac:101','171000','抖音','妈妈的话','弹棉花的小花'])
            self.assertIn('test.mp3',(Path(tmp)/'dy-aac-101').read_text())

    def test_douyin_helper_filters_live_and_prefers_studio_original(self):
        runtime = Path(__file__).resolve().parents[1] / 'runtime'
        with tempfile.TemporaryDirectory() as tmp:
            dy_bin = Path(tmp) / 'douyin-helper'
            subprocess.run([os.environ.get('CC', 'cc'), '-O2', '-Wall', '-Wextra',
                            '-o', str(dy_bin),
                            str(runtime / 'music-provider/douyin/douyin-helper.c')], check=True)

            def aweme(aid, desc, mtitle, mauthor, author, bitrate=128000):
                return {
                    'aweme_info': {
                        'aweme_id': aid,
                        'desc': desc,
                        'author': {'nickname': author},
                        'music': {'id_str': '900001', 'title': mtitle, 'author': mauthor, 'duration': 260},
                        'video': {
                            'duration': 260000,
                            'bit_rate_audio': [{
                                'audio_meta': {
                                    'bitrate': bitrate,
                                    'url_list': {'main_url': f'https://v11-weba.douyinvod.com/test/{aid}.m4a'},
                                }
                            }],
                        },
                    }
                }

            payload = {
                'status_code': 0,
                'data': [
                    aweme('7630298043485835771', '李荣浩 年少有为 2024演唱会现场完整版 #李荣浩',
                          '年少有为(Live)', '李荣浩', '演出直拍'),
                    aweme('7630298043485835772', '李荣浩 年少有为 跨年晚会纯享版',
                          '年少有为', '李荣浩', '音乐精选'),
                    aweme('7630298043485835773', '李荣浩 年少有为 降调慢放完整版',
                          '年少有为', '李荣浩', '网抑云'),
                    aweme('7630298043485835774', '李荣浩 年少有为 吉他翻唱完整版',
                          '年少有为', '路人', '路人'),
                    aweme('7630298043485835775', '李荣浩《年少有为》完整版',
                          'xxx创作的原声', '搬运号', '搬运号', bitrate=64000),
                    aweme('7630298043485835776', '李荣浩《年少有为》官方原版录音室完整版',
                          '年少有为', '李荣浩', '华纳音乐', bitrate=192000),
                ],
            }
            res = subprocess.run([dy_bin, 'parse-search', 'song', '年少有为', '李荣浩', tmp],
                                 input=json.dumps(payload, ensure_ascii=False).encode(),
                                 capture_output=True, check=True)
            rows = [line.split('\t') for line in res.stdout.decode().splitlines()]
            self.assertEqual([r[0] for r in rows], [
                'douyin-aac:7630298043485835776',
                'douyin-aac:7630298043485835775',
            ])


if __name__ == '__main__':
    unittest.main()
