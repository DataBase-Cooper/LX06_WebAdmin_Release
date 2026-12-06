// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"io"
	"net/http"
	"strings"
	"testing"

	"github.com/guohuiyuan/music-lib/model"
)

func TestBilibiliQRRejectsWrongTicketAndRequiresPlatformCookies(t *testing.T) {
	const prefix = "/x/passport-login/web/qrcode/"
	const landing = "https://account.bilibili.com/h5/account-h5/auth/scan-web?qrcode_key="
	var body string
	var headers http.Header
	client := &http.Client{Transport: testRoundTripper(func(r *http.Request) (*http.Response, error) {
		if r.Method != http.MethodGet || r.URL.Scheme != "https" || r.URL.Host != "passport.bilibili.com" ||
			!strings.HasPrefix(r.URL.Path, prefix) || r.Header.Get("Cookie") != "" {
			t.Fatalf("unexpected Bilibili request: %s %s", r.Method, r.URL.Host)
		}
		if strings.HasSuffix(r.URL.Path, "/poll") && r.URL.Query().Get("qrcode_key") != "fixture" {
			t.Fatal("poll uses the wrong challenge")
		}
		return &http.Response{StatusCode: 200, Header: headers, Body: io.NopCloser(strings.NewReader(body))}, nil
	})}
	p := bilibiliQRProvider(client)
	body = "{\"code\":0,\"data\":{\"url\":\"" + landing + "other\",\"qrcode_key\":\"fixture\"}}"
	if _, err := p.create(); err == nil {
		t.Fatal("mismatched challenge was accepted")
	}
	body = strings.Replace(body, "key=other", "key=fixture", 1)
	session, err := p.create()
	if err != nil || qrImage("bilibili", session) == "" {
		t.Fatal("valid challenge did not render")
	}
	for _, tc := range []struct {
		code string
		want model.QRLoginStatus
	}{
		{"86101", model.QRLoginStatusWaiting},
		{"86090", model.QRLoginStatusScanned},
		{"86038", model.QRLoginStatusExpired},
		{"0", model.QRLoginStatusFailed},
	} {
		body = "{\"code\":0,\"data\":{\"code\":" + tc.code + ",\"url\":\"https://example.invalid/\"}}"
		r, err := p.check(session.Key)
		if err != nil || r.Status != tc.want || r.Cookie != "" {
			t.Fatalf("incorrect result for status %s", tc.code)
		}
	}
	body = "{\"code\":0,\"data\":{\"code\":0}}"
	headers = http.Header{"Set-Cookie": {
		"DedeUserID=100001; Domain=.bilibili.com; Secure",
		"SESSDATA=fixture-auth; Domain=.bilibili.com; Secure; HttpOnly",
		"unrelated=discard; Domain=.bilibili.com",
	}}
	r, err := p.check(session.Key)
	if err != nil || r.Status != model.QRLoginStatusSuccess || r.Cookie != "DedeUserID=100001; SESSDATA=fixture-auth" {
		t.Fatal("valid provider cookies did not produce a scoped account session")
	}
}
