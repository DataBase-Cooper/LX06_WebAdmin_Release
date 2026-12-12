#include "../wakeword/openwakeword/routes.h"

static int ww_guarded_script(const char *name) {
  const unsigned required=APP_LOCAL_WAKEWORD|APP_RUN_ROOT|APP_SESSION_MANAGED|APP_LOCAL_ADMISSION;
  return app_name_safe(name) && lx06_scripts_allowed() &&
         (app_file_marker_flags(name)&required)==required &&
         app_phone_sender(name)==0 && !lx06_local_channel_armed_at(APPPERSIST,name);
}

static const char *oww_capture_status(int ready) {
  if (ready) return "listening";
  static const char *const states[]={
    "starting","dialogue","disabled","resources","model_wait","stream_retry","stopped"
  };
  char value[24];
  int fd=open(OWW_DIRECTORY "/capture-status",O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
  if (fd<0) return "unknown";
  ssize_t n=read(fd,value,sizeof(value));
  close(fd);
  if (n<2 || value[n-1]!='\n') return "unknown";
  value[n-1]=0;
  for (unsigned i=0;i<sizeof(states)/sizeof(*states);++i)
    if (!strcmp(value,states[i])) return states[i];
  return "unknown";
}

static void h_oww_status(int fd) {
  static const char *const labels[OWW_MODELS]={
#ifdef OWW_NIHAO
    "你好小智",
#else
    "Alexa",
#endif
    "Hey Jarvis","Hey Mycroft","Hey Rhasspy"
#ifdef LX06_OWW_EXTRA
    ,"Hey Grok","嗨宝嗨宝"
#ifdef LX06_OWW_EXTENDED
    ,"","Hey Tars","","你好管家","Hey Nova"
#endif
#endif
  };
#if defined(LX06_OWW_TWO_CHINESE)
  static const unsigned order[]={0,OWW_NIHAO_GUANJIA};
#elif defined(LX06_OWW_EXTRA)
  static const unsigned order[]={0,OWW_HAIBAO,
#ifdef LX06_OWW_EXTENDED
    OWW_NIHAO_GUANJIA,
#endif
    1,
#ifdef LX06_OWW_EXTENDED
    OWW_HEY_NOVA,OWW_HEY_TARS
#else
    2,OWW_HEY_GROK
#endif
  };
#else
  static const unsigned order[]={0,1,2,3};
#endif
  char json[6144];
  struct oww_routes routes;
  oww_read_routes(&routes);
  int thresholds[OWW_MODELS];
  oww_read_thresholds(thresholds);
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
  unsigned near=oww_read_near_mask();
#endif
  const int ready=
#ifdef LX06_OWW_ROM_ONLY
                  access(OWW_DIRECTORY "/ready", R_OK)==0 &&
#else
                  ww_service_up() &&
#endif
                  oww_is_enabled() &&
                  access(OWW_DIRECTORY "/suspended", F_OK)!=0 &&
                  access(OWW_WEIGHTS_FILE, R_OK)==0;
  int pos=snprintf(json,sizeof(json),"{\"ok\":true,\"openwakeword\":true,\"ready\":%s,"
                   "\"capture_status\":\"%s\",\"words\":[",
                   ready ? "true" : "false",oww_capture_status(ready));
  for (unsigned shown=0;shown<sizeof(order)/sizeof(*order);++shown) {
    unsigned i=order[shown];
    pos+=snprintf(json+pos,sizeof(json)-pos,"%s{\"id\":\"%s\",\"label\":\"%s\",\"target\":\"%s\",\"threshold\":%d",
                  shown ? "," : "",oww_label(i),labels[i],routes.target[i],thresholds[i]);
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
    if (oww_near_supported(i))
      pos+=snprintf(json+pos,sizeof(json)-pos,",\"near\":%s",near&(1u<<i) ? "true" : "false");
#endif
    json[pos++]='}';
  }
  pos+=snprintf(json+pos,sizeof(json)-pos,"],\"scripts\":[");
  DIR *dir=opendir(APPPERSIST);
  if (dir) {
    struct dirent *entry;
    for (int added=0;added<24 && (entry=readdir(dir));) {
      if (!ww_guarded_script(entry->d_name)) continue;
      char escaped[128];
      json_escape(entry->d_name,strlen(entry->d_name),escaped,sizeof(escaped));
      pos+=snprintf(json+pos,sizeof(json)-pos,"%s\"%s\"",added++ ? "," : "",escaped);
    }
    closedir(dir);
  }
#ifdef LX06_OWW_ROM_ONLY
  char bound[65]="", intr[256], bye[256], intr_e[600], bye_e[600];
  lx06_official_bind_read(bound,sizeof(bound));
  ww_official_words_read("official_interrupt",WW_OFFICIAL_INTERRUPT_DEFAULT,intr,sizeof(intr));
  ww_official_words_read("official_goodbye",WW_OFFICIAL_GOODBYE_DEFAULT,bye,sizeof(bye));
  json_escape(intr,strlen(intr),intr_e,sizeof(intr_e));
  json_escape(bye,strlen(bye),bye_e,sizeof(bye_e));
  pos+=snprintf(json+pos,sizeof(json)-pos,"],\"official\":%d,\"official_continuous\":%d,\"official_interrupt\":\"%s\",\"official_goodbye\":\"%s\",\"official_bind\":\"%s\",\"bindable\":[",ww_official_read(),ww_official_continuous_read(),intr_e,bye_e,bound);
  dir=opendir(APPPERSIST);
  if (dir) {
    struct dirent *entry;
    for (int added=0;added<8 && (entry=readdir(dir));) {
      if (!app_name_safe(entry->d_name) || !(app_file_marker_flags(entry->d_name)&APP_OFFICIAL_WAKEUP)) continue;
      pos+=snprintf(json+pos,sizeof(json)-pos,"%s\"%s\"",added++ ? "," : "",entry->d_name);
    }
    closedir(dir);
  }
#endif
  snprintf(json+pos,sizeof(json)-pos,"]}");
  send_json(fd,json);
}

static void h_oww_update(int fd,const char *body) {
  if (!oww_managed()) { app_http_error(fd,409,"预训练唤醒组件未启用"); return; }
  char word[24], target[OWW_TARGET_SIZE], threshold[8];
  int with_target=0,with_threshold=0,with_near=0;
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
  char near[2];
#endif
  if (app_json_str(body,"word",word,sizeof(word)) ||
      app_json_strx(body,"target",target,sizeof(target),&with_target) ||
      app_json_strx(body,"threshold",threshold,sizeof(threshold),&with_threshold) ||
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
      app_json_strx(body,"near",near,sizeof(near),&with_near) ||
      (with_near && strcmp(near,"0") && strcmp(near,"1")) ||
#endif
      with_target+with_threshold+with_near!=1 ||
      (with_target && !oww_target_valid(target)) ||
      (with_threshold && !oww_threshold_parse(threshold))) {
    app_http_error(fd,400,"唤醒词配置无效");
    return;
  }
  unsigned i=0;
  while (i<OWW_MODELS && strcmp(word,oww_label(i))) ++i;
  if (!oww_model_active(i) || (with_near && !oww_near_supported(i))) {
    app_http_error(fd,400,"请选择支持该配置的唤醒词");
    return;
  }
  if (with_target && !strncmp(target,"script:",7) && !ww_guarded_script(target+7)) {
    app_http_error(fd,409,"该脚本当前无法接收唤醒");
    return;
  }
  int lock=open("/tmp/lx06-ww-mutate.lock",O_RDWR|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0600);
  if (lock<0 || flock(lock,LOCK_EX|LOCK_NB)) {
    if (lock>=0) close(lock);
    app_http_error(fd,409,"唤醒配置忙，请重试");
    return;
  }
  const char *key;
  unsigned first=i<OWW_CORE_MODELS ? 0 : OWW_CORE_MODELS;
  unsigned limit=OWW_CORE_MODELS;
#ifdef LX06_OWW_EXTRA
  if (first) limit=OWW_ORIGINAL_EXTRA_END;
#endif
  const char *route_file=first ? OWW_EXTRA_ROUTE_FILE : OWW_ROUTE_FILE;
  const char *threshold_file=first ? OWW_EXTRA_THRESHOLD_FILE : OWW_THRESHOLD_FILE;
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
  const char *near_file=first ? OWW_EXTRA_NEAR_FILE : OWW_NEAR_FILE;
#endif
#ifdef LX06_OWW_EXTENDED
  if (i>=OWW_ADDITIONAL_FIRST) {
    first=OWW_ADDITIONAL_FIRST;
    limit=OWW_MODELS;
    route_file=OWW_ADDITIONAL_ROUTE_FILE;
    threshold_file=OWW_ADDITIONAL_THRESHOLD_FILE;
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
    near_file=OWW_ADDITIONAL_NEAR_FILE;
#endif
  }
#endif
  char contents[OWW_MODELS*OWW_TARGET_SIZE+1];
  int pos=0;
#if defined(LX06_OWW_NEAR_SWITCH) || defined(LX06_OWW_EXTRA_VERIFIERS)
  if (with_near) {
    unsigned mask=oww_read_near_mask();
    if (near[0]=='1') mask|=1u<<i;
    else mask&=~(1u<<i);
    key=near_file;
    for (unsigned j=first;j<limit;++j)
      contents[pos++]=mask&(1u<<j) ? '1' : '0';
    contents[pos++]='\n';
  } else
#endif
  if (with_threshold) {
    int values[OWW_MODELS];
    oww_read_thresholds(values);
    values[i]=oww_threshold_parse(threshold);
    key=threshold_file;
    for (unsigned j=first;j<limit;++j)
      pos+=snprintf(contents+pos,sizeof(contents)-pos,"%d\n",values[j]);
  } else {
    struct oww_routes routes;
    oww_read_routes(&routes);
    if (!strcmp(routes.target[i],target)) { close(lock); h_oww_status(fd); return; }
    strcpy(routes.target[i],target);
    key=route_file;
    for (unsigned j=first;j<limit;++j)
      pos+=snprintf(contents+pos,sizeof(contents)-pos,"%s\n",routes.target[j]);
  }
  if (mkdir(OWW_ROUTE_DIR,0755) && errno!=EEXIST) {
    close(lock); app_http_error(fd,500,"无法保存唤醒配置"); return;
  }
  int dir=open(OWW_ROUTE_DIR,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
  int ok=dir>=0 && !app_atomic(dir,key,contents,(size_t)pos,0600);
  if (dir>=0) close(dir);
  if (!ok) { close(lock); app_http_error(fd,500,"保存唤醒配置失败"); return; }
  close(lock);
  h_oww_status(fd);
}

