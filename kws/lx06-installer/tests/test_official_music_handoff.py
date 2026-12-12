"""Test the actual router reply and launch permit with an isolated Keeper."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
FIXTURE = r'''
#define _GNU_SOURCE
#include "keeper_client.h"
#include "official-router-protocol.h"
#include <assert.h>
#include <sys/wait.h>
#define FIX_SCRIPT "renamed-provider.sh"
#define FIX_META "#!/bin/sh\n# LX06-RUN: root\n# LX06-OFFICIAL-MUSIC: 1\n# LX06-OFFICIAL-MUSIC-READY: fixture\n"
static int launches, reject, delayed;
static char launched_token[160];
static int fake_keeper(const struct lk_request *req, struct lk_reply *reply, int timeout) {
    assert(timeout==OR_MUSIC_KEEPER_MS);
    assert(req->action==LK_START && req->argc==5);
    assert(!strcmp(req->name,FIX_SCRIPT));
    assert(!strcmp(req->argv[2],"--official-music"));
    assert(!strcmp(req->argv[3],"播放晴天")||!strcmp(req->argv[3],"@lx06:|晴天|")||
           !strcmp(req->argv[3],"stop"));
    assert(!strncmp(req->argv[4],"fixture-1:",10));
    assert(strlen(req->argv[4])<sizeof(launched_token));
    strcpy(launched_token,req->argv[4]);
    ++launches;
    if(delayed) {
        /* Exercise a launch beyond both previous deadlines. */
        assert(timeout>285 && OR_MUSIC_REPLY_MS>timeout);
        usleep(285000);
    }
    if(reject==ETIMEDOUT)usleep(timeout*1000);
    if(reject==EBUSY){reply->magic=LK_MAGIC;reply->error=reject;}
    errno=reject;
    return reject?-1:0;
}
#define lk_call fake_keeper
#define OR_TEST
#include "official-router.c"
static void write_file(const char *path,const char *value) {
    FILE *f=fopen(path,"w");assert(f);
    assert(fputs(value,f)>=0 && !fclose(f));
}
static void recognize_word(const char *final,const char *word) {
    char buf[512];
    int n=snprintf(buf,sizeof(buf),"{\"header\":{\"namespace\":\"SpeechRecognizer\","
        "\"name\":\"RecognizeResult\",\"dialog_id\":\"fixture-1\"},"
        "\"payload\":{\"is_final\":%s,\"results\":[{\"text\":\"%s\"}]}}",final,word);
    assert(n>0 && n<(int)sizeof(buf));instruction(buf,n);
}
static void recognize(const char *final) {recognize_word(final,"播放晴天");}
enum { NORMAL, NO_ACK, DISCONNECT, REPLACE_WAKE, REMOVE_PENDING, REBIND, LOSE_COMMIT_REPLY, EXPECT_NATIVE,
       REMOVE_PROVIDER, REPLACE_PROVIDER, REMOVE_ACCOUNT, ADD_PROVIDER, EXPECT_RESELECT_UNAVAILABLE };
static int request(int listener,const char *id,int behavior) {
    pid_t child=fork();assert(child>=0);
    if(child) {
        if(behavior==LOSE_COMMIT_REPLY) {
            int fd=accept(listener,NULL,NULL);assert(fd>=0);
            struct or_query q;assert(recv(fd,&q,sizeof(q),0)==sizeof(q)&&q.action==OR_MUSIC);
            struct or_reply ready={OR_MAGIC,1};assert(send(fd,&ready,sizeof(ready),0)==sizeof(ready));
            uint32_t ack;assert(recv(fd,&ack,sizeof(ack),0)==sizeof(ack)&&ack==OR_MUSIC_ACK);
            close(fd);
        } else query(listener);
        int status;
        assert(waitpid(child,&status,0)==child&&WIFEXITED(status));
        return WEXITSTATUS(status);
    }
    close(listener);
    struct or_query q={.magic=OR_MAGIC,.action=OR_MUSIC};strcpy(q.dialog,id);
    if(behavior==EXPECT_RESELECT_UNAVAILABLE) {
        assert(or_call(&q)==OR_MUSIC_RESELECT_UNAVAILABLE);
        _exit(0);
    }
    if(behavior==NORMAL||behavior==EXPECT_NATIVE||behavior==LOSE_COMMIT_REPLY) {
        int result=or_call(&q);
        assert(result==0||result==1||result==OR_CANCELED_MEDIA);
        if(behavior==EXPECT_NATIVE)assert(!result);
        _exit(result!=0);
    }
    int fd=socket(AF_UNIX,SOCK_SEQPACKET,0);assert(fd>=0);
    struct sockaddr_un sa={.sun_family=AF_UNIX,.sun_path=OR_SOCKET};
    assert(!connect(fd,(void *)&sa,sizeof(sa)));
    assert(send(fd,&q,sizeof(q),0)==sizeof(q));
    struct or_reply r;
    assert(recv(fd,&r,sizeof(r),0)==sizeof(r)&&r.magic==OR_MAGIC&&r.blocked==1);
    assert(access(OR_MUSIC_PERMIT,F_OK)<0 && access(OR_MUSIC_PERMIT ".new",F_OK)==0);
    if(behavior==DISCONNECT){close(fd);_exit(0);}
    if(behavior==NO_ACK){assert(recv(fd,&r,sizeof(r),0)==0);close(fd);_exit(0);}
    if(behavior==REPLACE_WAKE)write_file(OR_NATIVE,"official 2 2\n");
    if(behavior==REBIND)write_file(LX06_OFFICIAL_BIND_PATH,"other.sh\n");
    if(behavior==REMOVE_PENDING)assert(!unlink(OR_MUSIC_PERMIT ".new"));
    if(behavior==REMOVE_PROVIDER)assert(!unlink(OR_APPS "/" FIX_SCRIPT));
    if(behavior==REPLACE_PROVIDER) {
        write_file(OR_APPS "/.new",FIX_META "# replaced\n");
        assert(!rename(OR_APPS "/.new",OR_APPS "/" FIX_SCRIPT));
    }
    if(behavior==REMOVE_ACCOUNT)assert(!unlink(OR_MUSIC_READY_DIR "/fixture"));
    if(behavior==ADD_PROVIDER)write_file(OR_APPS "/second.sh",FIX_META);
    uint32_t ack=OR_MUSIC_ACK;
    assert(send(fd,&ack,sizeof(ack),0)==sizeof(ack));
    assert(recv(fd,&r,sizeof(r),0)==sizeof(r)&&r.magic==OR_MAGIC&&!r.blocked);
    close(fd);_exit(0);
}
static int media_request(int listener,unsigned action,const char *id) {
    pid_t child=fork();assert(child>=0);
    if(!child) {
        close(listener);
        struct or_query q={.magic=OR_MAGIC,.action=action};
        strcpy(q.dialog,id);
        if(action==OR_MUSIC_CONTROL)strcpy(q.url,"play");
        int result=or_call(&q);assert(result>=0);
        _exit(result);
    }
    query(listener);
    int status;
    assert(waitpid(child,&status,0)==child&&WIFEXITED(status));
    return WEXITSTATUS(status);
}
int main(int argc,char **argv) {
    assert(argc==2);
    if(!strcmp(argv[1],"vocabulary")) {
        static const char *const titles[] = {
            "我要听周杰伦的歌", "播放周杰伦的歌", "来首晴天", "播放江南",
            "来一首嗨歌", "播放睡眠的歌", "播放利于睡眠的歌", "我要听十年",
            "给我播放林俊杰的江南", "来首周杰伦的歌", "播放晴天",
            "放首李雨婷的故事停在花开那天深情版",
        };
        static const char *const modes[] = {
            "单曲循环", "取消单曲循环", "顺序播放", "按顺序播放", "随机播放",
        };
        static const char *const controls[][2] = {
            {"下一首", "next"}, {"播放下一首", "next"}, {"切歌", "next"}, {"换一首", "next"},
            {"再播放一次", "replay"}, {"重播", "replay"}, {"上一首", "previous"},
            {"播放上一首", "previous"}, {"播放上一首歌", "previous"},
            {"结束播放", "stop"}, {"闭嘴", "stop"}, {"停止播放", "stop"}, {"别放了", "stop"},
            {"退出音乐播放", "stop"}, {"不要放音乐了", "stop"}, {"音乐停止", "stop"},
        };
        for(size_t i=0;i<sizeof(titles)/sizeof(*titles);++i)assert(music_phrase(titles[i]));
        for(size_t i=0;i<sizeof(modes)/sizeof(*modes);++i)assert(music_mode_phrase(modes[i]));
        for(size_t i=0;i<sizeof(controls)/sizeof(*controls);++i) {
            const char *action=lx06_music_control(controls[i][0]);
            assert(action&&!strcmp(action,controls[i][1]));
        }
        assert(!music_phrase("放首白雪公主的故事"));
        assert(!music_phrase("我想听新闻")&&!lx06_music_control("播放下一首这首歌"));
        assert(music_explicit_pick("我要听林俊杰的江南") && music_explicit_pick("给我播放晴天"));
        assert(!music_explicit_pick("来点笑话") && !music_explicit_pick("现在几点"));
        return 0;
    }
    umask(077);
    assert(!mkdir(OR_APPS,0700));
    assert(!mkdir(OR_MUSIC_READY_DIR,0700));
    if(strcmp(argv[1],"absent"))write_file(OR_APPS "/" FIX_SCRIPT,FIX_META);
    int configured=!strcmp(argv[1],"configured-keeper-reject")||
        !strcmp(argv[1],"configured-keeper-expired");
    if(configured)
        write_file(OR_APPS "/" FIX_SCRIPT,FIX_META "# LX06-MUSIC-MCP-CHANNEL: 1\n");
    if(!strcmp(argv[1],"ambiguous"))write_file(OR_APPS "/second.sh",FIX_META);
    if(!strcmp(argv[1],"invalid-marker"))write_file(OR_APPS "/" FIX_SCRIPT,FIX_META "# LX06-OFFICIAL-MUSIC-READY: ../fixture\n");
    if(strcmp(argv[1],"no-account"))write_file(OR_MUSIC_READY_DIR "/fixture","test\n");
    if(!strcmp(argv[1],"configured-switch")) {
        write_file(OR_APPS "/" FIX_SCRIPT,FIX_META "# LX06-MUSIC-MCP-CHANNEL: 1\n");
        static const char *const controls[][2] = {
            {"下一首歌", "next"}, {"播放下一首歌", "next"}, {"换首歌", "next"},
            {"上一首歌", "previous"}, {"播放上一首歌", "previous"},
        };
        char query[257];
        const char *action;
        for(size_t i=0;i<sizeof(controls)/sizeof(*controls);++i) {
            assert(configured_official_music(controls[i][0],query,&action)==1);
            assert(action&&!strcmp(action,controls[i][1]));
        }
        assert(configured_official_music("播放下一首歌专辑",query,&action)==1);
        assert(!action&&!strcmp(query,"@lx06:||下一首歌"));
        static const char *const speech[][3] = {
            {"播放周杰伦的最后的战役", "周杰伦的最后的战役", "@lx06:周杰伦|最后的战役|"},
            {"要听幸福降临", "幸福降临", "@lx06:|幸福降临|"},
            {"播放最后的战役", "最后的战役", "@lx06:最后|战役|"},
            {"播放最后的战役这首歌这首歌的歌名叫最后的战役", "最后的战役", NULL},
            {"播放梅艳芳的女人花", "梅艳芳的女人花", NULL},
            {"播放周杰伦的专辑叶惠美", "叶惠美", NULL},
        };
        for(size_t i=0;i<sizeof(speech)/sizeof(*speech);++i) {
            struct observation obs={0};
            char announced[128];
            strcpy(obs.music_word,speech[i][0]);
            assert(configured_official_music(speech[i][0],obs.music_query,&action)==1);
            assert(!action&&!strcmp(music_announcement_label(&obs,announced),speech[i][1]));
            if(speech[i][2])assert(!strcmp(obs.music_query,speech[i][2]));
        }
        assert(!mkdir(LX06_SETTINGS_DIR,0700));
        write_file(LX06_SETTINGS_DIR "/" FIX_SCRIPT ".json","{\"official_music\":\"false\"}\n");
        struct music_provider provider;
        assert(!select_music_provider(&provider));
        assert(!configured_official_music("播放晴天",query,&action));
        write_file(LX06_SETTINGS_DIR "/" FIX_SCRIPT ".json","{\"official_music\":\"true\"}\n");
        assert(select_music_provider(&provider));
        assert(configured_official_music("播放晴天",query,&action)==1);
        return 0;
    }
    if(!strcmp(argv[1],"unsafe-account"))assert(!chmod(OR_MUSIC_READY_DIR "/fixture",0644));
    if(strcmp(argv[1],"no-wake"))write_file(OR_NATIVE,"official 1 1\n");
    if(!strcmp(argv[1],"bound"))write_file(LX06_OFFICIAL_BIND_PATH,"other.sh\n");
    int listener=socket(AF_UNIX,SOCK_SEQPACKET,0);assert(listener>=0);
    struct sockaddr_un sa={.sun_family=AF_UNIX,.sun_path=OR_SOCKET};
    assert(!bind(listener,(void *)&sa,sizeof(sa)) && !listen(listener,2));
    recognize("false");assert(request(listener,"fixture-1",0)==0 && launches==0);
    if(!strcmp(argv[1],"lost-commit-reply")) {
        assert(request(listener,"fixture-1",LOSE_COMMIT_REPLY)==1);
        close(listener);return 0;
    }
    if(!strncmp(argv[1],"lease-",6)) {
        recognize("true");
        struct music_provider provider;
        char token[160];
        struct observation *obs=accept_music("fixture-1",token,&provider,1);
        assert(obs&&prepare_music(token));
        int lease=lx06_session_take_idle();
        assert(lease>=0);
        int transient=!strcmp(argv[1],"lease-transient");
        pid_t child=fork();assert(child>=0);
        if(!child) {
            if(!strcmp(argv[1],"lease-new-wake"))write_file(OR_NATIVE,"official 3 3\n");
            if(strcmp(argv[1],"lease-held")){usleep(12000);flock(lease,LOCK_UN);}
            _exit(0);
        }
        assert(commit_music(obs,&provider)==transient);
        assert(obs->music_claimed==transient&&launches==1);
        assert((!access(OR_MUSIC_PERMIT,F_OK))==transient);
        assert(access(OR_MUSIC_PERMIT ".new",F_OK)<0);
        waitpid(child,NULL,0);close(lease);close(listener);return 0;
    }
    int log_control=!strcmp(argv[1],"log-control");
    int log_pick=!strcmp(argv[1],"managed-log-pick");
    if(log_control||log_pick) {
        write_file(OR_MUSIC_SLOT,"a\n");
        char ticks[32];FILE *stat=fopen("/proc/self/stat","r");assert(stat);
        long pid;assert(fscanf(stat,"%ld",&pid)==1&&pid==getpid());
        int c;while((c=fgetc(stat))!=')'&&c!=EOF){}assert(c==')');
        for(int i=3;i<=22;i++)assert(fscanf(stat,"%31s",ticks)==1);
        fclose(stat);
        char marker[64];snprintf(marker,sizeof(marker),"%ld %s\n",pid,ticks);
        write_file(OR_GATE_PID,marker);
        recognize_word("true",log_control?"停止播放":"播放晴天");
    } else recognize("true");
    assert(request(listener,"other-dialog",0)==0 && launches==(log_control||log_pick));
    if(!strcmp(argv[1],"other-wake"))write_file(OR_NATIVE,"official 2 2\n");
    reject=!strcmp(argv[1],"keeper-reject")?EBUSY:(!strcmp(argv[1],"keeper-timeout")?ETIMEDOUT:0);
    delayed=!strcmp(argv[1],"slow-keeper");
    int blocked_file=!strcmp(argv[1],"permit-fails");
    if(blocked_file)assert(!mkdir(OR_MUSIC_PERMIT,0700));
    if(!strcmp(argv[1],"success")||delayed||log_control||log_pick) {
        assert(request(listener,"fixture-1",0)==1 && launches==1);
        char value[162];FILE *f=fopen(OR_MUSIC_PERMIT,"r");assert(f);
        assert(fgets(value,sizeof(value),f));fclose(f);
        assert(value[strlen(value)-1]=='\n');value[strlen(value)-1]=0;
        assert(!strcmp(value,launched_token));
        assert(!unlink(OR_MUSIC_PERMIT));
        assert(request(listener,"fixture-1",0)==1 && launches==1);
        assert(media_request(listener,OR_MEDIA_WITHOUT_DIALOG,"")==!log_control);
        if(!log_control) {
            media_claim.until=0;
            assert(media_request(listener,OR_MEDIA_WITHOUT_DIALOG,"")==0);
            claim_untagged_media("fixture-1",observations[0].marker);
            const char next[]="{\"header\":{\"namespace\":\"SpeechRecognizer\","
                "\"name\":\"RecognizeResult\",\"dialog_id\":\"follow-up\"},\"payload\":{}}";
            instruction(next,sizeof(next)-1);
            assert(media_request(listener,OR_MEDIA_WITHOUT_DIALOG,"")==0);
            claim_untagged_media("fixture-1",observations[0].marker);
        }
        write_file(OR_NATIVE,"official 2 2\n");
        assert(media_request(listener,OR_MEDIA_WITHOUT_DIALOG,"")==0);
        assert(request(listener,"fixture-1",0)==1 && launches==1);
        assert(request(listener,"other-dialog",EXPECT_NATIVE)==0);
        observations[0].at-=31000;
        if(log_control) {
            assert(request(listener,"fixture-1",EXPECT_NATIVE)==0);
        } else {
            assert(request(listener,"fixture-1",NORMAL)==1);
            assert(media_request(listener,OR_PLAY,"fixture-1")==1);
            assert(media_request(listener,OR_STOCK_SPEECH,"fixture-1")==OR_CANCELED_MEDIA);
            assert(media_request(listener,OR_MUSIC_CONTROL,"fixture-1")==1);
            assert(media_request(listener,OR_PLAY,"other-dialog")==0);
            dialog_count=0;
            load_canceled();
            assert(media_request(listener,OR_PLAY,"fixture-1")==1);
        }
        assert(launches==1);
    } else if(!strcmp(argv[1],"managed-keeper-reject")||configured) {
        if(!configured) write_file(OR_MUSIC_SLOT,"a\n");
        else assert(observations[0].music_configured && access(OR_MUSIC_SLOT,F_OK)<0);
        reject=EBUSY;
        assert(!request(listener,"fixture-1",EXPECT_RESELECT_UNAVAILABLE));
        assert(!request(listener,"fixture-1",EXPECT_RESELECT_UNAVAILABLE));
        assert(launches==1 && !observations[0].music_claimed);
        assert(access(OR_MUSIC_PERMIT,F_OK)<0);
        {
            assert(!strcmp(pending_music.id,"fixture-1"));
            assert(pending_music.deadline-lk_now_ms()>3000);
            pending_music.next=0;
            retry_music();
            assert(launches==2 && !observations[0].music_claimed);
            launches=1;
            reject=0;
            pending_music.next=0;
            if(!strcmp(argv[1],"configured-keeper-expired")) {
                pending_music.deadline=0;
                retry_music();
                assert(launches==1&&!observations[0].music_claimed&&pending_music.id[0]==0);
                assert(!request(listener,"fixture-1",EXPECT_RESELECT_UNAVAILABLE));
                assert(launches==1&&pending_music.id[0]==0);
            } else {
                retry_music();
                assert(launches==2&&observations[0].music_claimed&&pending_music.id[0]==0);
                assert(request(listener,"fixture-1",NORMAL)==1);
            }
            close(listener);return 0;
        }
        assert(!unlink(OR_APPS "/" FIX_SCRIPT));
        assert(!request(listener,"fixture-1",EXPECT_NATIVE));
    } else {
        int behavior=EXPECT_NATIVE;
        if(!strcmp(argv[1],"disconnect"))behavior=DISCONNECT;
        if(!strcmp(argv[1],"no-ack"))behavior=NO_ACK;
        if(!strcmp(argv[1],"wake-during-ack"))behavior=REPLACE_WAKE;
        if(!strcmp(argv[1],"commit-fails"))behavior=REMOVE_PENDING;
        if(!strcmp(argv[1],"rebind-during-ack"))behavior=REBIND;
        if(!strcmp(argv[1],"uninstall-during-ack"))behavior=REMOVE_PROVIDER;
        if(!strcmp(argv[1],"replace-during-ack"))behavior=REPLACE_PROVIDER;
        if(!strcmp(argv[1],"logout-during-ack"))behavior=REMOVE_ACCOUNT;
        if(!strcmp(argv[1],"conflict-during-ack"))behavior=ADD_PROVIDER;
        assert(!request(listener,"fixture-1",behavior));
        assert(!request(listener,"fixture-1",EXPECT_NATIVE));
        assert(launches==(reject||blocked_file||behavior!=EXPECT_NATIVE));
        assert(!observations[0].music_claimed);
        assert(media_request(listener,OR_PLAY,"fixture-1")==0);
        assert(access(OR_MUSIC_PERMIT ".new",F_OK)<0);
        if(!blocked_file)assert(access(OR_MUSIC_PERMIT,F_OK)<0);
    }
    close(listener);
    return 0;
}
'''


@unittest.skipUnless(os.name == 'posix' and os.geteuid() == 0,
                     'the router validates root peer and file ownership')
class OfficialMusicHandoff(unittest.TestCase):
    def test_reply_and_permit(self):
        for case in ('lease-transient','lease-held','lease-new-wake','vocabulary', 'configured-switch', 'success', 'slow-keeper', 'bound', 'no-account', 'no-wake', 'other-wake',
                     'keeper-reject', 'managed-keeper-reject', 'configured-keeper-reject', 'configured-keeper-expired', 'keeper-timeout', 'permit-fails', 'disconnect',
                     'no-ack', 'wake-during-ack', 'commit-fails', 'log-control', 'managed-log-pick',
                     'lost-commit-reply', 'rebind-during-ack', 'absent', 'ambiguous',
                     'invalid-marker', 'unsafe-account', 'uninstall-during-ack',
                     'replace-during-ack', 'logout-during-ack', 'conflict-during-ack'):
            with self.subTest(case=case), tempfile.TemporaryDirectory(prefix='lx-or-') as d:
                tmp = Path(d)
                src = tmp / 'fixture.c'
                src.write_text(FIXTURE, encoding='utf8')
                paths = {'OR_SOCKET': 'sock', 'OR_NATIVE': 'wake', 'OR_LOG': 'log',
                         'OR_APPS': 'apps', 'OR_MUSIC_PERMIT': 'permit', 'OR_MUSIC_READY_DIR': 'accounts',
                         'OR_MUSIC_SLOT': 'slot', 'OR_GATE_PID': 'gate', 'OR_NOTE': 'note',
                         'OR_CANCELED': 'canceled',
                         'LX06_SCRIPT_POLICY_DIR': 'policy', 'LX06_OFFICIAL_BIND_PATH': 'binding',
                         'LX06_OFFICIAL_SWITCH_PATH': 'switch', 'LX06_SESSION_FILE': 'session',
                         'LX06_SETTINGS_DIR': 'settings'}
                exe = tmp / 'fixture'
                p = subprocess.run(['cc', '-std=gnu11', '-O1', '-I', str(ROOT/'hooks/xiaoai'),
                                    '-I', str(ROOT/'hooks/robust'),
                                    *(f'-D{k}="{tmp/v}"' for k, v in paths.items()), str(src),
                                    str(ROOT/'runtime/doubao/src/json.c'), '-o', str(exe)],
                                   capture_output=True, text=True, timeout=15)
                self.assertEqual(p.returncode, 0, p.stderr)
                p = subprocess.run([str(exe), case], cwd=tmp, capture_output=True, text=True, timeout=4)
                self.assertEqual(p.returncode, 0, p.stderr)

    def test_worker_requires_its_own_committed_permit(self):
        path = ROOT / 'runtime/model-adapter/online_music_mcp.sh'
        source = path.read_bytes()
        self.assertNotIn(b'\r', source)
        self.assertEqual(subprocess.run(['sh', '-n', path], timeout=4).returncode, 0)
        with tempfile.TemporaryDirectory(prefix='lx-ow-') as d:
            tmp = Path(d)
            permit = tmp / 'permit'
            script = tmp / 'script.sh'
            # Keep the real launch guard; observe the dispatch boundary without a player.
            script.write_text(source.decode().replace('/tmp/lx06-official-music-permit', str(permit))
                              .split('case "${1:-}" in\n    --uninstall)', 1)[0]
                              + '\nprintf "dispatch %s|%s|%s\\n" "$1" "$2" "$3"\n', encoding='utf8')
            for token in (None, 'other', 'test:1:2:3'):
                with self.subTest(token=token):
                    if token is not None:
                        permit.write_text(token + '\n', encoding='utf8')
                    p = subprocess.run(['sh', script, '--official-music', '播放晴天', 'test:1:2:3'],
                                       capture_output=True, text=True, timeout=4)
                    self.assertEqual(p.returncode, 0, p.stderr)
                    if token == 'test:1:2:3':
                        self.assertEqual(p.stdout.strip(), 'dispatch --music-mcp|play|播放晴天')
                        self.assertFalse(permit.exists())
                    else:
                        self.assertEqual(p.stdout, '')
                        self.assertIn('no matching permit', p.stderr)
                        self.assertEqual(permit.exists(), token is not None)


if __name__ == '__main__':
    unittest.main()
