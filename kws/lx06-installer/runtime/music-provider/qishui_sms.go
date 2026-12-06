// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"
)

const qishuiSMSState = "/tmp/lx06-online-music/qishui-sms"

type smsAttempt struct {
	PhoneHash string          `json:"phone_hash"`
	Cookies   []*http.Cookie  `json:"cookies,omitempty"`
	Issued    int64           `json:"issued"`
	Attempts  int             `json:"attempts,omitempty"`
	Device    qishuiDesktopID `json:"device,omitempty"`
}

type smsReply struct {
	Message    string `json:"message"`
	HTTPStatus int    `json:"-"`
	Challenge  bool   `json:"-"`
	Data       struct {
		ErrorCode int    `json:"error_code"`
		Redirect  string `json:"redirect_url"`
	} `json:"data"`
}

func phoneForQishui(value string) string {
	value = strings.TrimSpace(value)
	if len(value) != 11 || value[0] != '1' || !onlyDigits(value) {
		return ""
	}
	return "86 " + value
}

func onlyDigits(value string) bool {
	return strings.Trim(value, "0123456789") == ""
}

func smsAttemptRead() smsAttempt {
	info, err := os.Lstat(qishuiSMSState)
	if err != nil || !info.Mode().IsRegular() || info.Mode().Perm() != 0600 {
		return smsAttempt{}
	}
	file, err := os.Open(qishuiSMSState)
	if err != nil {
		return smsAttempt{}
	}
	defer file.Close()
	var attempt smsAttempt
	if json.NewDecoder(io.LimitReader(file, 16384)).Decode(&attempt) != nil {
		return smsAttempt{}
	}
	return attempt
}

func smsAttemptWrite(attempt smsAttempt) error {
	file, err := os.CreateTemp(filepath.Dir(qishuiSMSState), ".lx06-music-sms-")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	err = json.NewEncoder(file).Encode(attempt)
	closeErr := file.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(file.Name(), qishuiSMSState)
}

