package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"

	"github.com/jchv/go-webview2/pkg/edge"
)

func TestExtractDouyinCookies(t *testing.T) {
	cookies := []edge.Cookie{
		{Name: "other_unrelated", Value: "abc", Domain: ".example.com"},
		{Name: "ttwid", Value: "1%7Ctestttwid", Domain: ".douyin.com", IsHttpOnly: true},
		{Name: "sessionid", Value: "sess_value_12345", Domain: ".douyin.com", IsHttpOnly: true},
		{Name: "sid_guard", Value: "guard_67890", Domain: ".douyin.com", IsHttpOnly: true},
		{Name: "msToken", Value: "ms_tok_xyz", Domain: "www.douyin.com"},
		{Name: "sessionid", Value: "ignored_sub", Domain: "sub.douyin.com", IsHttpOnly: true},
	}
	got, ok := ExtractDouyinCookies(cookies)
	if !ok {
		t.Fatal("expected hasSession=true")
	}
	if !strings.Contains(got, "sessionid=sess_value_12345") {
		t.Fatalf("missing sessionid: %q", got)
	}
	if !strings.Contains(got, "sid_guard=guard_67890") || !strings.Contains(got, "ttwid=1%7Ctestttwid") {
		t.Fatalf("missing expected cookies: %q", got)
	}
	if strings.Contains(got, "other_unrelated") {
		t.Fatalf("unexpected non-douyin cookie included: %q", got)
	}
	if len(got) > maxCookieBytes {
		t.Fatalf("cookie header too long: %d", len(got))
	}
}

func TestExtractDouyinCookiesNoSession(t *testing.T) {
	got, ok := ExtractDouyinCookies([]edge.Cookie{
		{Name: "ttwid", Value: "only_ttwid", Domain: ".douyin.com"},
	})
	if ok || got != "" {
		t.Fatalf("expected not logged in, got ok=%v header=%q", ok, got)
	}
}

func TestNormalizeSpeakerBaseURL(t *testing.T) {
	cases := map[string]string{
		"192.0.2.16":            "http://192.0.2.16:88",
		"192.0.2.16:88":         "http://192.0.2.16:88",
		"http://192.0.2.16:88/": "http://192.0.2.16:88",
		"http://10.0.0.5:8088":      "http://10.0.0.5:8088",
	}
	for in, want := range cases {
		got, err := NormalizeSpeakerBaseURL(in)
		if err != nil || got != want {
			t.Fatalf("NormalizeSpeakerBaseURL(%q) = (%q, %v), want %q", in, got, err, want)
		}
	}
}

func TestSyncCookieToSpeakerMockWeb88(t *testing.T) {
	var polls atomic.Int32
	var gotCookie string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/api/login":
			http.SetCookie(w, &http.Cookie{Name: "sid", Value: "web88-test"})
			_, _ = w.Write([]byte(`{"ok":true}`))
		case "/api/apps/extension/action":
			if c, err := r.Cookie("sid"); err != nil || c.Value != "web88-test" {
				http.Error(w, `{"error":"unauthorized"}`, 401)
				return
			}
			var body struct {
				Name   string            `json:"name"`
				Action string            `json:"action"`
				Values map[string]string `json:"values"`
			}
			_ = json.NewDecoder(r.Body).Decode(&body)
			if body.Name != musicScriptName || body.Action != "douyin-save-cookie" {
				http.Error(w, `{"error":"bad action"}`, 400)
				return
			}
			gotCookie = body.Values["douyin_cookie"]
			_, _ = w.Write([]byte(`{"ok":true}`))
		case "/api/apps/extension/state":
			if polls.Add(1) == 1 {
				_, _ = w.Write([]byte(`{"ok":true,"running":true,"exit":0,"event":{"message":"正在验证抖音登录…"}}`))
				return
			}
			_, _ = w.Write([]byte(`{"ok":true,"running":false,"exit":0,"event":{"message":"抖音登录已保存，搜歌自检通过"}}`))
		default:
			http.NotFound(w, r)
		}
	}))
	defer srv.Close()

	msg, err := SyncCookieToSpeaker(context.Background(), srv.URL, "test-only", "sessionid=abc; ttwid=def")
	if err != nil {
		t.Fatalf("SyncCookieToSpeaker failed: %v", err)
	}
	if gotCookie != "sessionid=abc; ttwid=def" {
		t.Fatalf("unexpected cookie sent: %q", gotCookie)
	}
	if !strings.Contains(msg, "抖音登录已保存") {
		t.Fatalf("unexpected message: %q", msg)
	}
}

