package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/jchv/go-webview2/pkg/edge"
)

const (
	musicScriptName = "online_music_mcp.sh"
	maxCookieBytes  = 1900
)

// Priority order of Douyin cookies needed for authenticated web search.
// Keeping only the essential keys stays well under Web88's 2048-byte field cap.
var douyinCookiePriority = []string{
	"sessionid",
	"sessionid_ss",
	"sid_guard",
	"sid_tt",
	"uid_tt",
	"uid_tt_ss",
	"ttwid",
	"odin_tt",
	"passport_csrf_token",
	"passport_csrf_token_default",
	"msToken",
	"s_v_web_id",
	"csrf_session_id",
	"store-region",
	"store-region-src",
}

func sanitizeCookieToken(s string) string {
	var b strings.Builder
	b.Grow(len(s))
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c >= 0x20 && c < 0x7f && c != ';' && c != '\r' && c != '\n' {
			b.WriteByte(c)
		}
	}
	return strings.TrimSpace(b.String())
}

// ExtractDouyinCookies picks the essential Douyin auth cookies (including HttpOnly)
// into a single HTTP Cookie header string bounded to <= maxCookieBytes.
func ExtractDouyinCookies(cookies []edge.Cookie) (cookieHeader string, hasSession bool) {
	byName := make(map[string]string, len(cookies))
	for _, c := range cookies {
		dom := strings.ToLower(strings.TrimPrefix(strings.TrimSpace(c.Domain), "."))
		if dom != "" && dom != "douyin.com" && !strings.HasSuffix(dom, ".douyin.com") &&
			dom != "bytedance.com" && !strings.HasSuffix(dom, ".bytedance.com") {
			continue
		}
		name := sanitizeCookieToken(c.Name)
		val := sanitizeCookieToken(c.Value)
		if name == "" || val == "" {
			continue
		}
		// Prefer .douyin.com or www.douyin.com over narrow subdomains when duplicated.
		if _, exists := byName[name]; !exists || dom == "douyin.com" || dom == "www.douyin.com" {
			byName[name] = val
		}
	}

	if byName["sessionid"] != "" || byName["sessionid_ss"] != "" || byName["sid_guard"] != "" {
		hasSession = true
	}
	if !hasSession {
		return "", false
	}

	var parts []string
	totalLen := 0
	for _, key := range douyinCookiePriority {
		val := byName[key]
		if val == "" {
			continue
		}
		pair := key + "=" + val
		addLen := len(pair)
		if len(parts) > 0 {
			addLen += 2 // "; "
		}
		if totalLen+addLen > maxCookieBytes {
			continue
		}
		parts = append(parts, pair)
		totalLen += addLen
	}
	return strings.Join(parts, "; "), true
}

// NormalizeSpeakerBaseURL turns "192.0.2.16", "192.0.2.16:88", or "http://192.0.2.16:88/"
// into "http://192.0.2.16:88".
func NormalizeSpeakerBaseURL(raw string) (string, error) {
	s := strings.TrimSpace(raw)
	if s == "" {
		return "", errors.New("请填写音箱 IP 地址")
	}
	if !strings.Contains(s, "://") {
		s = "http://" + s
	}
	u, err := url.Parse(s)
	if err != nil || u.Host == "" {
		return "", fmt.Errorf("音箱地址格式不正确：%s", raw)
	}
	if u.Scheme != "http" && u.Scheme != "https" {
		return "", errors.New("仅支持 http 或 https 协议")
	}
	host := u.Host
	if !strings.Contains(host, ":") {
		host += ":88"
	}
	return u.Scheme + "://" + host, nil
}

type web88Response struct {
	OK      bool   `json:"ok"`
	Error   string `json:"error"`
	Running bool   `json:"running"`
	Exit    int    `json:"exit"`
	Event   struct {
		Message string `json:"message"`
	} `json:"event"`
}

// autoSyncTracker prevents the 2-second cookie poll timer from repeatedly
// triggering syncs and stacking dialogs when speaker IP/password is wrong or
// when Douyin rotates volatile cookies like msToken in the background.
type autoSyncTracker struct {
	initialChecked       bool
	autoSyncConsumed     bool
	autoPausedAfterError bool
}

// Decide evaluates whether a sync should start for the current cookie observation.
// Manual clicks always proceed (when not already syncing and a session exists);
// automatic background polls attempt at most once per fresh login session and pause on any error.
func (t *autoSyncTracker) Decide(cookieHeader string, hasSession, manual, syncing, alertOpen bool) (shouldSync bool, showInitialStatus bool) {
	firstCheck := !t.initialChecked
	if firstCheck {
		t.initialChecked = true
		if hasSession {
			// Already logged in at startup: never auto-sync on boot; wait for manual click or account switch.
			t.autoSyncConsumed = true
		}
	}
	if !hasSession {
		t.autoSyncConsumed = false
		t.autoPausedAfterError = false
		return false, false
	}
	if syncing {
		return false, false
	}
	if manual {
		return true, false
	}
	if firstCheck {
		return false, true
	}
	if alertOpen || t.autoSyncConsumed || t.autoPausedAfterError {
		return false, false
	}
	t.autoSyncConsumed = true
	return true, false
}

// RecordResult updates state after a sync finishes. Any failure pauses automatic retries
// so the user can calmly fix the speaker IP or Web88 password and click manual sync.
func (t *autoSyncTracker) RecordResult(_ string, err error) {
	t.autoSyncConsumed = true
	t.autoPausedAfterError = (err != nil)
}