func qishuiSMSRequest(client *http.Client, device qishuiDesktopID, action string, form url.Values, cookies []*http.Cookie) (smsReply, []*http.Cookie, error) {
	parameters := qishuiPCPassportQuery(device)
	parameters.Set("is_new_login", "1")
	endpoint := "https://api.qishui.com/passport/web/" + action + "/?" + parameters.Encode()
	req, err := http.NewRequest(http.MethodPost, endpoint, strings.NewReader(form.Encode()))
	if err != nil {
		return smsReply{}, nil, err
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.Header.Set("Accept", "application/json")
	req.Header.Set("User-Agent", qishuiDesktopUA)
	for _, cookie := range cookies {
		req.AddCookie(cookie)
	}
	response, err := client.Do(req)
	if err != nil {
		return smsReply{}, nil, err
	}
	defer response.Body.Close()
	reply := smsReply{HTTPStatus: response.StatusCode, Challenge: response.Header.Get("bdturing-verify") != ""}
	if err := json.NewDecoder(io.LimitReader(response.Body, 64<<10)).Decode(&reply); err != nil {
		return reply, nil, err
	}
	if response.StatusCode != http.StatusOK || reply.Challenge {
		return reply, nil, fmt.Errorf("qishui SMS HTTP %d", response.StatusCode)
	}
	return reply, response.Cookies(), nil
}

func qishuiSMS(action string, input io.Reader, output *json.Encoder) int {
	var request struct {
		Values struct {
			Phone string `json:"qishui_phone"`
			Code  string `json:"qishui_code"`
		} `json:"values"`
	}
	respond := func(message, step string, code int) int {
		_ = output.Encode(event{Message: message, Step: step})
		return code
	}
	if json.NewDecoder(io.LimitReader(input, 4096)).Decode(&request) != nil {
		return respond("读取短信登录请求失败。", "", 1)
	}
	phone := phoneForQishui(request.Values.Phone)
	if phone == "" {
		return respond("请输入 11 位中国大陆手机号。", "", 1)
	}
	sum := sha256.Sum256([]byte(phone))
	hash := hex.EncodeToString(sum[:])
	now := time.Now().Unix()
	last := smsAttemptRead()
	client := &http.Client{Timeout: 9 * time.Second, CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
		return http.ErrUseLastResponse
	}}
	if action == "sms-send" {
		if now >= last.Issued && now-last.Issued < 60 {
			return respond("请间隔 60 秒再请求验证码。", "", 1)
		}
		next := smsAttempt{PhoneHash: hash, Issued: now}
		if smsAttemptWrite(next) != nil {
			return respond("音箱无法准备短信验证。", "", 1)
		}
		device, err := qishuiRegisterDesktop(client)
		if err != nil {
			return respond("汽水未能建立设备会话，尚未请求验证码。", "", 1)
		}
		next.Device = device
		// Record the request before contacting the platform so an uncertain
		// network result still observes the resend interval.
		reply, cookies, err := qishuiSMSRequest(client, device, "send_code", url.Values{"mobile": {phone}, "type": {"24"}}, nil)
		if err != nil || reply.Message != "success" {
			return respond(smsFailure("发送验证码", reply, err), "", 1)
		}
		next.Cookies = cookies
		next.Attempts = 1
		if smsAttemptWrite(next) != nil {
			return respond("验证码请求已受理，但音箱无法保留本次验证状态。", "", 1)
		}
		return respond("请填写手机收到的验证码。", "qishui-sms-code", 0)
	}
	code := strings.TrimSpace(request.Values.Code)
	if len(code) != 6 || !onlyDigits(code) {
		return respond("请输入 6 位短信验证码。", "", 1)
	}
	if last.PhoneHash != hash || last.Device.Device == "" || now < last.Issued ||
		now-last.Issued >= 300 || last.Attempts < 1 || last.Attempts > 3 {
		return respond("请为当前号码重新获取验证码。", "qishui-sms-start", 1)
	}
	last.Attempts++
	if smsAttemptWrite(last) != nil {
		return respond("音箱无法更新验证状态。", "", 1)
	}
	reply, cookies, err := qishuiSMSRequest(client, last.Device, "sms_login", url.Values{"mobile": {phone}, "code": {code}}, last.Cookies)
	if err != nil || reply.Message != "success" {
		return respond(smsFailure("校验验证码", reply, err), "", 1)
	}
	var pairs []string
	for _, cookie := range cookies {
		if cookie.Name != "" && cookie.Value != "" {
			pairs = append(pairs, cookie.Name+"="+cookie.Value)
		}
	}
	session := strings.Join(pairs, "; ")
	if !validSession("qishui", session) && reply.Data.Redirect != "" {
		return respond("汽水要求继续在官方页面完成验证，本次未保存账号。", "", 1)
	}
	if !validSession("qishui", session) || !saveAccount("qishui", session) {
		return respond("汽水未返回可保存的账号会话。", "", 1)
	}
	_ = os.Remove(qishuiSMSState)
	return respond("汽水音乐账号已登录。", "configure", 0)
}

func smsFailure(stage string, reply smsReply, err error) string {
	if reply.Challenge {
		return "汽水要求额外安全验证，请在汽水音乐 App 中完成。"
	}
	switch reply.Data.ErrorCode {
	case 7:
		return "汽水限制了短信登录请求，请稍后再试。"
	case 2046:
		return "汽水要求额外安全验证，请在汽水音乐 App 中完成。"
	case 1075:
		return "该账号正在注销，请先在官方 App 中处理。"
	default:
		if reply.Data.ErrorCode != 0 {
			return fmt.Sprintf("汽水未受理%s（平台错误码 %d）。", stage, reply.Data.ErrorCode)
		}
		if reply.HTTPStatus != 0 && reply.HTTPStatus != http.StatusOK {
			return fmt.Sprintf("汽水未受理%s（HTTP %d）。", stage, reply.HTTPStatus)
		}
		if err != nil {
			return "无法读取汽水的" + stage + "结果。"
		}
		return "汽水未确认" + stage + "成功。"
	}
}