func TestAutoSyncTrackerStopsLoopAfterError(t *testing.T) {
	var tr autoSyncTracker

	// 1. Startup: not logged in
	if should, initMsg := tr.Decide("", false, false, false, false); should || initMsg {
		t.Fatalf("startup logged-out should not sync: should=%v initMsg=%v", should, initMsg)
	}

	// 2. Fresh QR login detected -> auto-sync fires ONCE
	c1 := "sessionid=abc; msToken=tok1"
	if should, _ := tr.Decide(c1, true, false, false, false); !should {
		t.Fatal("expected first fresh login to trigger auto-sync once")
	}

	// 3. While previous sync failed (e.g. wrong IP or Web88 password), timer ticks repeatedly
	//    AND even if Douyin rotates msToken, auto-sync MUST NOT fire again!
	tr.RecordResult(c1, errors.New("Web88 登录失败：密码错误"))
	for _, ck := range []string{c1, "sessionid=abc; msToken=tok2", "sessionid=abc; msToken=tok3"} {
		if should, _ := tr.Decide(ck, true, false, false, false); should {
			t.Fatalf("auto-sync must stay paused after error (cookie=%q)", ck)
		}
	}

	// 4. Manual click MUST still work after user edits IP/password
	if should, _ := tr.Decide("sessionid=abc; msToken=tok3", true, true, false, false); !should {
		t.Fatal("manual sync click must proceed after error")
	}
	// Manual click succeeds -> stays consumed for this session even if msToken rotates
	tr.RecordResult("sessionid=abc; msToken=tok3", nil)
	for _, ck := range []string{"sessionid=abc; msToken=tok3", "sessionid=abc; msToken=tok4"} {
		if should, _ := tr.Decide(ck, true, false, false, false); should {
			t.Fatalf("already-synced session must not re-sync automatically on cookie rotation (%q)", ck)
		}
	}

	// 5. Explicit clear/logout resets state so a new account login auto-syncs once again
	tr.Reset()
	if should, _ := tr.Decide("sessionid=newuser; msToken=tok9", true, false, false, false); !should {
		t.Fatal("fresh login after Reset should auto-sync once")
	}
	// While alert dialog is open, timer must not trigger
	tr.Reset()
	if should, _ := tr.Decide("sessionid=newuser; msToken=tok9", true, false, false, true); should {
		t.Fatal("auto-sync must not trigger while an alert dialog is open")
	}
}

func TestSyncCookieToSpeakerAuthFailure(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/api/login" {
			http.Error(w, `{"error":"密码错误"}`, http.StatusUnauthorized)
			return
		}
		http.NotFound(w, r)
	}))
	defer srv.Close()

	_, err := SyncCookieToSpeaker(context.Background(), srv.URL, "wrongpass", "sessionid=abc")
	if err == nil || !strings.Contains(err.Error(), "Web88 登录失败") {
		t.Fatalf("expected Web88 login failure error, got: %v", err)
	}

	_, err = SyncCookieToSpeaker(context.Background(), srv.URL, "   ", "sessionid=abc")
	if err == nil || !strings.Contains(err.Error(), "管理员密码") {
		t.Fatalf("expected empty password error, got: %v", err)
	}
}
