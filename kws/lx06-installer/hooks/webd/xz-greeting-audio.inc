#include <sys/resource.h>

/* Read-only response for the exact clip used by Xiaozhi at wake. */
static void h_xz_greeting_audio(int fd,const char *head,const char *body,size_t length) {
  static const char app[]="/data/lx06/apps/xz_watch.sh", settings[]="/usr/lib/lx06/script-settings";
  static const char client[]="/data/lx06/xiaozhi/xz_client_armhf";
  char preview[2049], request[12];
  hdr_get(head,"X-LX06-Greeting-Preview",request,sizeof(request));
  if (strcmp(request,"1") || !length || length>4096) {
    app_http_error(fd,400,"试听请求无效"); return;
  }
  xz_json_doc doc;
  if (xz_json_parse(&doc,body,length) ||
      xz_json_get_string(&doc,doc.root,"row",preview,sizeof(preview))) {
    app_http_error(fd,400,"试听条目无效"); return;
  }
  xz_json_destroy(&doc);
  int binary=open(client,O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
  LX06_STATBUF info;
  int valid=binary>=0 && !LX06_FSTAT(binary,&info) && S_ISREG(info.st_mode) &&
            info.st_uid==0 && !(info.st_mode&0022) && (info.st_mode&0100);
  if (binary>=0) close(binary);
  if (!valid || access(app,R_OK)) {
    app_http_error(fd,404,"请先安装新版小智脚本并生成问候"); return;
  }
  FILE *wave=tmpfile();
  if (!wave) { app_http_error(fd,503,"暂时无法读取问候音频"); return; }
  const unsigned limit=44+24000u*2u*9u;
  int tmp=fileno(wave), status=-1;
  void (*previous)(int)=signal(SIGCHLD,SIG_DFL);
  pid_t child=fork();
  if (!child) {
    int nullfd=open("/dev/null",O_RDWR|O_CLOEXEC);
    struct rlimit cap={limit,limit};
    if (nullfd<0 || setrlimit(RLIMIT_FSIZE,&cap) || dup2(nullfd,0)<0 || dup2(nullfd,2)<0 || dup2(tmp,1)<0 ||
        setenv("XZ_HOME","/data/lx06/xiaozhi",1) ||
        setenv("XZ_CLIENT_ID_FILE","/data/lx06/xiaozhi/client_id",1) ||
        setenv("XZ_WS_URL","wss://api.tenclass.net/xiaozhi/v1/",1) ||
        setenv("XZ_TIMELINE_FILE","stderr",1) || setenv("XZ_TALK_LOG","0",1)) _exit(127);
    if (nullfd>2) close(nullfd);
    if (tmp>2) close(tmp);
    execl(settings,settings,"run",app,client,"--greeting-wav",preview,(char *)NULL);
    _exit(127);
  }
  if (child>0) {
    int64_t deadline=lk_now_ms()+2000;
    for (;;) {
      int value;
      pid_t done=waitpid(child,&value,WNOHANG);
      if (done==child) {
        if (WIFEXITED(value)) status=WEXITSTATUS(value);
        break;
      }
      if (done<0 && errno!=EINTR) break;
      if (lk_now_ms()>=deadline) {ota_kill_part(child);break;}
      usleep(10000);
    }
  }
  signal(SIGCHLD,previous);
  if (status || LX06_FSTAT(tmp,&info) || info.st_size<=44 || info.st_size>limit || fseek(wave,0,SEEK_SET)) {
    fclose(wave);
    if (status==3) app_http_error(fd,409,"请先保存这条问候再试听");
    else if (status==4) app_http_error(fd,404,"这条问候还没有音频，请重新生成");
    else app_http_error(fd,503,"问候音频读取失败，请检查小智脚本版本");
    return;
  }
  char response[180];
  int size=snprintf(response,sizeof(response),"HTTP/1.1 200 OK\r\nContent-Type: audio/wav\r\nContent-Length: %lu\r\n"
                    "Cache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\n\r\n",
                    (unsigned long)info.st_size);
  if (size>0 && (size_t)size<sizeof(response) && !write_all(fd,response,(size_t)size)) {
    char buffer[4096];
    size_t n;
    while ((n=fread(buffer,1,sizeof(buffer),wave)) && !write_all(fd,buffer,n)) {}
  }
  fclose(wave);
}
