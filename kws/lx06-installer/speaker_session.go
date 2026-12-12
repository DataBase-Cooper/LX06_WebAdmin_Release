package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"time"
)

var expiredSession = errors.New("音箱绑定已失效，请重新验证 Web88 密码")
var unreachable = errors.New("音箱连接失败，请检查网络及 Web88 服务")
var badPassword = errors.New("该音箱密码不对，请重新输入 Web88 密码")

func speakerRequest(base, path, session string, payload any, out any) (string, error) {
	method := "GET"
	var buf bytes.Buffer
	if payload != nil {
		method = "POST"
		if json.NewEncoder(&buf).Encode(payload) != nil {
			return "", unreachable
		}
	}
	req, e := http.NewRequest(method, base+path, &buf)
	if e != nil {
		return "", unreachable
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Origin", base)
	req.Header.Set("Referer", base+"/")
	if session != "" {
		req.AddCookie(&http.Cookie{Name: "webd", Value: session})
	}
	c := http.Client{Timeout: 5 * time.Second, Transport: &http.Transport{DisableKeepAlives: true}, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	res, e := c.Do(req)
	if e != nil {
		return "", unreachable
	}
	defer res.Body.Close()
	if res.StatusCode == 401 {
		if path == "/api/login" {
			return "", badPassword
		}
		return "", expiredSession
	}
	if res.StatusCode != 200 {
		return "", errors.New("音箱拒绝操作，请检查音乐脚本版本或稍后重试")
	}
	if out != nil && json.NewDecoder(io.LimitReader(res.Body, 128<<10)).Decode(out) != nil {
		return "", unreachable
	}
	for _, c := range res.Cookies() {
		if c.Name == "webd" && c.Value != "" {
			return c.Value, nil
		}
	}
	return "", nil
}
func loginSpeaker(base, password string) (string, error) {
	if len(password) == 0 || len(password) > 255 {
		return "", errors.New("请输入有效的 Web88 密码")
	}
	var result struct{ OK bool }
	token, e := speakerRequest(base, "/api/login", "", map[string]string{"password": password}, &result)
	if e != nil {
		return "", e
	}
	if token == "" || !result.OK {
		return "", errors.New("音箱没有确认登录")
	}
	if e = verifySession(base, token); e != nil {
		return "", e
	}
	return token, nil
}
func verifySession(base, token string) error {
	if token == "" {
		return expiredSession
	}
	var result struct{ OK bool }
	_, e := speakerRequest(base, "/api/system-stats", token, nil, &result)
	if e != nil {
		return e
	}
	if !result.OK {
		return expiredSession
	}
	return nil
}
func (s speaker) baseURL() string { return "http://" + s.IP + ":88" }
func (d *deviceManager) sessionPath(s speaker) string {
	return filepath.Join(filepath.Dir(d.file), "binding-"+s.Profile+".dat")
}
func (d *deviceManager) session(s speaker) string {
	if !validSiteProfile(s.Profile) || !s.Online || s.Conflict {
		return ""
	}
	data, e := os.ReadFile(d.sessionPath(s))
	if e != nil {
		return ""
	}
	raw, e := protectBinding(data, s.Profile+s.MAC, true)
	if e != nil {
		return ""
	}
	return string(raw)
}
func (d *deviceManager) bind(s speaker, pw string) error {
	if !validSiteProfile(s.Profile) {
		return expiredSession
	}
	token, e := loginSpeaker(s.baseURL(), pw)
	if e != nil {
		return e
	}
	buf, e := protectBinding([]byte(token), s.Profile+s.MAC, false)
	if e != nil || os.WriteFile(d.sessionPath(s), buf, 0600) != nil {
		return errors.New("未能安全保存绑定，请检查电脑账户与目录权限")
	}
	return nil
}
func (d *deviceManager) recheck(s *speaker) error {
	tok := d.session(*s)
	s.Bound = false
	if tok == "" {
		return expiredSession
	}
	e := verifySession(s.baseURL(), tok)
	s.Bound = e == nil
	if e == expiredSession {
		os.Remove(d.sessionPath(*s))
	}
	return e
}
func (d *deviceManager) unbind(s speaker) {
	if !validSiteProfile(s.Profile) {
		return
	}
	if tok := d.session(s); tok != "" {
		speakerRequest(s.baseURL(), "/api/logout", tok, struct{}{}, nil)
	}
	os.Remove(d.sessionPath(s))
}
func checkSpeakerMusic(base, session string) (string, error) {
	const name = "online_music_mcp.sh"
	_, e := speakerRequest(base, "/api/apps/extension/action", session, map[string]any{"name": name, "action": "douyin-check", "values": map[string]string{}}, nil)
	if e != nil {
		return "", e
	}
	until := time.Now().Add(22 * time.Second)
	for time.Now().Before(until) {
		time.Sleep(450 * time.Millisecond)
		var state struct {
			OK, Running bool
			Exit        int
			Event       struct{ Message string }
		}
		_, e = speakerRequest(base, "/api/apps/extension/state?name="+name, session, nil, &state)
		if e != nil {
			return "", e
		}
		if state.Running || !state.OK {
			continue
		}
		switch state.Event.Message {
		case "音箱抖音搜歌自检通过":
			if state.Exit == 0 {
				return "该音箱的抖音搜歌自检通过", nil
			}
		case "音箱未登录抖音", "音箱抖音登录已失效", "音箱抖音自检暂未通过":
			return "", errors.New(state.Event.Message)
		}
	}
	return "", errors.New("未收到自检结果，请检查音箱的音乐脚本版本和网络")
}
