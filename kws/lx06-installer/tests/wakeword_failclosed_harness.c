/* Offline: production webd handlers with side-effect boundaries stubbed. */
#include "../hooks/webd/webd.c"
static int attempts, allow_lock;
int __wrap_open(const char *p, int flags, ...) { (void)p; if (flags & (O_WRONLY|O_RDWR|O_CREAT|O_TRUNC)) attempts++; if (allow_lock && (flags & O_RDWR)) return dup(0); errno=EACCES; return -1; }
/* Suppress request-log and state-file I/O; none may reach the host. */
FILE *__wrap_fopen(const char *p, const char *mode) { (void)p; (void)mode; errno=ENOENT; return NULL; }
int __wrap_flock(int fd, int op) { (void)fd; (void)op; attempts++; return allow_lock ? 0 : -1; }
pid_t __wrap_fork(void) { attempts++; return -1; }
int __wrap_system(const char *cmd) { (void)cmd; attempts++; return -1; }
int __wrap_unlink(const char *p) { (void)p; attempts++; return -1; }
int __wrap_rename(const char *a,const char *b) { (void)a; (void)b; attempts++; return -1; }
int __wrap_mkdir(const char *p, mode_t m) { (void)p; (void)m; attempts++; return -1; }
int __wrap_rmdir(const char *p) { (void)p; attempts++; return -1; }
int main(void) {
  void (*handlers[])(int,const char*) = {h_ww_add,h_ww_rename,h_ww_del,h_ww_update,h_ww_record,h_ww_record,h_ww_rec_del};
  const char *bodies[] = {"{\"name\":\"test\"}","{\"old\":\"test\",\"new\":\"new\"}","{\"name\":\"test\"}","{\"name\":\"test\",\"th\":0.5}","{\"name\":\"test\",\"test\":0}","{\"name\":\"test\",\"test\":1}","{\"name\":\"test\",\"n\":1}"};
  for (unsigned i=0;i<sizeof(handlers)/sizeof(handlers[0]);i++) {
    int fds[2]; char out[2048]={0}; if(pipe(fds)) return 2;
    attempts=0; ww_modify(handlers[i],fds[1],bodies[i]); close(fds[1]);
    int n=read(fds[0],out,sizeof(out)-1); close(fds[0]);
    if(n<=0 || !strstr(out,"503") || attempts) {
      fprintf(stderr,"handler %u: attempts=%d response=%s\n",i,attempts,out); return 1;
    }
  }
  {
    int fds[2]; char out[2048]={0}; if(pipe(fds)) return 2;
    allow_lock=1; attempts=0; ww_modify(h_ww_rec_play,fds[1],"{}"); close(fds[1]);
    int n=read(fds[0],out,sizeof(out)-1); close(fds[0]);
    if(n<=0 || !strstr(out,"400 Bad Request") || attempts!=2) {
      fprintf(stderr,"playback path: attempts=%d response=%s\n",attempts,out); return 3;
    }
  }
  puts("six real mutation handlers rejected before side effects; playback reaches handler"); return 0;
}