// Reset clears tracker memory after explicit logout/account switch.
func (t *autoSyncTracker) Reset() {
	t.autoSyncConsumed = false
	t.autoPausedAfterError = false
}

func web88DoAction(ctx context.Context, speakerInput, password, action string, values map[string]string) (string, error) {
	base, err := NormalizeSpeakerBaseURL(speakerInput)
	if err != nil {
		return "", err
	}
	if strings.TrimSpace(password) == "" {
		return "", errors.New("请填写音箱 Web88 管理员密码")
	}
	jar, _ := cookiejar.New(nil)
	transport := &http.Transport{
		DialContext: (&net.Dialer{
			Timeout:   4 * time.Second,
			KeepAlive: 15 * time.Second,
		}).DialContext,
		ResponseHeaderTimeout: 10 * time.Second,
	}
	defer transport.CloseIdleConnections()
	client := &http.Client{Jar: jar, Transport: transport, Timeout: 12 * time.Second}

	// 1. Login to Web88
	loginBody, _ := json.Marshal(map[string]string{"password": password})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, base+"/api/login", bytes.NewReader(loginBody))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := client.Do(req)
	if err != nil {
		return "", fmt.Errorf("无法连接音箱 Web88（%s），请检查音箱 IP 地址是否正确且与电脑在同一局域网：%v", base, err)
	}
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 16384))
	resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		var er web88Response
		_ = json.Unmarshal(raw, &er)
		if er.Error != "" {
			return "", fmt.Errorf("Web88 登录失败：%s（请检查音箱 IP 与 Web88 管理员密码）", er.Error)
		}
		return "", fmt.Errorf("Web88 登录失败（HTTP %d），请检查音箱 IP 与 Web88 管理员密码", resp.StatusCode)
	}

	// 2. Trigger extension action on online_music_mcp.sh
	if values == nil {
		values = map[string]string{}
	}
	actionBody, _ := json.Marshal(map[string]any{
		"name":   musicScriptName,
		"action": action,
		"values": values,
	})
	req, err = http.NewRequestWithContext(ctx, http.MethodPost, base+"/api/apps/extension/action", bytes.NewReader(actionBody))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Origin", base)
	req.Header.Set("Referer", base+"/")
	resp, err = client.Do(req)
	if err != nil {
		return "", fmt.Errorf("提交抖音登录凭据失败：%v", err)
	}
	raw, _ = io.ReadAll(io.LimitReader(resp.Body, 16384))
	resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		var er web88Response
		_ = json.Unmarshal(raw, &er)
		if er.Error != "" {
			return "", fmt.Errorf("音箱拒绝操作（HTTP %d）：%s\n请确认音箱已上传最新版 online_music_mcp.sh（支持抖音双源）", resp.StatusCode, er.Error)
		}
		return "", fmt.Errorf("音箱拒绝操作（HTTP %d），请确认已上传最新版音乐脚本", resp.StatusCode)
	}

	// 3. Poll extension state until completed
	stateURL := base + "/api/apps/extension/state?name=" + url.QueryEscape(musicScriptName)
	deadline := time.Now().Add(18 * time.Second)
	for time.Now().Before(deadline) {
		select {
		case <-ctx.Done():
			return "", ctx.Err()
		case <-time.After(350 * time.Millisecond):
		}
		req, err = http.NewRequestWithContext(ctx, http.MethodGet, stateURL, nil)
		if err != nil {
			return "", err
		}
		resp, err = client.Do(req)
		if err != nil {
			continue
		}
		raw, _ = io.ReadAll(io.LimitReader(resp.Body, 32768))
		resp.Body.Close()
		var st web88Response
		if json.Unmarshal(raw, &st) != nil {
			continue
		}
		if st.Running {
			continue
		}
		msg := strings.TrimSpace(st.Event.Message)
		if st.Exit != 0 {
			if msg == "" {
				msg = fmt.Sprintf("脚本执行返回错误码 %d", st.Exit)
			}
			return "", errors.New(msg)
		}
		if msg == "" {
			msg = "已成功同步到音箱"
		}
		return msg, nil
	}
	return "", errors.New("等待音箱确认超时，请在 Web88 音乐脚本页面查看当前登录状态")
}

// SyncCookieToSpeaker sends the extracted Douyin cookie header to the LX06 speaker.
func SyncCookieToSpeaker(ctx context.Context, speakerInput, password, cookieHeader string) (string, error) {
	if strings.TrimSpace(cookieHeader) == "" {
		return "", errors.New("未读取到有效的抖音登录 Cookie")
	}
	return web88DoAction(ctx, speakerInput, password, "douyin-save-cookie", map[string]string{
		"douyin_cookie": cookieHeader,
	})
}

// ClearSpeakerDouyin clears stored Douyin credentials on the LX06 speaker.
func ClearSpeakerDouyin(ctx context.Context, speakerInput, password string) (string, error) {
	return web88DoAction(ctx, speakerInput, password, "douyin-logout", map[string]string{})
}

func appDataDir() string {
	base := os.Getenv("LOCALAPPDATA")
	if base == "" {
		base, _ = os.UserConfigDir()
	}
	if base == "" {
		base = os.TempDir()
	}
	return filepath.Join(base, "LX06-DouyinLogin")
}
