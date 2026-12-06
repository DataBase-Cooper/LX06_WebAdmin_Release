// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"bytes"
	"encoding/base64"
	"encoding/json"
	"image"
	"image/color"
	_ "image/gif"
	_ "image/jpeg"
	"image/png"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/kugou"
	"github.com/guohuiyuan/music-lib/model"
	"github.com/guohuiyuan/music-lib/netease"
	qrcode "github.com/skip2/go-qrcode"
)

const accounts = "/data/lx06/music-accounts"
const maxCookieBytes = 8192

type provider struct {
	create func() (*model.QRLoginSession, error)
	check  func(string) (*model.QRLoginResult, error)
	scan   string
}

func providerFor(name string) (provider, bool) {
	switch name {
	case "bilibili":
		return bilibiliQRProvider(http.DefaultClient), true
	case "qishui":
		return qishuiDesktopQRProvider(), true
	case "netease":
		return provider{netease.CreateQRLogin, netease.CheckQRLogin, "请用网易云音乐扫一扫，扫码后在手机上确认。"}, true
	case "kugou":
		return provider{kugou.CreateQRLogin, kugou.CheckQRLogin, "请用酷狗音乐扫一扫，并在手机上确认。"}, true
	default:
		return provider{}, false
	}
}

type event struct {
	Message string `json:"message"`
	QR      string `json:"qr,omitempty"`
	Step    string `json:"step,omitempty"`
}

func validSession(name, cookie string) bool {
	if len(cookie) == 0 || len(cookie) > maxCookieBytes || strings.ContainsAny(cookie, "\r\n\x00") {
		return false
	}
	var account, session bool
	for _, item := range strings.Split(cookie, ";") {
		key, value, found := strings.Cut(strings.TrimSpace(item), "=")
		if !found || strings.TrimSpace(value) == "" {
			continue
		}
		switch name {
		case "bilibili":
			account = account || key == "DedeUserID"
			session = session || key == "SESSDATA"
		case "qishui":
			if key == "sessionid" || key == "sessionid_ss" {
				return true
			}
		case "netease":
			if key == "MUSIC_U" {
				return true
			}
		case "kugou":
			account = account || key == "userid"
			session = session || key == "token"
		}
	}
	return account && session
}

func saveAccount(name, cookie string) bool {
	if err := os.Mkdir(accounts, 0700); err != nil && !os.IsExist(err) {
		return false
	}
	info, err := os.Lstat(accounts)
	if err != nil || !info.IsDir() || info.Mode().Perm() != 0700 {
		return false
	}
	f, err := os.CreateTemp(accounts, ".login-")
	if err != nil {
		return false
	}
	defer os.Remove(f.Name())
	_, err = io.WriteString(f, cookie)
	if err == nil {
		err = f.Sync()
	}
	closed := f.Close()
	return err == nil && closed == nil && os.Rename(f.Name(), filepath.Join(accounts, name)) == nil
}

