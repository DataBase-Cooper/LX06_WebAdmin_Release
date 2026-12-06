// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"bytes"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/model"
)

const qishuiAPI = "https://api.qishui.com"
const qishuiPCVersion = "3.7.0"
const qishuiDesktopUA = "LunaPC/" + qishuiPCVersion + "(official)"

type qishuiDesktopID struct {
	Device  string `json:"device_id_str"`
	Install string `json:"install_id_str"`
	UUID    string `json:"cdid,omitempty"`
}

func qishuiRegisterDesktop(client *http.Client) (qishuiDesktopID, error) {
	var random [16]byte
	if _, err := rand.Read(random[:]); err != nil {
		return qishuiDesktopID{}, err
	}
	random[6], random[8] = (random[6]&0xf)|0x40, (random[8]&0x3f)|0x80
	id := hex.EncodeToString(random[:])
	uuid := strings.Join([]string{id[:8], id[8:12], id[12:16], id[16:20], id[20:]}, "-")
	parameters := url.Values{
		"aid": {"386088"}, "channel": {"official"}, "os": {"Windows"},
		"os_version": {"Windows 10: 10.0"}, "device_platform": {"PC"}, "app_version": {qishuiPCVersion},
	}
	body, err := json.Marshal(map[string]any{
		"gen_time": time.Now().UnixMilli(), "magic_tag": "ss_app_log",
		"header": map[string]any{
			"device_id": "", "install_id": "", "os": "Windows", "device_platform": "PC",
			"sdk_version": "1.0", "sdk_version_code": 1, "aid": 386088, "mc": "00:00:00:00:00:00",
			"package": "com.soda.music", "language": "zh-CN", "app_version": qishuiPCVersion,
			"channel": "official", "os_version": "Windows 10: 10.0", "device_model": "no detected",
			"time_zone": "Asia/Shanghai", "tz_name": "Asia/Shanghai", "tz_offset": 0,
			"resolution": "no detected", "app_region": "cn", "app_language": "zh-CN",
			"display_name": "汽水音乐", "pc_uuid": uuid, "pc_serial": "",
		},
	})
	if err != nil {
		return qishuiDesktopID{}, err
	}
	req, err := http.NewRequest(http.MethodPost, qishuiAPI+"/service/2/desktop/device_register/?"+parameters.Encode(), bytes.NewReader(body))
	if err != nil {
		return qishuiDesktopID{}, err
	}
	req.Header.Set("User-Agent", qishuiDesktopUA)
	req.Header.Set("Content-Type", "application/json")
	var device qishuiDesktopID
	if err := qishuiLoginJSON(client, req, &device); err != nil {
		return qishuiDesktopID{}, err
	}
	if device.Device == "" || device.Install == "" {
		return qishuiDesktopID{}, errors.New("qishui registration did not provide device and install identifiers")
	}
	device.UUID = uuid
	return device, nil
}

func qishuiLoginJSON(client *http.Client, req *http.Request, result any) error {
	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("qishui login HTTP %d", resp.StatusCode)
	}
	return json.NewDecoder(io.LimitReader(resp.Body, 64<<10)).Decode(result)
}

type qishuiQRReply struct {
	Data struct {
		Token       string          `json:"token"`
		IndexURL    string          `json:"qrcode_index_url"`
		Status      json.RawMessage `json:"status"`
		ErrorCode   int             `json:"error_code"`
		AccountFlow string          `json:"account_flow"`
		ExpireTime  int64           `json:"expire_time"`
		Redirect    string          `json:"redirect_url"`
	} `json:"data"`
}

func qishuiPCPassportQuery(device qishuiDesktopID) url.Values {
	return url.Values{
		"aid": {"386088"}, "device_id": {device.Device}, "iid": {device.Install}, "cdid": {device.UUID},
		"device_platform": {"PC"}, "version_code": {qishuiPCVersion}, "version_name": {qishuiPCVersion},
		"channel": {"official"}, "os": {"Windows"}, "language": {"zh"},
		"passport_jssdk_version": {"4.2.3"}, "passport_jssdk_type": {"lite"},
		"is_from_ttaccountsdk": {"1"}, "account_sdk_source": {"web"},
	}
}

func (device qishuiDesktopID) passport(client *http.Client, path string, form url.Values) (qishuiQRReply, error) {
	query := qishuiPCPassportQuery(device)
	method := http.MethodGet
	if form == nil {
		query.Set("next", qishuiAPI)
		query.Set("need_logo", "false")
		query.Set("need_short_url", "false")
		query.Set("is_new_login", "1")
	} else {
		method = http.MethodPost
	}
	req, err := http.NewRequest(method, qishuiAPI+"/passport/web/"+path+"/?"+query.Encode(), strings.NewReader(form.Encode()))
	if err != nil {
		return qishuiQRReply{}, err
	}
	req.Header.Set("User-Agent", qishuiDesktopUA)
	req.Header.Set("Accept", "application/json")
	if form != nil {
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	}
	var reply qishuiQRReply
	err = qishuiLoginJSON(client, req, &reply)
	return reply, err
}

