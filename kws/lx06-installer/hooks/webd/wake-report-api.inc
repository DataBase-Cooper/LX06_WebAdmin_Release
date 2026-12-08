/* The network worker holds one request slot without blocking Web88. */
static void ww_sample_close_fds(int keep1, int keep2, int keep3) {
  for (int inherited = 3; inherited < FD_SETSIZE; ++inherited)
    if (inherited != keep1 && inherited != keep2 && inherited != keep3) close(inherited);
}

static int ww_sample_worker(const char *script, const char *file, const char *word,
                            const char *kind) {
  pid_t pid = fork();
  if (pid < 0) return 20;
  if (!pid) {
    int nullfd = open("/dev/null", O_RDWR | O_CLOEXEC);
    if (nullfd < 0 || dup2(nullfd, 0) < 0 || dup2(nullfd, 1) < 0 || dup2(nullfd, 2) < 0)
      _exit(20);
    if (nullfd > 2) close(nullfd);
    execl("/bin/sh", "sh", script, file, word, kind, (char *)NULL);
    _exit(20);
  }
  int result;
  pid_t ended;
  do { ended = waitpid(pid, &result, 0); } while (ended < 0 && errno == EINTR);
  return ended == pid && WIFEXITED(result) ? WEXITSTATUS(result) : 20;
}

static int ww_sample_origin_ok(const char *head) {
  char intent[8], site[32], origin[400], host[320], expected[400];
  hdr_get(head, "X-LX06-Wake-Sample", intent, sizeof(intent));
  hdr_get(head, "Sec-Fetch-Site", site, sizeof(site));
  hdr_get(head, "Origin", origin, sizeof(origin));
  hdr_get(head, "Host", host, sizeof(host));
  if (strcmp(intent, "1") || !*host || (*site && strcmp(site, "same-origin"))) return 0;
  if (!*origin) return 1;
  snprintf(expected, sizeof(expected), "http://%s", host);
  if (!strcmp(origin, expected)) return 1;
  snprintf(expected, sizeof(expected), "https://%s", host);
  return !strcmp(origin, expected);
}

static void h_oww_wake_report(int fd, const char *query) {
  uint64_t id;
  if (!query || strncmp(query, "id=", 3) || !ww_pair_number(query + 3, &id) ||
      !id || id > UINT32_MAX) {
    app_http_error(fd, 400, "录音编号无效");
    return;
  }
  int dir = wake_log_open(0);
  struct wake_log_entry entry;
  int rec = dir >= 0 ? wake_log_read(dir, id % WAKE_LOG_LIMIT, &entry) : -1;
  if (dir >= 0) close(dir);
  if (rec < 0 || entry.id != id || !entry.bytes || (entry.result & WAKE_LOG_MISSED)) {
    if (rec >= 0) close(rec);
    app_http_error(fd, 404, "未找到可上报的唤醒录音");
    return;
  }
  const char *word = ww_log_report_word(entry.word);
  if (!word) {
    close(rec);
    app_http_error(fd, 400, "该唤醒词暂不支持上报");
    return;
  }
  int guard = open("/tmp/lx06-wake-report-request.lock", O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
  if (guard < 0 || flock(guard, LOCK_EX | LOCK_NB)) {
    if (guard >= 0) close(guard);
    close(rec);
    app_http_error(fd, 429, "上报正在处理，请稍后再试");
    return;
  }
  pid_t worker = fork();
  if (!worker) {
    signal(SIGCHLD, SIG_DFL);
    ww_sample_close_fds(fd, rec, guard);
    if (fcntl(fd, F_SETFD, FD_CLOEXEC) < 0) _exit(1);
    int code = 20;
    char name[] = "/tmp/lx06-wake-report.XXXXXX";
    int output = mkstemp(name);
    if (output >= 0) {
      unsigned char wav[44];
      ww_log_wav_header(wav, entry.bytes);
      int saved = !wake_log_write_all(output, wav, sizeof wav) &&
                  !ww_log_copy_pcm(output, rec, entry.bytes);
      if (close(output)) saved = 0;
      close(rec);
      if (saved)
        code = ww_sample_worker("/usr/lib/lx06/wake-report.sh", name, word, "negative");
      unlink(name);
    }
    if (!code) send_json(fd, "{\"ok\":true}");
    else if (code == 11) app_http_error(fd, 403, "请先登录小米账号");
    else if (code == 12) app_http_error(fd, 503, "该音箱尚未开通误唤上报");
    else if (code == 13) app_http_error(fd, 429, "上报正在处理，请稍后再试");
    else app_http_error(fd, 502, "误唤上报失败，请稍后重试");
    _exit(0);
  }
  close(rec);
  close(guard);
  if (worker < 0) app_http_error(fd, 503, "暂时无法上报录音，请重试");
}
