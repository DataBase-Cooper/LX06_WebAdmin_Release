package main

import (
	"io"
	"net/http"
	"net/url"
	"strings"
	"testing"

	"github.com/guohuiyuan/music-lib/model"
)

func TestQishuiQRKeepsDeviceAndSessionThroughConfirmation(t *testing.T) {
	old := http.DefaultTransport
	defer func() { http.DefaultTransport = old }()
	checks := 0
	http.DefaultTransport = testRoundTripper(func(req *http.Request) (*http.Response, error) {
		respond := func(body string, cookie string) (*http.Response, error) {
			headers := make(http.Header)
			if cookie != "" {
				headers.Add("Set-Cookie", cookie)
			}
			return &http.Response{StatusCode: 200, Header: headers, Body: io.NopCloser(strings.NewReader(body))}, nil
		}
		switch req.URL.Path {
		case "/service/2/desktop/device_register/":
			return respond(`{"device_id_str":"123","install_id_str":"456"}`, "")
		case "/passport/web/get_qrcode/":
			if req.URL.Query().Get("device_id") != "123" || req.URL.Query().Get("iid") != "456" ||
				req.URL.Query().Get("passport_jssdk_type") != "lite" {
				t.Fatal("QR creation did not use the registered device")
			}
			return respond(`{"data":{"token":"poll-fixture","qrcode_index_url":"https://www.qishui.com/example?token=scan-fixture","expire_time":60}}`, "csrf=fixture; Secure; Path=/")
		case "/passport/web/check_qrconnect/":
			checks++
			if err := req.ParseForm(); err != nil || req.Form.Get("token") != "poll-fixture" ||
				req.URL.Query().Get("device_id") != "123" || req.Header.Get("Cookie") != "csrf=fixture" {
				t.Fatal("QR status lost its device, token or cookies")
			}
			if checks == 1 {
				return respond(`{"data":{"status":2}}`, "")
			}
			return respond(`{"data":{"status":"confirmed","redirect_url":"https://api.qishui.com/passport/confirm-fixture"}}`, "")
		case "/passport/confirm-fixture":
			return respond(`{}`, "sessionid=fixture; Secure; Path=/")
		default:
			t.Fatalf("unexpected request: %s", req.URL.Path)
			return nil, nil
		}
	})
	p := qishuiDesktopQRProvider()
	created, err := p.create()
	if err != nil {
		t.Fatal(err)
	}
	address, err := url.Parse(created.URL)
	if err != nil || address.Host != "bff-pc.qishui.com" || address.Query().Get("token") != "scan-fixture" {
		t.Fatal("QR did not encode the official confirmation page")
	}
	scanned, err := p.check(created.Key)
	if err != nil || scanned.Status != model.QRLoginStatusScanned || scanned.Cookie != "" {
		t.Fatal("scan was incorrectly treated as a signed-in session")
	}
	confirmed, err := p.check(created.Key)
	if err != nil || confirmed.Status != model.QRLoginStatusSuccess || !validSession("qishui", confirmed.Cookie) {
		t.Fatal("confirmed session was not carried through")
	}
}
