// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"encoding/base64"
	"encoding/json"
	"io"
	"net/http"
	"net/url"
	"strings"
	"testing"

	"github.com/guohuiyuan/music-lib/model"
)

func TestNeteaseUsesActualPreviewDuration(t *testing.T) {
	song := model.Song{Name: "十年", Artist: "陈奕迅", Duration: 205}
	var media neteaseMedia
	if err := json.Unmarshal([]byte(`{"code":200,"url":"https://fixture.invalid/track.mp3","time":205000,"freeTrialInfo":{"start":10,"end":40}}`), &media); err != nil {
		t.Fatal(err)
	}
	item, ok := neteaseTrackFromMedia(song, media)
	if !ok || item.Quality != "preview" || item.DurationMS != 30000 {
		t.Fatalf("incorrect preview metadata: %#v", item)
	}
	media.Trial, media.Time = nil, 205000
	item, ok = neteaseTrackFromMedia(song, media)
	if !ok || item.Quality != "full" || item.DurationMS != 205000 {
		t.Fatalf("incorrect full track metadata: %#v", item)
	}
}

type testRoundTripper func(*http.Request) (*http.Response, error)

func (f testRoundTripper) RoundTrip(request *http.Request) (*http.Response, error) {
	return f(request)
}

func TestQishuiSMSUsesProviderAndPreservesTheVerificationCookie(t *testing.T) {
	phone := phoneForQishui(" 13800138000 ")
	if phone != "86 13800138000" || phoneForQishui("13800138000;") != "" {
		t.Fatal("phone normalization is incorrect")
	}
	client := &http.Client{Transport: testRoundTripper(func(r *http.Request) (*http.Response, error) {
		if r.Method != http.MethodPost || r.URL.Scheme != "https" || r.URL.Host != "api.qishui.com" ||
			r.URL.Path != "/passport/web/sms_login/" || r.Header.Get("Cookie") != "csrf=fixture" {
			t.Fatal("phone verification did not use the provider session")
		}
		if err := r.ParseForm(); err != nil || r.PostForm.Get("mobile") != phone || r.PostForm.Get("code") != "123456" {
			t.Fatal("phone verification payload was not forwarded")
		}
		return &http.Response{
			StatusCode: http.StatusOK,
			Header:     http.Header{"Set-Cookie": {"sessionid=fixture; Secure; HttpOnly"}},
			Body:       io.NopCloser(strings.NewReader(`{"message":"success"}`)),
		}, nil
	})}
	reply, cookies, err := qishuiSMSRequest(client, qishuiDesktopID{Device: "123", Install: "456", UUID: "fixture"}, "sms_login",
		url.Values{"mobile": {phone}, "code": {"123456"}},
		[]*http.Cookie{{Name: "csrf", Value: "fixture"}})
	if err != nil || reply.Message != "success" || len(cookies) != 1 || cookies[0].Name != "sessionid" {
		t.Fatal("verification response did not return an account session")
	}
}

func TestAccountTransportKeepsCredentialsOnProviderTLS(t *testing.T) {
	called := false
	transport := accountTransport{domain: "kugou.com", base: testRoundTripper(func(r *http.Request) (*http.Response, error) {
		called = true
		if r.URL.Scheme != "https" || r.Header.Get("Cookie") != "token=fixture" || r.Header.Get("X-Real-IP") != "" {
			t.Fatal("unexpected outgoing account request")
		}
		return &http.Response{StatusCode: http.StatusOK}, nil
	})}
	request, _ := http.NewRequest("GET", "http://songsearch.kugou.com/catalog", nil)
	request.Header.Set("Cookie", "token=fixture")
	request.Header.Set("X-Real-IP", "192.0.2.1")
	if _, err := transport.RoundTrip(request); err != nil || !called || request.URL.Scheme != "http" {
		t.Fatal("provider request did not go through TLS without modifying the original")
	}
	called = false
	other, _ := http.NewRequest("GET", "https://kugou.com.fixture.invalid/catalog", nil)
	if _, err := transport.RoundTrip(other); err == nil || called {
		t.Fatal("account request escaped the provider domain")
	}
}

