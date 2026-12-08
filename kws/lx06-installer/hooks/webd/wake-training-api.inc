#define WW_TRAIN_JOB "/tmp/lx06-training-job"
#define WW_TRAIN_ID WW_TRAIN_JOB "/id"
#define WW_TRAIN_STATE WW_TRAIN_JOB "/state"
#define WW_TRAIN_NEXT WW_TRAIN_JOB "/next"
#define WW_TRAIN_CANCEL WW_TRAIN_JOB "/cancel"
#define WW_TRAIN_DECISION WW_TRAIN_JOB "/decision"

static int ww_train_id_valid(const char *id) {
  return id && strlen(id)==32 && strspn(id,"0123456789abcdef")==32;
}

static int ww_train_read(const char *path, char *out, size_t capacity) {
  int file=open(path,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
  if (file<0) return -1;
  ssize_t n=read(file,out,capacity-1);
  close(file);
  if (n<1) return -1;
  out[n]=0;
  return 0;
}

static int ww_train_write(const char *path, const char *value) {
  int file=open(path,O_WRONLY|O_TRUNC|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0600);
  if (file<0) return -1;
  int failed=wake_log_write_all(file,value,strlen(value));
  if (close(file) || failed) return -1;
  return 0;
}

static void ww_train_state(const char *value) {
  if (!ww_train_write(WW_TRAIN_NEXT,value)) (void)rename(WW_TRAIN_NEXT,WW_TRAIN_STATE);
}

static int ww_train_record(const char *word) {
  char raw_name[]="/tmp/lx06-training-raw.XXXXXX";
  int raw=mkstemp(raw_name);
  if (raw<0) return 20;
  int code=ww_sample_worker("/usr/lib/lx06/wake-training.sh",raw_name,word,"positive");
  unlink(raw_name);
  unsigned char *pcm=NULL;
  size_t bytes=0;
  if (!code) {
    pcm=malloc(128000);
    ssize_t n=pcm ? pread(raw,pcm,128000,0) : -1;
    if (n<32000 || (n&1)) code=21;
    else {
      bytes=(size_t)n;
      unsigned voiced=0;
      for (size_t i=0;i<bytes;i+=2) {
        int sample=(int16_t)((unsigned)pcm[i] | (unsigned)pcm[i+1]<<8);
        if (sample>320 || sample<-320) ++voiced;
      }
      if (voiced<160) code=21;
    }
  }
  close(raw);
  if (!code) {
    char name[]="/tmp/lx06-training-wav.XXXXXX";
    int output=mkstemp(name);
    if (output<0) code=20;
    else {
      unsigned char wav[44];
      ww_log_wav_header(wav, (uint32_t)bytes);
      int failed=wake_log_write_all(output,wav,sizeof wav) || wake_log_write_all(output,pcm,bytes);
      if (close(output) || failed) code=20;
      else if (mkdir(WW_TRAIN_DECISION,0700)) code=errno==EEXIST ? 22 : 20;
      else {
        ww_train_state("uploading");
        code=ww_sample_worker("/usr/lib/lx06/wake-report.sh",name,word,"positive");
      }
      unlink(name);
    }
  }
  free(pcm);
  if (!access(WW_TRAIN_CANCEL,F_OK)) return 22;
  return code;
}

static void h_oww_training_sample(int fd, const char *query) {
  const char *word=NULL, *id=NULL;
  if (query && !strncmp(query,"word=nihao_xiaozhi&id=",22)) {
    word="nihao_xiaozhi"; id=query+22;
  } else if (query && !strncmp(query,"word=nihao_guanjia&id=",22)) {
    word="nihao_guanjia"; id=query+22;
  }
  if (!word || !ww_train_id_valid(id)) { app_http_error(fd,400,"录音请求无效"); return; }
  if (mkdir(WW_TRAIN_JOB,0700) && errno!=EEXIST) { app_http_error(fd,503,"录音暂不可用"); return; }
  int guard=open(WW_TRAIN_JOB "/lock",O_RDWR|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0600);
  if (guard<0 || flock(guard,LOCK_EX|LOCK_NB)) {
    if (guard>=0) close(guard);
    app_http_error(fd,429,"已有录音正在进行"); return;
  }
  unlink(WW_TRAIN_CANCEL);
  rmdir(WW_TRAIN_DECISION);
  unlink(WW_TRAIN_STATE);
  if (ww_train_write(WW_TRAIN_ID,id)) { close(guard); app_http_error(fd,503,"录音暂不可用"); return; }
  ww_train_state("recording");
  pid_t worker=fork();
  if (!worker) {
    signal(SIGCHLD,SIG_DFL);
    ww_sample_close_fds(guard, -1, -1);
    int code=ww_train_record(word);
    char result[16];
    snprintf(result,sizeof result,"%d",code);
    ww_train_state(result);
    close(guard);
    _exit(0);
  }
  close(guard);
  if (worker<0) { ww_train_state("20"); app_http_error(fd,503,"录音暂不可用"); return; }
  send_json(fd,"{\"ok\":true,\"state\":\"recording\"}");
}

static void h_oww_training_state(int fd, const char *query, int cancel) {
  const char *id=query && !strncmp(query,"id=",3) ? query+3 : NULL;
  char active[34], status[18];
  if (!ww_train_id_valid(id) || ww_train_read(WW_TRAIN_ID,active,sizeof active) || strcmp(id,active) ||
      ww_train_read(WW_TRAIN_STATE,status,sizeof status)) {
    app_http_error(fd,404,"录音已结束或不存在"); return;
  }
  if (cancel && !strcmp(status,"recording") && !mkdir(WW_TRAIN_DECISION,0700)) {
    if (ww_train_write(WW_TRAIN_CANCEL,"cancel")) rmdir(WW_TRAIN_DECISION);
    else {
      send_json(fd,"{\"ok\":true,\"state\":\"cancelling\"}");
      return;
    }
  }
  if (!access(WW_TRAIN_CANCEL,F_OK) && !strcmp(status,"recording")) strcpy(status,"cancelling");
  const char *state=NULL, *detail=NULL;
  if (!strcmp(status,"recording") || !strcmp(status,"uploading") || !strcmp(status,"cancelling")) state=status;
  else {
    switch (atoi(status)) {
    case 0: state="saved"; break;
    case 11: detail="请先登录小米账号"; break;
    case 12: detail="该音箱尚未开通训练上报"; break;
    case 13: detail="音频路径或上报正在使用，请稍后重试"; break;
    case 20: detail="录音暂不可用，请重试"; break;
    case 21: detail="录音不完整或声音太轻，请在提示音后重新录制"; break;
    case 22: state="cancelled"; break;
    default: detail="训练录音上传失败，请稍后重试"; break;
    }
  }
  if (detail) { app_http_error(fd,422,detail); return; }
  char json[88];
  snprintf(json,sizeof json,"{\"ok\":true,\"state\":\"%s\"}",state);
  send_simple(fd,200,"OK","application/json; charset=utf-8",json,strlen(json),"Cache-Control: no-store\r\n");
}
