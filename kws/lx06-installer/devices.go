package main

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"io"
	"net"
	"net/http"
	"net/netip"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

func validSiteProfile(id string) bool { return regexp.MustCompile("^[A-Z2-7]{26}$").MatchString(id) }

type speaker struct {
	Profile  string
	IP       string
	Name     string
	MAC      string
	Version  string
	Online   bool
	Conflict bool
	Bound    bool
}

func privateAddr(ip string) bool {
	a, err := netip.ParseAddr(ip)
	return err == nil && a.Is4() && a.IsPrivate() && a.String() == ip
}

func readVersion(ip string) string {
	if !privateAddr(ip) {
		return ""
	}
	client := http.Client{Timeout: 1600 * time.Millisecond, Transport: &http.Transport{DisableKeepAlives: true}, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	r, e := client.Get("http://" + ip + ":88/api/version")
	if e != nil {
		return ""
	}
	defer r.Body.Close()
	var v struct {
		OK      bool
		Version string
		Slot    string `json:"running_slot"`
	}
	if r.StatusCode != 200 || json.NewDecoder(io.LimitReader(r.Body, 4096)).Decode(&v) != nil || !v.OK || !regexp.MustCompile(`^V[0-9]{8}(\.[0-9]+)?-rc[0-9]+(\.[0-9]+)?$`).MatchString(v.Version) {
		return ""
	}
	return v.Version
}

// Use advertised UPnP renderers only. Never follow URLs supplied in announcements.
func discoverSpeakers() []string {
	c, err := net.ListenUDP("udp4", nil)
	if err != nil {
		return nil
	}
	defer c.Close()
	c.SetDeadline(time.Now().Add(1700 * time.Millisecond))
	const ask = "M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 1\r\nST: urn:schemas-upnp-org:device:MediaRenderer:1\r\n\r\n"
	c.WriteToUDP([]byte(ask), &net.UDPAddr{IP: net.IPv4(239, 255, 255, 250), Port: 1900})
	buf := make([]byte, 4096)
	var ips []string
	seen := map[string]bool{}
	for len(ips) < 24 {
		n, src, e := c.ReadFromUDP(buf)
		if e != nil {
			break
		}
		ip := src.IP.String()
		msg := strings.ToLower(string(buf[:n]))
		if privateAddr(ip) && !seen[ip] && strings.HasPrefix(msg, "http/1.1 200") && strings.Contains(msg, "mediarenderer") {
			ips = append(ips, ip)
			seen[ip] = true
		}
	}
	return ips
}

func readNeighbors() map[string]string {
	m := map[string]string{}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	path := filepath.Join(os.Getenv("SystemRoot"), "System32", "arp.exe")
	if !filepath.IsAbs(path) {
		return m
	}
	cmd := exec.CommandContext(ctx, path, "-a")
	hideProcess(cmd)
	data, _ := cmd.Output()
	for _, line := range strings.Split(string(data), "\n") {
		fields := strings.Fields(line)
		if len(fields) < 2 || !privateAddr(fields[0]) {
			continue
		}
		mac, e := net.ParseMAC(fields[1])
		if e == nil && len(mac) == 6 && mac[0]&1 == 0 && mac.String() != "00:00:00:00:00:00" {
			m[fields[0]] = mac.String()
		}
	}
	return m
}

type deviceManager struct {
	sync.Mutex
	file string
	list []speaker
}

func (d *deviceManager) save() error {
	for i := range d.list {
		if d.list[i].Profile == "" {
			d.list[i].Profile = rand.Text()
		}
	}
	data, err := json.Marshal(d.list)
	if err != nil {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(d.file), "speakers-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	_, err = tmp.Write(data)
	end := tmp.Close()
	if err != nil {
		return err
	}
	if end != nil {
		return end
	}
	return os.Rename(tmp.Name(), d.file)
}

// Some XiaoAI speakers do not advertise a UPnP renderer. Only consider
// known Xiaomi OUIs from the local neighbor cache. Web88 confirms identity.
func addXiaomiNeighbors(ips, neighbors map[string]string) {
	for ip, mac := range neighbors {
		if !privateAddr(ip) || len(mac) != 17 || len(ips) >= 64 {
			continue
		}
		switch strings.ToLower(mac[:8]) {
		case "8c:de:f9", "64:09:80", "28:6c:07", "34:ce:00", "78:11:dc", "44:23:7c", "50:64:2b", "04:cf:8c", "7c:49:eb", "24:cf:24", "58:44:98", "f0:b4:29":
			ips[ip] = ""
		}
	}
}
func (d *deviceManager) refresh(discover bool) {
	ips := map[string]string{}
	if discover {
		for _, ip := range discoverSpeakers() {
			ips[ip] = ""
		}
	}
	neighbors := readNeighbors()
	if discover {
		addXiaomiNeighbors(ips, neighbors)
	}
	for _, s := range d.list {
		ips[s.IP] = ""
		if s.MAC != "" {
			for ip, mac := range neighbors {
				if s.MAC == mac {
					ips[ip] = ""
				}
			}
		}
	}
	type result struct{ ip, ver string }
	ch := make(chan result, len(ips))
	for ip := range ips {
		go func(addr string) { ch <- result{addr, readVersion(addr)} }(ip)
	}
	for i := len(ips); i > 0; i-- {
		v := <-ch
		ips[v.ip] = v.ver
	}
	neighbors = readNeighbors()
	reserved := map[string]bool{}
	for _, x := range d.list {
		reserved[x.IP] = true
	}
	known := map[string]bool{}
	for i, s := range d.list {
		if s.MAC != "" && neighbors[s.IP] != s.MAC {
			for ip, mac := range neighbors {
				if mac == s.MAC && ips[ip] != "" && !reserved[ip] {
					s.IP = ip
					reserved[ip] = true
					break
				}
			}
		}
		mac := neighbors[s.IP]
		s.Conflict = s.MAC != "" && ips[s.IP] != "" && mac != s.MAC
		s.Online = ips[s.IP] != "" && !s.Conflict
		if s.Online {
			s.Version = ips[s.IP]
			if s.MAC == "" {
				s.MAC = mac
			}
		}
		d.list[i] = s
		known[s.IP] = true
	}
	for ip, v := range ips {
		if discover && !known[ip] && v != "" && len(d.list) < 32 {
			d.list = append(d.list, speaker{IP: ip, Name: "小爱音箱", Version: v, Online: true, MAC: neighbors[ip]})
		}
	}
}

func registerDevices(mux *http.ServeMux, a *App) {
	d := &deviceManager{file: filepath.Join(a.dataDir, "speakers.json"), list: []speaker{}}
	if data, e := os.ReadFile(d.file); e == nil {
		var rows []speaker
		if json.Unmarshal(data, &rows) == nil {
			for _, row := range rows {
				if privateAddr(row.IP) && len(d.list) < 32 {
					row.Online = false
					row.Bound = false
					d.list = append(d.list, row)
				}
			}
		}
	}
	mux.HandleFunc("/api/devices", func(w http.ResponseWriter, r *http.Request) {
		host, _, _ := net.SplitHostPort(r.Host)
		peer, _, _ := net.SplitHostPort(r.RemoteAddr)
		if peer != "127.0.0.1" || r.Method != "POST" || host != "127.0.0.1" || r.Header.Get("Origin") != "http://"+r.Host || r.Header.Get("Content-Type") != "application/json" {
			http.Error(w, "local request required", 403)
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		fail := func(msg string) { a.writeJSON(w, 400, map[string]any{"error": msg}) }
		var req struct{ Action, IP, Name, Password string }
		if json.NewDecoder(io.LimitReader(r.Body, 1024)).Decode(&req) != nil {
			fail("参数错误")
			return
		}
		d.Lock()
		defer d.Unlock()
		idx := -1
		for i, x := range d.list {
			if x.IP == req.IP {
				idx = i
				break
			}
		}
		req.Name = strings.TrimSpace(req.Name)
		switch req.Action {
		case "refresh", "discover":
			d.refresh(req.Action == "discover")
		case "add":
			if !privateAddr(req.IP) || len([]rune(req.Name)) > 30 || req.Name == "" {
				fail("请填写设备名和局域网 IPv4 地址")
				return
			}
			if idx < 0 {
				if len(d.list) >= 32 {
					fail("设备列表已满")
					return
				}
				ver := readVersion(req.IP)
				if ver == "" {
					fail("未找到 LX06，请确认 IP 和 Web88 服务")
					return
				}
				mac := readNeighbors()[req.IP]
				for i, x := range d.list {
					if mac != "" && x.MAC == mac {
						idx = i
						break
					}
				}
				s := speaker{IP: req.IP, Name: req.Name, Version: ver, Online: true, MAC: mac}
				if idx >= 0 {
					d.list[idx] = s
				} else {
					d.list = append(d.list, s)
				}
			} else {
				d.list[idx].Name = req.Name
			}
		case "remove":
			if idx < 0 {
				fail("未找到设备")
				return
			}
			s := d.list[idx]
			if validSiteProfile(s.Profile) {
				os.Remove(d.sessionPath(s))
			}
			d.list = append(d.list[:idx], d.list[idx+1:]...)
		case "web", "login", "bind", "unbind", "check":
			if idx < 0 || !privateAddr(req.IP) || readVersion(req.IP) == "" {
				fail("请刷新设备列表并确认音箱在线")
				return
			}
			s := d.list[idx]
			if mac := readNeighbors()[s.IP]; s.MAC != "" && s.MAC != mac {
				fail("此地址的设备已变化，请重新添加")
				return
			}
			s.Online = true
			s.Conflict = false
			d.list[idx] = s
			switch req.Action {
			case "bind":
				if err := d.bind(s, req.Password); err != nil {
					fail(err.Error())
					return
				}
				d.list[idx].Bound = true
			case "unbind":
				d.unbind(s)
				d.list[idx].Bound = false
			case "web":
				if openInDefaultBrowser("http://"+s.IP+":88/") != nil {
					fail("无法打开 Web88")
					return
				}
				a.writeJSON(w, 200, map[string]any{"ok": true})
				return
			case "login", "check":
				if err := d.recheck(&d.list[idx]); err != nil {
					fail(err.Error())
					return
				}
				if req.Action == "login" {
					a.writeJSON(w, 200, map[string]any{"profile": s.Profile})
					return
				}
				msg, err := checkSpeakerMusic(s.baseURL(), d.session(s))
				if err != nil {
					fail(err.Error())
					return
				}
				a.writeJSON(w, 200, map[string]any{"message": msg})
				return
			}
		default:
			fail("不支持的操作")
			return
		}
		if req.Action == "refresh" || req.Action == "discover" {
			var wg sync.WaitGroup
			for i := range d.list {
				wg.Add(1)
				go func(s *speaker) { defer wg.Done(); d.recheck(s) }(&d.list[i])
			}
			wg.Wait()
		}
		if e := d.save(); e != nil {
			fail("设备列表未保存，请检查 data 目录权限")
			return
		}
		a.writeJSON(w, 200, map[string]any{"list": d.list})
	})
}
