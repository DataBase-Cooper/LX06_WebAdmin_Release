"""Use actual /proc and the production keeper cleanup to protect peer apps."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
class RootPeerTest(unittest.TestCase):
    def test_orphan_enumeration_excludes_registered_launchers(self):
        program=r'''
#define main keeper_main
#include "KEEPER_SOURCE"
#undef main
#include <assert.h>
static pid_t sleeper(void){pid_t p=fork();assert(p>=0);if(!p){for(;;)pause();}return p;}
static pid_t tree(pid_t *descendant){
  int f[2];assert(!pipe(f));pid_t p=fork();assert(p>=0);
  if(!p){close(f[0]);pid_t child=sleeper();assert(write(f[1],&child,sizeof(child))==sizeof(child));close(f[1]);for(;;)pause();}
  close(f[1]);assert(read(f[0],descendant,sizeof(*descendant))==sizeof(*descendant));close(f[0]);return p;
}
int main(void){
  assert(!prctl(PR_SET_CHILD_SUBREAPER,1,0,0,0));
  pid_t descendant,a=tree(&descendant),b=sleeper(),orphan=sleeper(),preserved=sleeper();
  struct procinfo p;assert(read_proc(a,&p)==1);
  jobs[0].used=1;jobs[0].pid=a;jobs[0].ticks=p.ticks;jobs[0].uid=0;
  assert(read_proc(b,&p)==1);jobs[1].used=1;jobs[1].pid=b;jobs[1].ticks=p.ticks;jobs[1].uid=0;
  assert(root_owner_slot(&p)==1);
  jobs[1].ticks++;assert(root_owner_slot(&p)==-1);jobs[1].ticks--;
  assert(read_proc(preserved,&p)==1);assert(root_owner_slot(&p)==-1);
  /* Descendants remain accounted even if their UID or process group differs.
     The rule is never used to broaden stop signals. */
  assert(read_proc(descendant,&p)==1);assert(root_owner_slot(&p)==0);
  p.pid=999999;p.ppid=a;p.ticks=1;assert(root_owner_slot(&p)==0);
  p.ppid=b;assert(root_owner_slot(&p)==1);
  unsigned members=0;uint64_t rss=0;
  assert(!scan(0,0,&members,&rss));assert(members==3);
  assert(jobs[0].members==2 && jobs[1].members==1);
  assert(rss==jobs[0].rss+jobs[1].rss && rss>0);
  pid_t excluded[]={a,b},out[LK_EXT_MAX];int n=0;
  memset(out,0,sizeof(out));assert(!list_ppid_procs(excluded,2,out,LK_EXT_MAX,&n));assert(n==2);
  assert((out[0]==orphan && out[1]==preserved)||(out[1]==orphan && out[0]==preserved));
  stop_pre[0]=preserved;stop_pre_n=1;unsigned count=0;
  assert(!scan_new_orphans(SIGTERM,&count));assert(count==1);
  int status;assert(waitpid(orphan,&status,0)==orphan && WIFSIGNALED(status));
  assert(waitpid(a,&status,WNOHANG)==0 && waitpid(b,&status,WNOHANG)==0);
  assert(waitpid(preserved,&status,WNOHANG)==0);
  ext_refresh();assert(ext_n==1 && ext[0].pid==preserved);
  kill(descendant,SIGTERM);kill(a,SIGTERM);kill(b,SIGTERM);kill(preserved,SIGTERM);
  waitpid(a,&status,0);waitpid(b,&status,0);waitpid(preserved,&status,0);
  waitpid(descendant,&status,0);
  return 0;
}
'''.replace('KEEPER_SOURCE',str(ROOT/'hooks/robust/keeper.c'))
        with tempfile.TemporaryDirectory() as td:
            path=Path(td);(path/'test.c').write_text(program)
            subprocess.run(['gcc','-O2','-Wall','-Wextra',str(path/'test.c'),'-o',str(path/'test')],check=True,capture_output=True)
            subprocess.run([str(path/'test')],check=True,timeout=5)

if __name__=='__main__':unittest.main()