func TestQishuiPrefersProviderQRWithSafeURLFallback(t *testing.T) {
	qr := qrImage("netease", &model.QRLoginSession{URL: "https://example.org/qr"})
	if raw, err := base64.StdEncoding.DecodeString(qr); err != nil || len(raw) == 0 {
		t.Fatal("fixture is not a QR image")
	}
	session := &model.QRLoginSession{URL: "https://example.org/fallback", ImageURL: "data:image/png;base64," + qr}
	if displayed := qrImage("qishui", session); displayed == "" || displayed != suppliedQRImage(session.ImageURL) {
		t.Fatal("汽水 did not display the supplied QR")
	}
	session.ImageURL = "https://example.org/not-read"
	if displayed := qrImage("qishui", session); displayed == "" || displayed != qrImage("netease", session) {
		t.Fatal("汽水 did not fall back to the validated URL")
	}
}

func TestLoginProgressDistinguishesVerificationAndTemporaryStates(t *testing.T) {
	for _, tc := range []struct {
		status         model.QRLoginStatus
		upstream, want string
		extra          map[string]string
		qr, terminal   bool
	}{
		{model.QRLoginStatusScanned, "", "已扫码", nil, false, false},
		{model.QRLoginStatusScanned, "已扫码确认，等待登录结果", "手机已确认", nil, false, false},
		{model.QRLoginStatusScanned, "secret", "短信验证", map[string]string{"need_sms": "true", "verify_params": "secret"}, false, true},
		{model.QRLoginStatusFailed, "secret", "短信验证", map[string]string{"error_code": "2046"}, false, true},
		{model.QRLoginStatusWaiting, "", "限制查询", map[string]string{"rate_limited": "true"}, true, false},
		{model.QRLoginStatusExpired, "", "已过期", nil, false, true},
	} {
		message, qr, terminal := loginProgress(&model.QRLoginResult{Status: tc.status, Message: tc.upstream, Extra: tc.extra})
		if !strings.Contains(message, tc.want) || strings.Contains(message, "secret") || qr != tc.qr || terminal != tc.terminal {
			t.Errorf("unexpected progress for %s: %q, %v, %v", tc.status, message, qr, terminal)
		}
	}
}

func TestSessionRequiresProviderCredential(t *testing.T) {
	for _, tc := range []struct {
		name, cookie string
		want         bool
	}{
		{"qishui", "sessionid=test", true},
		{"netease", "__csrf=test; MUSIC_U=test", true},
		{"kugou", "userid=42; token=test", true},
		{"kugou", "token=test", false},
		{"qishui", "passport_csrf_token=test", false},
		{"netease", "MUSIC_U=; other=test", false},
		{"qq", "qm_keyst=test\r\nInjected: x", false},
		{"netease", "MUSIC_U=" + strings.Repeat("x", maxCookieBytes), false},
	} {
		if validSession(tc.name, tc.cookie) != tc.want {
			t.Errorf("provider %s accepted wrong credential format", tc.name)
		}
	}
}

func TestQishuiSuggestionRequiresExactTrackMetadata(t *testing.T) {
	for _, tc := range []struct {
		title, artist string
		want          bool
	}{
		{"晴天", "周杰伦", true},
		{"晴天", "周杰伦 / 合作歌手", true},
		{"晴天", "时光棍", false},
		{"晴天", "周杰伦模仿者", false},
		{"晴天 (吉他版)", "周杰伦", false},
	} {
		song := model.Song{Name: tc.title, Artist: tc.artist}
		if got := qishuiSongMatches(song, "晴天", "周杰伦"); got != tc.want {
			t.Errorf("title=%q artist=%q match=%v, want %v", tc.title, tc.artist, got, tc.want)
		}
	}
}

func TestQRCodeUsesLocalPNGOnly(t *testing.T) {
	valid := qrImage("netease", &model.QRLoginSession{URL: "https://music.163.com/login?codekey=test"})
	if !strings.HasPrefix(valid, "iVBORw0KGgo") {
		t.Fatal("missing PNG QR")
	}
	for _, address := range []string{"javascript:alert(1)", "http://music.163.com/", "https://user:pass@music.163.com/"} {
		if qrImage("netease", &model.QRLoginSession{URL: address}) != "" {
			t.Errorf("accepted QR address %s", address)
		}
	}
}