func loadAccount(name string) string {
	f, err := os.Open(filepath.Join(accounts, name))
	if err != nil {
		return ""
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil || !info.Mode().IsRegular() || info.Mode().Perm() != 0600 {
		return ""
	}
	raw, err := io.ReadAll(io.LimitReader(f, maxCookieBytes+1))
	if err != nil || !validSession(name, string(raw)) {
		return ""
	}
	return string(raw)
}

func qrImage(name string, s *model.QRLoginSession) string {
	if name == "qishui" {
		if qr := suppliedQRImage(s.ImageURL); qr != "" {
			return qr
		}
	}
	address, err := url.Parse(s.URL)
	if err != nil || address.Scheme != "https" || address.Host == "" || address.User != nil || len(s.URL) > 1024 {
		return ""
	}
	raw, err := qrcode.Encode(s.URL, qrcode.Medium, -3)
	if err != nil {
		return ""
	}
	return encodeQR(raw)
}

func suppliedQRImage(source string) string {
	var raw []byte
	kind, data, _ := strings.Cut(source, ",")
	switch kind {
	case "data:image/png;base64", "data:image/jpeg;base64", "data:image/gif;base64", "data:image/jpg;base64":
		if len(data) <= 32768 {
			raw, _ = base64.StdEncoding.DecodeString(data)
		}
	}
	cfg, _, err := image.DecodeConfig(bytes.NewReader(raw))
	if err != nil || cfg.Width < 21 || cfg.Width > 512 || cfg.Height != cfg.Width {
		return ""
	}
	src, _, err := image.Decode(bytes.NewReader(raw))
	if err != nil {
		return ""
	}
	dst := image.NewPaletted(src.Bounds(), color.Palette{color.White, color.Black})
	for y := src.Bounds().Min.Y; y < src.Bounds().Max.Y; y++ {
		for x := src.Bounds().Min.X; x < src.Bounds().Max.X; x++ {
			if color.GrayModel.Convert(src.At(x, y)).(color.Gray).Y < 128 {
				dst.SetColorIndex(x, y, 1)
			}
		}
	}
	var encoded bytes.Buffer
	if png.Encode(&encoded, dst) != nil {
		return ""
	}
	return encodeQR(encoded.Bytes())
}

func encodeQR(raw []byte) string {
	result := base64.StdEncoding.EncodeToString(raw)
	if len(result) > 6144 {
		return ""
	}
	return result
}

// Translate only known SDK states. Provider text and challenge data can contain
// private account details and must never reach the extension event stream.
func loginProgress(r *model.QRLoginResult) (message string, keepQR bool, terminal bool) {
	switch {
	case r.Extra["need_sms"] == "true" || r.Extra["error_code"] == "2046":
		return "汽水音乐要求短信验证，当前登录入口暂不支持此步骤。", false, true
	case r.Extra["rate_limited"] == "true":
		return "平台暂时限制查询，正在等待恢复。", r.Status == model.QRLoginStatusWaiting, false
	case r.Status == model.QRLoginStatusScanned:
		if r.Message == "已扫码确认，等待登录结果" {
			return "手机已确认，正在等待平台返回登录结果。", false, false
		}
		return "已扫码，请在手机上确认。", false, false
	case r.Status == model.QRLoginStatusExpired:
		return "二维码已过期，请重新登录。", false, true
	case r.Status == model.QRLoginStatusFailed:
		if code, err := strconv.Atoi(r.Extra["error_code"]); r.Source == "qishui" && err == nil && code > 0 && code < 100000 {
			return "汽水未受理扫码授权（平台错误码 " + strconv.Itoa(code) + "）。", false, true
		}
		return "平台未完成授权，请在手机上确认账号状态后重试。", false, true
	default:
		return "", false, false
	}
}

func login(name string, p provider, output *json.Encoder) int {
	s, err := p.create()
	if err != nil || s == nil || s.Key == "" {
		output.Encode(event{Message: "平台未返回登录二维码，请稍后重试。"})
		return 1
	}
	qr := qrImage(name, s)
	if qr == "" {
		output.Encode(event{Message: "平台返回的二维码无法显示，请稍后重试。"})
		return 1
	}
	if output.Encode(event{Message: p.scan, QR: qr}) != nil {
		return 1
	}
	expires := time.Now().Add(3 * time.Minute)
	if s.ExpiresAt > 0 && time.Unix(s.ExpiresAt, 0).Before(expires) {
		expires = time.Unix(s.ExpiresAt, 0)
	}
	scanned, failures, rateLimits := false, 0, 0
	const rateLimitFailure = "汽水音乐限制了授权查询，本次登录未完成。请稍后重试。"
	lastMessage := p.scan
	for time.Now().Before(expires) {
		time.Sleep(3 * time.Second)
		if !time.Now().Before(expires) {
			break
		}
		r, err := p.check(s.Key)
		if err != nil || r == nil {
			failures++
			if failures >= 3 {
				output.Encode(event{Message: "连续三次无法查询登录状态，请检查网络后重试。"})
				return 1
			}
			continue
		}
		failures = 0
		if r.Status == model.QRLoginStatusSuccess {
			if validSession(name, r.Cookie) && saveAccount(name, r.Cookie) {
				output.Encode(event{Message: "已登录，账号会在之后的点歌中使用。"})
				return 0
			}
			output.Encode(event{Message: "未能保存经过确认的登录，请重试。"})
			return 1
		}
		if r.Extra["throttled"] == "true" && r.Extra["rate_limited"] != "true" {
			continue // A cached response is not a new platform status.
		}
		if name == "qishui" && r.Extra["rate_limited"] == "true" {
			rateLimits++
			if rateLimits >= 2 {
				output.Encode(event{Message: rateLimitFailure})
				return 1
			}
		} else {
			rateLimits = 0
		}
		scanned = scanned || r.Status == model.QRLoginStatusScanned
		message, keepQR, terminal := loginProgress(r)
		if message == "" && !scanned {
			message, keepQR = p.scan, true
		}
		if message != "" && message != lastMessage {
			progress := event{Message: message}
			if keepQR && !scanned {
				progress.QR = qr
			}
			if output.Encode(progress) != nil {
				return 1
			}
			lastMessage = message
		}
		if terminal {
			return 1
		}
	}
	if rateLimits > 0 {
		output.Encode(event{Message: rateLimitFailure})
	} else if scanned {
		output.Encode(event{Message: "已扫码，但平台未在限时内返回登录结果，请重新登录。"})
	} else {
		output.Encode(event{Message: "等待扫码超时，请重新登录。"})
	}
	return 1
}

func main() {
	if len(os.Args) != 3 && len(os.Args) != 6 {
		os.Exit(2)
	}
	name, action := os.Args[1], os.Args[2]
	output := json.NewEncoder(os.Stdout)
	if name == "free" && action == "search" && len(os.Args) == 6 {
		os.Exit(freeMusicSearch(os.Args[3], os.Args[4], os.Args[5], output))
	}
	if len(os.Args) == 3 && name == "accounts" && action == "status" {
		states := make(map[string]bool, 4)
		for _, provider := range []string{"qishui", "kugou", "netease", "bilibili"} {
			states[provider] = loadAccount(provider) != ""
		}
		if output.Encode(states) != nil {
			os.Exit(1)
		}
		return
	}
	p, ok := providerFor(name)
	if !ok {
		os.Exit(2)
	}
	http.DefaultClient.Timeout = 8 * time.Second
	switch {
	case name == "qishui" && (action == "sms-send" || action == "sms-confirm") && len(os.Args) == 3:
		os.Exit(qishuiSMS(action, os.Stdin, output))
	case action == "login" && len(os.Args) == 3 && p.create != nil:
		os.Exit(login(name, p, output))
	case name != "bilibili" && action == "search" && len(os.Args) == 6:
		switch name {
		case "kugou":
			http.DefaultTransport = accountTransport{base: http.DefaultTransport, domain: "kugou.com"}
		case "netease":
			http.DefaultTransport = accountTransport{base: http.DefaultTransport, domain: "163.com"}
		}
		// The calling script also bounds process startup. Preserve any
		// complete results already emitted if further requests stall.
		timer := time.AfterFunc(4400*time.Millisecond, func() { os.Exit(0) })
		code := search(name, os.Args[3], os.Args[4], os.Args[5], output)
		timer.Stop()
		os.Exit(code)
	default:
		os.Exit(2)
	}
}