func qishuiScanURL(indexURL, token string) string {
	if parsed, err := url.Parse(indexURL); err == nil && parsed.Scheme == "https" &&
		(parsed.Hostname() == "qishui.com" || strings.HasSuffix(parsed.Hostname(), ".qishui.com")) {
		if index := parsed.Query().Get("token"); index != "" {
			token = index
		}
	}
	query := url.Values{"token": {token}, "os": {"Windows"}, "computer_name": {"LX06"}}
	return "https://bff-pc.qishui.com/light/invoke/scan_login?" + strings.ReplaceAll(query.Encode(), "+", "%20")
}

func qishuiDesktopQRProvider() provider {
	jar, _ := cookiejar.New(nil)
	client := &http.Client{Jar: jar, Timeout: 9 * time.Second, CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
		return http.ErrUseLastResponse
	}}
	pollURL, _ := url.Parse(qishuiAPI + "/passport/web/check_qrconnect/")
	var device qishuiDesktopID
	var backoffUntil time.Time
	var confirmed bool
	var followed string
	cookie := func() string {
		var pairs []string
		for _, item := range jar.Cookies(pollURL) {
			pairs = append(pairs, item.Name+"="+item.Value)
		}
		return strings.Join(pairs, "; ")
	}
	create := func() (*model.QRLoginSession, error) {
		var err error
		device, err = qishuiRegisterDesktop(client)
		if err != nil {
			return nil, err
		}
		reply, err := device.passport(client, "get_qrcode", nil)
		if err != nil || reply.Data.Token == "" {
			return nil, errors.New("qishui desktop QR unavailable")
		}
		expiresAt := reply.Data.ExpireTime
		if expiresAt > 0 && expiresAt < 900 {
			expiresAt += time.Now().Unix()
		}
		return &model.QRLoginSession{Key: reply.Data.Token, URL: qishuiScanURL(reply.Data.IndexURL, reply.Data.Token), ExpiresAt: expiresAt}, nil
	}
	check := func(token string) (*model.QRLoginResult, error) {
		if time.Now().Before(backoffUntil) {
			return &model.QRLoginResult{Status: model.QRLoginStatusWaiting, Extra: map[string]string{"throttled": "true"}}, nil
		}
		reply, err := device.passport(client, "check_qrconnect", url.Values{
			"need_logo": {"false"}, "need_short_url": {"false"}, "is_frontier": {"true"},
			"token": {token}, "is_new_login": {"1"}, "next": {qishuiAPI},
		})
		if err != nil {
			return nil, err
		}
		result := qishuiDesktopQRStatus(reply)
		if result.Extra["rate_limited"] == "true" {
			backoffUntil = time.Now().Add(time.Minute)
		}
		if result.Message == "已扫码确认，等待登录结果" {
			confirmed = true
			if reply.Data.Redirect != "" && reply.Data.Redirect != followed && !validSession("qishui", cookie()) {
				followed = reply.Data.Redirect
				qishuiFollowConfirmation(client, followed)
			}
		}
		if session := cookie(); confirmed && validSession("qishui", session) {
			return &model.QRLoginResult{Status: model.QRLoginStatusSuccess, Cookie: session}, nil
		}
		return result, nil
	}
	return provider{create, check, "请用汽水音乐扫一扫，扫码后在手机上确认。"}
}

func qishuiDesktopQRStatus(reply qishuiQRReply) *model.QRLoginResult {
	result := &model.QRLoginResult{Source: "qishui", Status: model.QRLoginStatusWaiting}
	switch {
	case reply.Data.ErrorCode == 7:
		result.Extra = map[string]string{"rate_limited": "true"}
	case reply.Data.ErrorCode == 2046 || reply.Data.AccountFlow == "verify":
		result.Status = model.QRLoginStatusScanned
		result.Extra = map[string]string{"need_sms": "true"}
	case reply.Data.ErrorCode != 0:
		result.Status = model.QRLoginStatusFailed
		result.Extra = map[string]string{"error_code": strconv.Itoa(reply.Data.ErrorCode)}
	default:
		switch strings.ToLower(strings.Trim(string(reply.Data.Status), "\"")) {
		case "2", "scanned", "scan":
			result.Status = model.QRLoginStatusScanned
		case "3", "confirm", "confirmed", "success":
			result.Status, result.Message = model.QRLoginStatusScanned, "已扫码确认，等待登录结果"
		case "4", "expired":
			result.Status = model.QRLoginStatusExpired
		case "error", "failed":
			result.Status = model.QRLoginStatusFailed
		}
	}
	return result
}

func qishuiFollowConfirmation(client *http.Client, redirect string) {
	address, err := url.Parse(redirect)
	if err != nil || address.Scheme != "https" || address.User != nil || address.Port() != "" {
		return
	}
	switch address.Hostname() {
	case "api.qishui.com", "bff-pc.qishui.com", "www.qishui.com":
	default:
		return
	}
	req, err := http.NewRequest(http.MethodGet, address.String(), nil)
	if err != nil {
		return
	}
	req.Header.Set("User-Agent", qishuiDesktopUA)
	if resp, err := client.Do(req); err == nil {
		resp.Body.Close()
	}
}
