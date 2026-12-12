package main

import (
	"bufio"
	"bytes"
	"context"
	"crypto/sha256"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/cookiejar"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"

	"golang.org/x/crypto/ssh"
	"golang.org/x/crypto/ssh/knownhosts"
	"golang.org/x/term"
)

//go:embed activate.sh
var activation string

//go:embed rc54-bridge-webd
var bridge []byte

const oldVersion = "V20261201.1-rc54"
const newVersion = "V20261212-rc123"
const previousVersion = "V20261212-rc122"
const otaSHA = "3565f3392ff6de48f1a830ee17d33971a86ddf9603deffa555caffc515a59155"
const otaSize = 46247936
const bridgeSHA = "c02685fb6d6346c4929eeb2d1887105d86fdb1547fa26953453c3b70b767bfaa"

var id32 = regexp.MustCompile("^[0-9a-f]{32}$")
var bootID = regexp.MustCompile("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
var input = bufio.NewReader(os.Stdin)
var logOut io.Writer = os.Stdout

func logf(f string, a ...any) {
	fmt.Fprintf(logOut, "%s %s\n", time.Now().Format(time.RFC3339), fmt.Sprintf(f, a...))
}
func prompt(q string) (string, error) {
	fmt.Print(q)
	v, e := input.ReadString('\n')
	return strings.TrimSpace(v), e
}

type reply struct {
	OK                      bool
	Error                   string
	Version, Source, Target string
	BootID                  string `json:"boot_id"`
	RunningSlot             string `json:"running_slot"`
	Boot                    string
	Verified                bool
	Receipt, Attempt        string
	SourceBootID            string `json:"source_boot_id"`
	Accepted                bool   `json:"install_accepted"`
	Wipe                    json.RawMessage
	OTA                     struct{ State, Phase, Error, Attempt, Version, Target string }
}
type serverError struct {
	code   int
	detail string
}

func (e *serverError) Error() string { return fmt.Sprintf("Web88 HTTP %d: %s", e.code, e.detail) }

type api struct {
	base   string
	client *http.Client
}

func (a api) request(path string, body io.Reader, n int64, headers map[string]string) (v reply, err error) {
	method := "GET"
	if body != nil {
		method = "POST"
	}
	req, err := http.NewRequest(method, a.base+path, body)
	if err != nil {
		return v, err
	}
	if body != nil {
		req.ContentLength = n
	}
	for k, x := range headers {
		req.Header.Set(k, x)
	}
	r, e := a.client.Do(req)
	if e != nil {
		return v, e
	}
	defer r.Body.Close()
	b, e := io.ReadAll(io.LimitReader(r.Body, 16385))
	if e != nil {
		return v, e
	}
	if len(b) > 16384 {
		return v, errors.New("Web88 响应过长")
	}
	e = json.Unmarshal(b, &v)
	if r.StatusCode != 200 || e == nil && !v.OK {
		return v, &serverError{r.StatusCode, v.Error}
	}
	return v, e
}
func (a api) login(password []byte) error {
	b, _ := json.Marshal(map[string]string{"password": string(password)})
	_, err := a.request("/api/login", bytes.NewReader(b), int64(len(b)), map[string]string{"Content-Type": "application/json"})
	clear(b)
	return err
}
func (a api) upload(phase string, f *os.File, n int64, receipt string) (reply, error) {
	if _, e := f.Seek(0, io.SeekStart); e != nil {
		return reply{}, e
	}
	h := map[string]string{"Content-Type": "application/octet-stream", "Origin": a.base, "Sec-Fetch-Site": "same-origin", "X-LX06-Upgrade": phase + "-v2"}
	if phase == "install" {
		h["X-LX06-Wipe"] = "0"
		h["X-LX06-Receipt"] = receipt
	}
	return a.request("/api/upgrade/"+phase, io.LimitReader(f, n), n, h)
}
func alternateSlot(slot string) string {
	switch slot {
	case "boot0":
		return "boot1"
	case "boot1":
		return "boot0"
	default:
		return ""
	}
}

func planOK(p reply, b reply) bool {
	target := alternateSlot(b.RunningSlot)
	return target != "" && p.Verified && p.Version == newVersion && p.Source == b.RunningSlot &&
		(p.Target == "" || p.Target == target) && p.SourceBootID == b.BootID && id32.MatchString(p.Receipt) && id32.MatchString(p.Attempt)
}

func targetBoot(v reply, oldID string) bool {
	return v.Source == "image" && v.Version == newVersion && alternateSlot(v.RunningSlot) != "" &&
		bootID.MatchString(v.BootID) && v.BootID != oldID
}
func connect(ip string, config *ssh.ClientConfig) (*ssh.Client, error) {
	addr := net.JoinHostPort(ip, "89")
	conn, e := net.DialTimeout("tcp", addr, 6*time.Second)
	if e != nil {
		return nil, e
	}
	conn.SetDeadline(time.Now().Add(70 * time.Second))
	c, ch, r, e := ssh.NewClientConn(conn, addr, config)
	if e != nil {
		conn.Close()
		return nil, e
	}
	conn.SetDeadline(time.Time{})
	return ssh.NewClient(c, ch, r), nil
}
func sshAPI(c *ssh.Client, ip string) api {
	t := &http.Transport{DisableKeepAlives: true, DialContext: func(ctx context.Context, _, _ string) (net.Conn, error) {
		return c.DialContext(ctx, "tcp", "127.0.0.1:88")
	}}
	jar, _ := cookiejar.New(nil)
	return api{"http://" + ip + ":88", &http.Client{Transport: t, Timeout: 180 * time.Second, Jar: jar, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}}
}
func lanAPI(ip string) api {
	dialer := &net.Dialer{Timeout: 2 * time.Second}
	t := &http.Transport{DisableKeepAlives: true, DialContext: dialer.DialContext}
	return api{"http://" + net.JoinHostPort(ip, "88"), &http.Client{
		Transport: t, Timeout: 4 * time.Second,
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}}
}

func checkLANWeb(a api, expected reply) error {
	actual, err := a.request("/api/version", nil, 0, nil)
	if err != nil {
		return err
	}
	if actual.BootID != expected.BootID || actual.Version != expected.Version ||
		actual.RunningSlot != expected.RunningSlot || actual.Source != "image" {
		return errors.New("局域网 Web88 返回的开机标识、版本或槽位与 SSH 不匹配")
	}
	page, err := a.client.Get(a.base + "/")
	if err != nil {
		return err
	}
	defer page.Body.Close()
	if page.StatusCode != 200 || !strings.HasPrefix(page.Header.Get("Content-Type"), "text/html") {
		return fmt.Errorf("Web88 首页返回 HTTP %d，页面类型 %q", page.StatusCode, page.Header.Get("Content-Type"))
	}
	const maxPage = 2 * 1024 * 1024
	size, err := io.Copy(io.Discard, io.LimitReader(page.Body, maxPage+1))
	if err != nil {
		return fmt.Errorf("Web88 首页传输中断：%w", err)
	}
	if size == 0 || size > maxPage {
		return fmt.Errorf("Web88 首页长度异常：%d 字节", size)
	}
	return nil
}

func readSSH(c *ssh.Client, command string) (string, error) {
	s, err := c.NewSession()
	if err != nil {
		return "", err
	}
	defer s.Close()
	timer := time.AfterFunc(6*time.Second, func() { s.Close() })
	defer timer.Stop()
	body, err := s.Output(command)
	return strings.TrimSpace(string(body)), err
}

func sshBoot(c *ssh.Client) (reply, error) {
	body, err := readSSH(c, `set -e
cat /lx06-firmware-version /proc/sys/kernel/random/boot_id
awk '$2 == "/" && $3 == "squashfs" && $4 ~ /^ro(,|$)/ {
    if ($1 == "/dev/mtdblock4") print "boot0"
    if ($1 == "/dev/mtdblock5") print "boot1"
}' /proc/mounts`)
	if err != nil {
		return reply{}, err
	}
	fields := strings.Fields(body)
	if len(fields) != 3 || !bootID.MatchString(fields[1]) ||
		(fields[2] != "boot0" && fields[2] != "boot1") {
		return reply{}, errors.New("SSH 无法核对实际镜像和根分区")
	}
	return reply{Source: "image", Version: fields[0], BootID: fields[1], RunningSlot: fields[2]}, nil
}

func logWebHealth(c *ssh.Client, ip string) {
	if _, err := sshAPI(c, ip).request("/api/version", nil, 0, nil); err != nil {
		logf("音箱本机 Web88 请求失败：%v", err)
	} else {
		logf("音箱本机 Web88 接口正常，问题出在局域网访问或首页响应")
	}
	state, err := readSSH(c, `{
  pidof lx06webd >/dev/null 2>&1 && printf 'webd=running ' || printf 'webd=missing '
  awk '$2 ~ /:0058$/ && $4 == "0A" {up=1} END {printf "tcp88=%s ",up?"listening":"closed"}' /proc/net/tcp
  awk '/^MemAvailable:/ {printf "MemAvailable=%sKiB ",$2}' /proc/meminfo
  awk '$5=="/usr/sbin/lx06webd" {n++} END {printf "webd_bind_mounts=%d\n",n}' /proc/self/mountinfo
}`)
	if err == nil {
		logf("SSH 诊断 %s", state)
	} else {
		logf("SSH 读取服务状态失败：%v", err)
	}
}

func confirmWebBoot(c *ssh.Client, ip string, expected reply) error {
	logf("已通过 SSH 核对镜像 %s，实际运行槽 %s", expected.Version, expected.RunningSlot)
	lan := lanAPI(ip)
	var err error
	for attempt := 0; attempt < 4; attempt++ {
		if err = checkLANWeb(lan, expected); err == nil {
			logf("升级验收通过，局域网 Web88 首页可访问 %s/", lan.base)
			return nil
		}
		if attempt < 3 {
			time.Sleep(2 * time.Second)
		}
	}
	logf("Windows 直连 Web88 失败：%v", err)
	logWebHealth(c, ip)
	return fmt.Errorf("%s 已启动，但局域网 Web88 未通过验收。请保留供电并发回本日志", newVersion)
}

func activate(c *ssh.Client) error {
	s, e := c.NewSession()
	if e != nil {
		return e
	}
	defer s.Close()
	s.Stdin = bytes.NewReader(bridge)
	s.Stdout = logOut
	s.Stderr = logOut
	script := strings.ReplaceAll(activation, "\r\n", "\n")
	timer := time.AfterFunc(100*time.Second, func() { s.Close() })
	defer timer.Stop()
	return s.Run("sh -c '" + strings.ReplaceAll(script, "'", "'\"'\"'") + "'")
}
func credentials(ip string, pw []byte) (*ssh.ClientConfig, error) {
	addr := net.JoinHostPort(ip, "89")
	home, e := os.UserHomeDir()
	if e != nil {
		return nil, e
	}
	path := filepath.Join(home, ".ssh", "known_hosts")
	var known ssh.HostKeyCallback
	if _, e = os.Stat(path); e == nil {
		known, e = knownhosts.New(path)
		if e != nil {
			return nil, e
		}
	} else if !os.IsNotExist(e) {
		return nil, e
	}
	var pinned string
	cb := func(host string, remote net.Addr, key ssh.PublicKey) error {
		fp := ssh.FingerprintSHA256(key)
		if pinned != "" {
			if fp != pinned {
				return errors.New("音箱 SSH 指纹改变")
			}
			return nil
		}
		if known != nil {
			e := known(host, remote, key)
			if e == nil {
				pinned = fp
				return nil
			}
			var k *knownhosts.KeyError
			if !errors.As(e, &k) || len(k.Want) != 0 {
				return e
			}
		}
		logf("首次连接 %s，SSH 主机指纹 %s", addr, fp)
		a, e := prompt("核对是你的音箱后输入 YES：")
		if e != nil || a != "YES" {
			return errors.New("已取消连接")
		}
		pinned = fp
		return nil
	}
	return &ssh.ClientConfig{User: "root", Auth: []ssh.AuthMethod{ssh.Password(string(pw))}, HostKeyCallback: cb}, nil
}
func verifiedFile(path string) (*os.File, error) {
	f, e := os.Open(path)
	if e != nil {
		return nil, e
	}
	h := sha256.New()
	n, e := io.Copy(h, f)
	if e != nil || n != otaSize || hex.EncodeToString(h.Sum(nil)) != otaSHA {
		f.Close()
		return nil, fmt.Errorf("%s 升级包长度或 SHA-256 不匹配", newVersion)
	}
	if fmt.Sprintf("%x", sha256.Sum256(bridge)) != bridgeSHA {
		f.Close()
		return nil, errors.New("内置迁移组件校验失败")
	}
	return f, nil
}
func monitor(ip string, cfg *ssh.ClientConfig, live api, old, plan reply) error {
	// Check only this verified attempt. A dropped HTTP connection can follow an accepted write.
	live.client.Timeout = 6 * time.Second
	end := time.Now().Add(8 * time.Minute)
	last := ""
	for time.Now().Before(end) {
		st, e := live.request("/api/upgrade/status", nil, 0, nil)
		if e == nil && st.OTA.Attempt == plan.Attempt {
			step := st.OTA.State + " " + st.OTA.Phase
			if last != step {
				logf("设备进度 %s", step)
				last = step
			}
			if st.OTA.State == "failed" {
				return fmt.Errorf("安装失败：%s / %s", st.OTA.Phase, st.OTA.Error)
			}
		}
		// Reconnect after the original SSH session ends. Never resubmit an install.
		if e != nil {
			c, x := connect(ip, cfg)
			if x == nil {
				v, y := sshBoot(c)
				if y == nil && v.BootID != old.BootID && bootID.MatchString(v.BootID) {
					if targetBoot(v, old.BootID) && v.RunningSlot == plan.Target {
						err := confirmWebBoot(c, ip, v)
						c.Close()
						return err
					}
					c.Close()
					return fmt.Errorf("音箱已重启，实际版本 %s，运行槽 %s", v.Version, v.RunningSlot)
				}
				c.Close()
			}
		}
		time.Sleep(3 * time.Second)
	}
	return fmt.Errorf("未确认 %s 在 %s 启动。请保留供电并发回本日志，路由器若分配了新 IP 请一起附上", newVersion, plan.Target)
}
func inputIP() (string, error) {
	ip, e := prompt("输入 LX06 音箱的局域网 IPv4 地址：")
	if e != nil {
		return "", e
	}
	a := net.ParseIP(ip)
	if a == nil || a.To4() == nil || !a.IsPrivate() {
		return "", errors.New("需要填写音箱的局域网 IPv4 地址")
	}
	return a.String(), nil
}

func diagnosePorts(ip string) {
	for _, port := range []string{"88", "89"} {
		address := net.JoinHostPort(ip, port)
		conn, err := net.DialTimeout("tcp", address, 3*time.Second)
		if err != nil {
			logf("TCP %s 连接失败：%v", address, err)
			continue
		}
		conn.Close()
		logf("TCP %s 可连接", address)
	}
	lan := lanAPI(ip)
	v, err := lan.request("/api/version", nil, 0, nil)
	if err != nil {
		logf("直连 Web88 读取版本失败：%v", err)
	} else {
		logf("直连 Web88：镜像版本 %s，来源 %s，实际运行槽 %s，开机标识 %s",
			v.Version, v.Source, v.RunningSlot, v.BootID)
		if err := checkLANWeb(lan, v); err != nil {
			logf("直连 Web88 首页失败：%v", err)
		} else {
			logf("直连 Web88 首页正常 %s/", lan.base)
		}
	}
}

func run(dir string) error {
	f, e := verifiedFile(filepath.Join(dir, newVersion+".lx06ota"))
	if e != nil {
		return e
	}
	defer f.Close()
	ip, e := inputIP()
	if e != nil {
		return e
	}
	fmt.Print("输入音箱 SSH / Web88 管理员密码（输入时隐藏）：")
	pw, e := term.ReadPassword(int(os.Stdin.Fd()))
	fmt.Println()
	if e != nil {
		return e
	}
	defer clear(pw)
	cfg, e := credentials(ip, pw)
	if e != nil {
		return e
	}
	c, e := connect(ip, cfg)
	if e != nil {
		diagnosePorts(ip)
		return fmt.Errorf("管理员 SSH89 登录失败：%w", e)
	}
	defer c.Close()
	web := sshAPI(c, ip)
	v, e := web.request("/api/version", nil, 0, nil)
	if e != nil {
		if found, err := sshBoot(c); err == nil && targetBoot(found, "") {
			return confirmWebBoot(c, ip, found)
		}
		return fmt.Errorf("SSH 内访问 Web88 失败：%w", e)
	}
	if targetBoot(v, "") {
		return confirmWebBoot(c, ip, v)
	}
	legacy := v.Version == oldVersion && v.RunningSlot == "boot0"
	target := alternateSlot(v.RunningSlot)
	if v.Source != "image" || (!legacy && v.Version != previousVersion && v.Version != "V20261212-rc121") || target == "" || !bootID.MatchString(v.BootID) {
		return fmt.Errorf("不适用：实际版本 %s，槽 %s", v.Version, v.RunningSlot)
	}
	if e = web.login(pw); e != nil {
		return fmt.Errorf("Web88 登录失败：%w", e)
	}
	st, e := web.request("/api/upgrade/status", nil, 0, nil)
	if e != nil {
		return e
	}
	if st.Boot != v.RunningSlot || st.BootID != v.BootID || st.OTA.State == "running" {
		return errors.New("启动配置、开机标识或当前升级状态不满足安装条件")
	}
	if err := checkLANWeb(lanAPI(ip), v); err != nil {
		logf("升级前 Windows 直连 Web88 已有异常：%v", err)
	} else {
		logf("升级前 Windows 直连 Web88 正常")
	}
	logf("目标 %s，当前 %s / %s，即将升级到 %s / %s，保留 DATA", ip, v.Version, v.RunningSlot, newVersion, target)
	answer, e := prompt("确认是这台音箱且能保持供电，输入 Y 开始：")
	if e != nil || !strings.EqualFold(answer, "Y") {
		return errors.New("已取消")
	}
	if legacy {
		logf("启用临时迁移组件并核对 88 端口的实际服务进程")
		if e = activate(c); e != nil {
			return fmt.Errorf("迁移组件激活失败：%w", e)
		}
		if e = web.login(pw); e != nil {
			return fmt.Errorf("Web88 重启后登录失败：%w", e)
		}
	}
	p, e := web.upload("verify", f, otaSize, "")
	if e != nil {
		return fmt.Errorf("校验阶段：%w", e)
	}
	if !planOK(p, v) {
		return errors.New("Web88 回执与本次设备、版本或开机标识不匹配")
	}
	p.Target = target
	logf("整包校验通过，提交一次安装，清空 DATA=0")
	ack, e := web.upload("install", f, otaSize, p.Receipt)
	if e != nil {
		var rejected *serverError
		if errors.As(e, &rejected) {
			return fmt.Errorf("安装预检或提交失败：%w", e)
		}
		logf("未收到完整安装响应，转入只读核对：%v", e)
	} else if !ack.Accepted || ack.Version != newVersion || ack.Target != target || ack.Source != v.RunningSlot || (ack.SourceBootID != "" && ack.SourceBootID != v.BootID) || strings.Trim(string(ack.Wipe), "\"") != "0" {
		return errors.New("安装回执异常，请保持供电并检查 Web88 升级日志")
	}
	return monitor(ip, cfg, web, v, p)
}
func main() {
	exe, e := os.Executable()
	if e != nil {
		fmt.Println(e)
		os.Exit(1)
	}
	dir := filepath.Dir(exe)
	file, e := os.CreateTemp(dir, "升级日志-*.txt")
	if e != nil {
		fmt.Println("请解压到可写目录。", e)
		os.Exit(1)
	}
	defer file.Close()
	logOut = io.MultiWriter(os.Stdout, file)
	if len(os.Args) == 2 && os.Args[1] == "--diagnose" {
		fmt.Println("LX06 局域网连接检查。日志：", file.Name())
		ip, err := inputIP()
		if err != nil {
			logf("停止：%v", err)
			file.Close()
			os.Exit(1)
		}
		diagnosePorts(ip)
		return
	}
	fmt.Printf("LX06 %s、V20261212-rc121 或 %s → %s，保留 DATA。日志：%s\n", oldVersion, previousVersion, newVersion, file.Name())
	if e = run(dir); e != nil {
		logf("停止：%v", e)
		file.Close()
		os.Exit(1)
	}
}
