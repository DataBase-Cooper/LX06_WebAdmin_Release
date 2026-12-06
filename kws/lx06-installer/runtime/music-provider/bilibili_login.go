// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"os/exec"
	"runtime"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/model"
)

const biliQRBase = "https://passport.bilibili.com/x/passport-login/web/qrcode/"

func bilibiliQRProvider(client *http.Client) provider {
	isolated := *client
	isolated.Jar = nil
	isolated.CheckRedirect = func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }
	if client == http.DefaultClient && runtime.GOOS == "linux" && runtime.GOARCH == "arm" {
		isolated.Transport = bilibiliCurlTransport{}
	}
	call := func(endpoint string, params url.Values, result any) ([]*http.Cookie, error) {
		address := biliQRBase + endpoint
		if len(params) != 0 {
			address += "?" + params.Encode()
		}
		req, err := http.NewRequest(http.MethodGet, address, nil)
		if err != nil {
			return nil, err
		}
		req.Header.Set("Accept", "application/json")
		resp, err := isolated.Do(req)
		if err != nil {
			return nil, err
		}
		defer resp.Body.Close()
		if resp.StatusCode != http.StatusOK {
			return nil, errors.New("Bilibili QR endpoint unavailable")
		}
		if err := json.NewDecoder(io.LimitReader(resp.Body, 32<<10)).Decode(result); err != nil {
			return nil, err
		}
		return resp.Cookies(), nil
	}
	create := func() (*model.QRLoginSession, error) {
		var reply struct {
			Code *int
			Data struct {
				URL string
				Key string `json:"qrcode_key"`
			}
		}
		if _, err := call("generate", nil, &reply); err != nil {
			return nil, err
		}
		address, err := url.Parse(reply.Data.URL)
		if reply.Code == nil || *reply.Code != 0 || err != nil || address.Scheme != "https" ||
			address.Host != "account.bilibili.com" || address.User != nil ||
			address.Path != "/h5/account-h5/auth/scan-web" || reply.Data.Key == "" || len(reply.Data.Key) > 256 ||
			address.Query().Get("qrcode_key") != reply.Data.Key {
			return nil, errors.New("invalid Bilibili QR session")
		}
		return &model.QRLoginSession{Key: reply.Data.Key, URL: reply.Data.URL, ExpiresAt: time.Now().Add(3 * time.Minute).Unix()}, nil
	}
	check := func(key string) (*model.QRLoginResult, error) {
		if key == "" || len(key) > 256 {
			return nil, errors.New("invalid Bilibili QR key")
		}
		var reply struct {
			Code *int
			Data struct {
				Code *int
				URL  string
			}
		}
		cookies, err := call("poll", url.Values{"qrcode_key": {key}}, &reply)
		if err != nil {
			return nil, err
		}
		if reply.Code == nil || *reply.Code != 0 || reply.Data.Code == nil {
			return nil, errors.New("invalid Bilibili QR response")
		}
		result := &model.QRLoginResult{Source: "bilibili", Status: model.QRLoginStatusFailed}
		switch *reply.Data.Code {
		case 86101:
			result.Status = model.QRLoginStatusWaiting
		case 86090:
			result.Status = model.QRLoginStatusScanned
		case 86038:
			result.Status = model.QRLoginStatusExpired
		case 0:
			result.Cookie = bilibiliSessionCookies(cookies)
			if !validSession("bilibili", result.Cookie) && reply.Data.URL != "" {
				result.Cookie = bilibiliTicketSession(&isolated, reply.Data.URL)
			}
			if validSession("bilibili", result.Cookie) {
				result.Status = model.QRLoginStatusSuccess
			}
		}
		return result, nil
	}
	return provider{create, check, "请用哔哩哔哩 App 扫一扫，并在手机上确认。"}
}

// Reuse the speaker's native TLS implementation. Don't expose QR keys or
// exchange tickets through the curl process command line.
type bilibiliCurlTransport struct{}

func (bilibiliCurlTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	address := req.URL.String()
	if req.Method != http.MethodGet || req.URL.Scheme != "https" || req.URL.User != nil ||
		strings.ContainsAny(address, "\r\n\"\\") || len(address) > 4096 {
		return nil, errors.New("invalid Bilibili request")
	}
	switch req.URL.Host + req.URL.EscapedPath() {
	case "passport.bilibili.com/x/passport-login/web/qrcode/generate",
		"passport.bilibili.com/x/passport-login/web/qrcode/poll",
		"passport.biligame.com/x/passport-login/web/crossDomain":
	default:
		return nil, errors.New("Bilibili login endpoint refused")
	}
	cmd := exec.CommandContext(req.Context(), "/usr/bin/curl", "-q", "--silent", "--raw", "--include",
		"--http1.1", "--proto", "=https", "--noproxy", "*", "--connect-timeout", "3",
		"--max-time", "6", "--max-filesize", "32768", "--user-agent", "Mozilla/5.0",
		"--header", "Accept: application/json", "--referer", "https://passport.bilibili.com/", "--config", "-")
	cmd.Stdin = strings.NewReader("url = \"" + address + "\"\n")
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	const maxResponse = 48 << 10
	raw, readErr := io.ReadAll(io.LimitReader(stdout, maxResponse+1))
	if readErr != nil || len(raw) > maxResponse {
		_ = cmd.Process.Kill()
	}
	if err := cmd.Wait(); err != nil || readErr != nil || len(raw) > maxResponse {
		return nil, errors.New("Bilibili login transport failed")
	}
	return http.ReadResponse(bufio.NewReader(bytes.NewReader(raw)), req)
}

func bilibiliTicketSession(client *http.Client, raw string) string {
	if len(raw) > 2048 {
		return ""
	}
	address, err := url.Parse(raw)
	if err != nil || address.Scheme != "https" || address.Host != "passport.biligame.com" || address.User != nil ||
		address.Fragment != "" || address.EscapedPath() != "/x/passport-login/web/crossDomain" || address.Query().Get("ticket") == "" {
		return ""
	}
	req, err := http.NewRequest(http.MethodGet, address.String(), nil)
	if err != nil {
		return ""
	}
	req.Header.Set("Referer", "https://passport.bilibili.com/")
	req.Header.Set("User-Agent", "Mozilla/5.0")
	resp, err := client.Do(req)
	if err != nil {
		return ""
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 400 {
		return ""
	}
	return bilibiliSessionCookies(resp.Cookies())
}

func bilibiliSessionCookies(cookies []*http.Cookie) string {
	var session []string
	for _, cookie := range cookies {
		switch strings.TrimPrefix(cookie.Domain, ".") {
		case "", "bilibili.com", "passport.bilibili.com", "biligame.com", "passport.biligame.com":
		default:
			continue
		}
		if (cookie.Name == "SESSDATA" || cookie.Name == "DedeUserID") && cookie.Value != "" && cookie.MaxAge >= 0 {
			session = append(session, cookie.Name+"="+cookie.Value)
		}
	}
	return strings.Join(session, "; ")
}
