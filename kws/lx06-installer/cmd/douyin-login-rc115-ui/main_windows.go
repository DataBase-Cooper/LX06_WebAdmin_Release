//go:build windows

package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"syscall"
	"time"
	"unsafe"

	"github.com/jchv/go-webview2/pkg/edge"
	"golang.org/x/sys/windows"
)

var (
	version   = "V20261212-rc121"
	buildDate = "2026-12-12"
)

const (
	douyinURL         = "https://www.douyin.com/"
	cookiePlaceholder = "等待抖音登录…"

	idEditIP        = 1001
	idEditPass      = 1002
	idBtnSync       = 1003
	idBtnClear      = 1004
	idBtnWeb88      = 1005
	idBtnReload     = 1006
	idStatusText    = 1007
	idEditCookie    = 1008
	idBtnCopyCookie = 1009
	idBtnReadCookie = 1010

	timerPollCookie = 1
	wmAppStatus     = 0x8001 // WM_APP + 1
	wmAppAlert      = 0x8002 // WM_APP + 2
	wmAppCookie     = 0x8003 // WM_APP + 3

	wmSize          = 0x0005
	wmDestroy       = 0x0002
	wmCommand       = 0x0111
	wmTimer         = 0x0113
	wmSetFont       = 0x0030
	wmGetMinMaxInfo = 0x0024
	wmDpiChanged    = 0x02E0
	emSetCueBanner  = 0x1501

	cfUnicodeText  = 13
	gmemMoveable   = 0x0002
	spiGetWorkArea = 0x0030
)

var (
	user32   = windows.NewLazySystemDLL("user32.dll")
	gdi32    = windows.NewLazySystemDLL("gdi32.dll")
	kernel32 = windows.NewLazySystemDLL("kernel32.dll")
	shell32  = windows.NewLazySystemDLL("shell32.dll")
	ole32    = windows.NewLazySystemDLL("ole32.dll")

	procRegisterClassExW              = user32.NewProc("RegisterClassExW")
	procCreateWindowExW               = user32.NewProc("CreateWindowExW")
	procShowWindow                    = user32.NewProc("ShowWindow")
	procUpdateWindow                  = user32.NewProc("UpdateWindow")
	procGetMessageW                   = user32.NewProc("GetMessageW")
	procTranslateMessage              = user32.NewProc("TranslateMessage")
	procDispatchMessageW              = user32.NewProc("DispatchMessageW")
	procDefWindowProcW                = user32.NewProc("DefWindowProcW")
	procPostQuitMessage               = user32.NewProc("PostQuitMessage")
	procPostMessageW                  = user32.NewProc("PostMessageW")
	procSendMessageW                  = user32.NewProc("SendMessageW")
	procGetClientRect                 = user32.NewProc("GetClientRect")
	procMoveWindow                    = user32.NewProc("MoveWindow")
	procSetWindowPos                  = user32.NewProc("SetWindowPos")
	procSetWindowTextW                = user32.NewProc("SetWindowTextW")
	procGetWindowTextLengthW          = user32.NewProc("GetWindowTextLengthW")
	procGetWindowTextW                = user32.NewProc("GetWindowTextW")
	procSetTimer                      = user32.NewProc("SetTimer")
	procKillTimer                     = user32.NewProc("KillTimer")
	procMessageBoxW                   = user32.NewProc("MessageBoxW")
	procLoadCursorW                   = user32.NewProc("LoadCursorW")
	procEnableWindow                  = user32.NewProc("EnableWindow")
	procSetProcessDpiAwarenessContext = user32.NewProc("SetProcessDpiAwarenessContext")
	procSetProcessDPIAware            = user32.NewProc("SetProcessDPIAware")
	procGetDpiForWindow               = user32.NewProc("GetDpiForWindow")
	procGetDpiForSystem               = user32.NewProc("GetDpiForSystem")
	procSystemParametersInfoW         = user32.NewProc("SystemParametersInfoW")
	procOpenClipboard                 = user32.NewProc("OpenClipboard")
	procCloseClipboard                = user32.NewProc("CloseClipboard")
	procEmptyClipboard                = user32.NewProc("EmptyClipboard")
	procSetClipboardData              = user32.NewProc("SetClipboardData")
	procInvalidateRect                = user32.NewProc("InvalidateRect")

	procGetModuleHandleW = kernel32.NewProc("GetModuleHandleW")
	procGlobalAlloc      = kernel32.NewProc("GlobalAlloc")
	procGlobalLock       = kernel32.NewProc("GlobalLock")
	procGlobalUnlock     = kernel32.NewProc("GlobalUnlock")
	procGlobalFree       = kernel32.NewProc("GlobalFree")

	procCreateFontW  = gdi32.NewProc("CreateFontW")
	procDeleteObject = gdi32.NewProc("DeleteObject")

	procShellExecuteW  = shell32.NewProc("ShellExecuteW")
	procCoInitializeEx = ole32.NewProc("CoInitializeEx")
)

type wndClassExW struct {
	cbSize        uint32
	style         uint32
	lpfnWndProc   uintptr
	cbClsExtra    int32
	cbWndExtra    int32
	hInstance     uintptr
	hIcon         uintptr
	hCursor       uintptr
	hbrBackground uintptr
	lpszMenuName  *uint16
	lpszClassName *uint16
	hIconSm       uintptr
}

type rect struct {
	Left, Top, Right, Bottom int32
}

type point struct {
	X, Y int32
}

type minMaxInfo struct {
	Reserved     point
	MaxSize      point
	MaxPosition  point
	MinTrackSize point
	MaxTrackSize point
}

type msg struct {
	Hwnd    uintptr
	Message uint32
	WParam  uintptr
	LParam  uintptr
	Time    uint32
	Pt      point
}

type uiApp struct {
	hwnd          uintptr
	hostHwnd      uintptr
	lblIP         uintptr
	editIP        uintptr
	lblPass       uintptr
	editPass      uintptr
	btnSync       uintptr
	btnClear      uintptr
	btnReload     uintptr
	btnWeb88      uintptr
	lblCookie     uintptr
	editCookie    uintptr
	btnCopyCookie uintptr
	btnReadCookie uintptr
	statusLabel   uintptr
	font          uintptr
	dpi           int32
	chromium      *edge.Chromium
	webviewReady  bool

	mu               sync.Mutex
	autoSync         autoSyncTracker
	currentCookie    string
	displayedCookie  string
	syncing          bool
	cookieReading    bool
	alertOpen        bool
	alertQueued      bool
	pendingStatus    string
	pendingAlertText string
	pendingAlertIcon uint32
	pendingCookie    string
	hasPendingCookie bool
}

var app *uiApp

func utf16Ptr(s string) *uint16 {
	p, _ := windows.UTF16PtrFromString(s)
	return p
}

func systemDPI() int32 {
	if procGetDpiForSystem.Find() == nil {
		d, _, _ := procGetDpiForSystem.Call()
		if d >= 72 && d <= 480 {
			return int32(d)
		}
	}
	return 96
}

func windowDPI(hwnd uintptr) int32 {
	if hwnd != 0 && procGetDpiForWindow.Find() == nil {
		d, _, _ := procGetDpiForWindow.Call(hwnd)
		if d >= 72 && d <= 480 {
			return int32(d)
		}
	}
	return systemDPI()
}

func scaleDPI(px, dpi int32) int32 {
	return (px*dpi + 48) / 96
}

func (a *uiApp) dp(px int32) int32 {
	d := a.dpi
	if d < 72 {
		d = 96
	}
	return scaleDPI(px, d)
}

func createScaledFont(dpi int32) uintptr {
	// 15px at 96 DPI -> crisp, comfortable reading size across 1080p/2K/4K displays
	height := scaleDPI(15, dpi)
	f, _, _ := procCreateFontW.Call(
		uintptr(-height),
		0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 5, 0,
		uintptr(unsafe.Pointer(utf16Ptr("Microsoft YaHei UI"))),
	)
	return f
}

func (a *uiApp) allTextControls() []uintptr {
	return []uintptr{
		a.lblIP, a.editIP, a.lblPass, a.editPass,
		a.btnSync, a.btnClear, a.btnReload, a.btnWeb88,
		a.lblCookie, a.editCookie, a.btnCopyCookie, a.btnReadCookie,
		a.statusLabel,
	}
}

func (a *uiApp) applyFont(newDPI int32) {
	if newDPI < 72 || newDPI > 480 {
		newDPI = 96
	}
	a.dpi = newDPI
	newFont := createScaledFont(newDPI)
	if newFont == 0 {
		return
	}
	for _, c := range a.allTextControls() {
		if c != 0 {
			_, _, _ = procSendMessageW.Call(c, wmSetFont, newFont, 1)
		}
	}
	if a.font != 0 {
		_, _, _ = procDeleteObject.Call(a.font)
	}
	a.font = newFont
}

func getControlText(hwnd uintptr) string {
	n, _, _ := procGetWindowTextLengthW.Call(hwnd)
	if n == 0 {
		return ""
	}
	buf := make([]uint16, n+1)
	_, _, _ = procGetWindowTextW.Call(hwnd, uintptr(unsafe.Pointer(&buf[0])), n+1)
	return windows.UTF16ToString(buf)
}

func setControlText(hwnd uintptr, s string) {
	if hwnd != 0 {
		_, _, _ = procSetWindowTextW.Call(hwnd, uintptr(unsafe.Pointer(utf16Ptr(s))))
	}
}

func copyToClipboard(hwnd uintptr, text string) error {
	utf16, err := windows.UTF16FromString(text)
	if err != nil {
		return err
	}
	r, _, err := procOpenClipboard.Call(hwnd)
	if r == 0 {
		return fmt.Errorf("无法打开系统剪贴板：%v", err)
	}
	defer procCloseClipboard.Call()
	_, _, _ = procEmptyClipboard.Call()

	byteLen := uintptr(len(utf16) * 2)
	hMem, _, err := procGlobalAlloc.Call(gmemMoveable, byteLen)
	if hMem == 0 {
		return fmt.Errorf("分配剪贴板内存失败：%v", err)
	}
	ptr, _, err := procGlobalLock.Call(hMem)
	if ptr == 0 {
		_, _, _ = procGlobalFree.Call(hMem)
		return fmt.Errorf("锁定剪贴板内存失败：%v", err)
	}
	dst := unsafe.Slice((*uint16)(unsafe.Pointer(ptr)), len(utf16))
	copy(dst, utf16)
	_, _, _ = procGlobalUnlock.Call(hMem)

	res, _, err := procSetClipboardData.Call(cfUnicodeText, hMem)
	if res == 0 {
		_, _, _ = procGlobalFree.Call(hMem)
		return fmt.Errorf("写入剪贴板失败：%v", err)
	}
	return nil
}

func (a *uiApp) postStatus(text string) {
	a.mu.Lock()
	a.pendingStatus = text
	a.mu.Unlock()
	_, _, _ = procPostMessageW.Call(a.hwnd, wmAppStatus, 0, 0)
}

func (a *uiApp) postAlert(text string, icon uint32) {
	a.mu.Lock()
	if a.alertOpen || a.alertQueued {
		a.mu.Unlock()
		return
	}
	a.alertQueued = true
	a.pendingAlertText = text
	a.pendingAlertIcon = icon
	a.mu.Unlock()
	_, _, _ = procPostMessageW.Call(a.hwnd, wmAppAlert, 0, 0)
}

func (a *uiApp) postCookieDisplay(cookie string) {
	a.mu.Lock()
	a.currentCookie = cookie
	if cookie == a.displayedCookie && a.hasPendingCookie {
		a.mu.Unlock()
		return
	}
	a.pendingCookie = cookie
	a.hasPendingCookie = true
	a.mu.Unlock()
	_, _, _ = procPostMessageW.Call(a.hwnd, wmAppCookie, 0, 0)
}

func moveCtrl(hwnd uintptr, x, y, w, h int32) {
	if hwnd != 0 {
		if w < 10 {
			w = 10
		}
		if h < 10 {
			h = 10
		}
		_, _, _ = procMoveWindow.Call(hwnd, uintptr(x), uintptr(y), uintptr(w), uintptr(h), 1)
	}
}

func (a *uiApp) readCookiesOnly(copyAfter bool, userTriggered bool) {
	if a.chromium == nil || !a.webviewReady {
		if userTriggered {
			a.postStatus("状态：抖音页面正在加载中，请稍候…")
		}
		return
	}
	_ = a.chromium.GetCookies("https://www.douyin.com/", func(cookies []edge.Cookie, err error) {
		if err != nil {
			if userTriggered {
				a.postStatus("状态：读取浏览器 Cookie 失败：" + err.Error())
			}
			return
		}
		header, ok := ExtractDouyinCookies(cookies)
		if !ok {
			a.postCookieDisplay("")
			if userTriggered {
				a.postStatus("状态：尚未检测到抖音登录（无 sessionid），请先在下方扫码或手机号登录")
				if copyAfter {
					a.postAlert("还没有检测到抖音登录态，无法复制。\n\n请先在下方抖音官方页面完成扫码或手机号登录。", 0x30)
				}
			}
			return
		}
		a.postCookieDisplay(header)
		if copyAfter {
			if err := copyToClipboard(a.hwnd, header); err != nil {
				a.postStatus("状态：复制 Cookie 失败 — " + err.Error())
				a.postAlert("复制到剪贴板失败：\n\n"+err.Error(), 0x10)
				return
			}
			a.postStatus(fmt.Sprintf("状态：✅ 已复制抖音 Cookie 到剪贴板（%d 字节），可直接粘贴到音箱 Web88「抖音登录凭据」中保存", len(header)))
			return
		}
		if userTriggered {
			a.postStatus(fmt.Sprintf("状态：✅ 已读取到有效抖音 Cookie（%d 字节），可点击「立即同步到音箱」或「复制 Cookie」", len(header)))
		}
	})
}

func (a *uiApp) triggerSync(manual bool) {
	a.mu.Lock()
	if a.syncing || a.cookieReading || (!manual && (a.alertOpen || a.alertQueued)) {
		a.mu.Unlock()
		return
	}
	a.cookieReading = true
	a.mu.Unlock()

	if a.chromium == nil || !a.webviewReady {
		a.mu.Lock()
		a.cookieReading = false
		a.mu.Unlock()
		if manual {
			a.postStatus("状态：抖音页面正在加载中，请稍候…")
		}
		return
	}

	if err := a.chromium.GetCookies("https://www.douyin.com/", func(cookies []edge.Cookie, err error) {
		if err != nil {
			a.mu.Lock()
			a.cookieReading = false
			a.mu.Unlock()
			if manual {
				a.postStatus("状态：读取浏览器 Cookie 失败：" + err.Error())
			}
			return
		}
		header, ok := ExtractDouyinCookies(cookies)
		if ok {
			a.postCookieDisplay(header)
		} else {
			a.postCookieDisplay("")
		}

		a.mu.Lock()
		a.cookieReading = false
		shouldSync, showInitial := a.autoSync.Decide(header, ok, manual, a.syncing, a.alertOpen || a.alertQueued)
		if shouldSync {
			a.syncing = true
		}
		a.mu.Unlock()

		if !ok {
			if manual {
				a.postStatus("状态：尚未检测到抖音登录，请先在下方页面扫码或手机号登录")
				a.postAlert("还没有检测到抖音登录态。\n\n请先在下方抖音官方页面完成扫码或手机号登录，然后再点击「立即同步到音箱」。", 0x30)
			}
			return
		}
		if showInitial {
			a.postStatus(fmt.Sprintf("状态：已检测到本机抖音登录 Cookie（%d 字节）。可点击「立即同步到音箱」，或点「复制 Cookie」手动粘贴。", len(header)))
			return
		}
		if !shouldSync {
			return
		}

		ip := strings.TrimSpace(getControlText(a.editIP))
		pass := getControlText(a.editPass)
		if !manual && (ip == "" || strings.TrimSpace(pass) == "") {
			a.mu.Lock()
			a.syncing = false
			a.mu.Unlock()
			a.postStatus(fmt.Sprintf("状态：✅ 已检测到抖音登录 Cookie（%d 字节），请在上方输入「音箱 IP」和「Web88 密码」后点击「立即同步到音箱」", len(header)))
			return
		}
		if manual && (ip == "" || strings.TrimSpace(pass) == "") {
			a.mu.Lock()
			a.syncing = false
			a.mu.Unlock()
			msg := "请先在上方填写「音箱 IP」和「Web88 密码」，然后再点击「立即同步到音箱」。"
			if ip == "" && strings.TrimSpace(pass) != "" {
				msg = "请先在上方填写「音箱 IP」，然后再点击「立即同步到音箱」。"
			} else if ip != "" && strings.TrimSpace(pass) == "" {
				msg = "请先在上方填写「Web88 密码」，然后再点击「立即同步到音箱」。"
			}
			a.postStatus("状态：" + msg)
			a.postAlert(msg, 0x30)
			return
		}

		_, _, _ = procEnableWindow.Call(a.btnSync, 0)
		a.postStatus("状态：已检测到抖音登录，正在同步到音箱 " + ip + " …")

		go func(targetIP, targetPass, cookieHdr string, wasManual bool) {
			ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
			defer cancel()
			msgText, syncErr := SyncCookieToSpeaker(ctx, targetIP, targetPass, cookieHdr)

			a.mu.Lock()
			a.syncing = false
			a.autoSync.RecordResult(cookieHdr, syncErr)
			a.mu.Unlock()
			_, _, _ = procEnableWindow.Call(a.btnSync, 1)

			if syncErr != nil {
				a.postStatus("状态：同步失败 — " + syncErr.Error())
				extra := "\n\n已停止自动重试，请先修改上方「音箱 IP」或「Web88 密码」后，再点击「立即同步到音箱」。\n您也可以点击「复制 Cookie」手动粘贴到音箱 Web88 页面。"
				if wasManual {
					extra = "\n\n请核对上方「音箱 IP」和「Web88 密码」后重试，或点击「复制 Cookie」手动粘贴到音箱 Web88 页面。"
				}
				a.postAlert("同步到音箱失败：\n\n"+syncErr.Error()+extra, 0x10)
				return
			}
			a.postStatus("状态：✅ 同步成功 — " + msgText)
			a.postAlert("同步成功！\n\n音箱反馈："+msgText+"\n\n现在可以直接对小爱点歌（哔哩哔哩 + 抖音双源已就绪）。", 0x40)
		}(ip, pass, header, manual)
	}); err != nil {
		a.mu.Lock()
		a.cookieReading = false
		a.mu.Unlock()
		if manual {
			a.postStatus("状态：读取浏览器 Cookie 失败：" + err.Error())
		}
	}
}

func (a *uiApp) triggerClear() {
	if a.chromium != nil && a.webviewReady {
		_ = a.chromium.DeleteAllCookies()
		a.chromium.Navigate(douyinURL)
	}
	a.mu.Lock()
	a.autoSync.Reset()
	a.mu.Unlock()
	a.postCookieDisplay("")

	ip := strings.TrimSpace(getControlText(a.editIP))
	pass := getControlText(a.editPass)
	if ip == "" || strings.TrimSpace(pass) == "" {
		a.postStatus("状态：已清除本机登录缓存（未填写音箱 IP/密码，未操作音箱侧），可在下方重新登录")
		return
	}
	a.postStatus("状态：已清除本机登录缓存，正在清除音箱上的抖音登录…")
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		msgText, err := ClearSpeakerDouyin(ctx, ip, pass)
		if err != nil {
			a.postStatus("状态：本机登录已清除（音箱侧未清除：" + err.Error() + "），可在下方重新登录")
			return
		}
		a.postStatus("状态：✅ 本机与音箱抖音登录均已清除（" + msgText + "），请在下方扫码登录新账号")
	}()
}

func wndProc(hwnd uintptr, message uint32, wParam, lParam uintptr) uintptr {
	switch message {
	case 15:
		if app != nil {
			app.paint()
			return 0
		}
	case 0x2b:
		if app != nil && lParam != 0 {
			app.paintButton((*buttonData)(unsafe.Pointer(lParam)))
			return 1
		}
	case 0x138, 0x133:
		if app != nil {
			if lParam == app.editCookie || lParam == app.editIP || lParam == app.editPass {
				colorText.Call(wParam, ink)
				colorBg.Call(wParam, paper)
				return whiteBrush
			}
			fg := uintptr(ink)
			if lParam == app.statusLabel {
				fg = gray
			}
			colorText.Call(wParam, fg)
			colorBg.Call(wParam, fog)
			return bgBrush
		}

	case wmSize:
		if app != nil {
			app.layoutControls()
		}
		return 0
	case wmGetMinMaxInfo:
		if app != nil && lParam != 0 {
			mmi := (*minMaxInfo)(unsafe.Pointer(lParam))
			mmi.MinTrackSize.X = app.dp(720)
			mmi.MinTrackSize.Y = app.dp(540)
			return 0
		}
	case wmDpiChanged:
		if app != nil {
			newDPI := int32(wParam & 0xffff)
			app.applyFont(newDPI)
			if lParam != 0 {
				suggested := (*rect)(unsafe.Pointer(lParam))
				_, _, _ = procSetWindowPos.Call(
					hwnd, 0,
					uintptr(suggested.Left), uintptr(suggested.Top),
					uintptr(suggested.Right-suggested.Left), uintptr(suggested.Bottom-suggested.Top),
					0x0014, // SWP_NOZORDER | SWP_NOACTIVATE
				)
			}
			app.layoutControls()
		}
		return 0
	case wmTimer:
		if wParam == timerPollCookie && app != nil {
			app.triggerSync(false)
		}
		return 0
	case wmCommand:
		id := uint16(wParam & 0xffff)
		if app != nil {
			switch id {
			case idBtnSync:
				app.triggerSync(true)
			case idBtnClear:
				app.triggerClear()
			case idBtnCopyCookie:
				app.readCookiesOnly(true, true)
			case idBtnReadCookie:
				app.readCookiesOnly(false, true)
			case idBtnReload:
				if app.chromium != nil && app.webviewReady {
					app.chromium.Navigate(douyinURL)
					app.postStatus("状态：已重新加载抖音官网，请在下方扫码或手机号登录")
				}
			case idBtnWeb88:
				base, err := NormalizeSpeakerBaseURL(getControlText(app.editIP))
				if err != nil {
					app.postStatus("状态：请先在上方填写音箱 IP 地址，再打开 Web88")
				} else {
					_, _, _ = procShellExecuteW.Call(hwnd, uintptr(unsafe.Pointer(utf16Ptr("open"))), uintptr(unsafe.Pointer(utf16Ptr(base+"/"))), 0, 0, 1)
				}
			}
		}
		return 0
	case wmAppStatus:
		if app != nil {
			app.mu.Lock()
			t := app.pendingStatus
			app.mu.Unlock()
			setControlText(app.statusLabel, t)
		}
		return 0
	case wmAppCookie:
		if app != nil {
			app.mu.Lock()
			c := app.pendingCookie
			prev := app.displayedCookie
			app.displayedCookie = c
			app.mu.Unlock()
			if c != prev {
				if c == "" {
					setControlText(app.editCookie, cookiePlaceholder)
				} else {
					setControlText(app.editCookie, c)
				}
			}
		}
		return 0
	case wmAppAlert:
		if app != nil {
			app.mu.Lock()
			if app.alertOpen || !app.alertQueued {
				app.mu.Unlock()
				return 0
			}
			t := app.pendingAlertText
			icon := app.pendingAlertIcon
			app.alertQueued = false
			app.alertOpen = true
			app.mu.Unlock()
			_, _, _ = procMessageBoxW.Call(hwnd, uintptr(unsafe.Pointer(utf16Ptr(t))), uintptr(unsafe.Pointer(utf16Ptr("小爱-抖音登录工具"))), uintptr(icon))
			app.mu.Lock()
			app.alertOpen = false
			app.mu.Unlock()
		}
		return 0
	case wmDestroy:
		_, _, _ = procKillTimer.Call(hwnd, timerPollCookie)
		if app != nil && app.font != 0 {
			_, _, _ = procDeleteObject.Call(app.font)
			app.font = 0
		}
		_, _, _ = procPostQuitMessage.Call(0)
		return 0
	}
	r, _, _ := procDefWindowProcW.Call(hwnd, uintptr(message), wParam, lParam)
	return r
}

func makeChild(parent, hInst, font uintptr, className, text string, style uint32, id int32) uintptr {
	hwnd, _, _ := procCreateWindowExW.Call(
		0,
		uintptr(unsafe.Pointer(utf16Ptr(className))),
		uintptr(unsafe.Pointer(utf16Ptr(text))),
		uintptr(0x50000000|style), // WS_CHILD | WS_VISIBLE | style
		0, 0, 100, 30,
		parent, uintptr(id), hInst, 0,
	)
	if font != 0 && hwnd != 0 {
		_, _, _ = procSendMessageW.Call(hwnd, wmSetFont, font, 1)
	}
	return hwnd
}

func calcInitialWindowRect(dpi int32) (x, y, w, h int32) {
	var work rect
	r, _, _ := procSystemParametersInfoW.Call(spiGetWorkArea, 0, uintptr(unsafe.Pointer(&work)), 0)
	workW := int32(1440)
	workH := int32(900)
	if r != 0 && work.Right > work.Left && work.Bottom > work.Top {
		workW = work.Right - work.Left
		workH = work.Bottom - work.Top
	}
	wantW := scaleDPI(1220, dpi)
	wantH := scaleDPI(860, dpi)
	maxW := workW * 92 / 100
	maxH := workH * 92 / 100
	if wantW > maxW {
		wantW = maxW
	}
	if wantH > maxH {
		wantH = maxH
	}
	minW := scaleDPI(760, dpi)
	minH := scaleDPI(580, dpi)
	if wantW < minW && minW <= workW {
		wantW = minW
	}
	if wantH < minH && minH <= workH {
		wantH = minH
	}
	x = work.Left + (workW-wantW)/2
	y = work.Top + (workH-wantH)/2
	return x, y, wantW, wantH
}

func main() {
	showVersion := flag.Bool("version", false, "print version")
	flag.Parse()
	if *showVersion {
		fmt.Println(version)
		return
	}

	runtime.LockOSThread()
	_, _, _ = procCoInitializeEx.Call(0, 2) // COINIT_APARTMENTTHREADED
	if procSetProcessDpiAwarenessContext.Find() == nil {
		// DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4
		_, _, _ = procSetProcessDpiAwarenessContext.Call(^uintptr(3))
	} else if procSetProcessDPIAware.Find() == nil {
		_, _, _ = procSetProcessDPIAware.Call()
	}

	hInst, _, _ := procGetModuleHandleW.Call(0)
	cursor, _, _ := procLoadCursorW.Call(0, 32512) // IDC_ARROW

	className := utf16Ptr("LX06DouyinLoginWindow")
	initPalette(hInst)
	wc := wndClassExW{
		hIcon: makeIcon(hInst, scaleDPI(32, systemDPI())), hIconSm: makeIcon(hInst, scaleDPI(16, systemDPI())),
		cbSize:        uint32(unsafe.Sizeof(wndClassExW{})),
		style:         0x0003,
		lpfnWndProc:   syscall.NewCallback(wndProc),
		hInstance:     hInst,
		hCursor:       cursor,
		hbrBackground: bgBrush,
		lpszClassName: className,
	}
	_, _, _ = procRegisterClassExW.Call(uintptr(unsafe.Pointer(&wc)))

	initDPI := systemDPI()
	winX, winY, winW, winH := calcInitialWindowRect(initDPI)
	title := "小爱-抖音登录工具"
	hwnd, _, _ := procCreateWindowExW.Call(
		0,
		uintptr(unsafe.Pointer(className)),
		uintptr(unsafe.Pointer(utf16Ptr(title))),
		0x02CF0000, // clip child controls
		uintptr(winX), uintptr(winY), uintptr(winW), uintptr(winH),
		0, 0, hInst, 0,
	)
	if hwnd == 0 {
		os.Exit(1)
	}

	actualDPI := windowDPI(hwnd)
	font := createScaledFont(actualDPI)
	app = &uiApp{hwnd: hwnd, font: font, dpi: actualDPI, displayedCookie: "__init__"}

	// Row 1 controls: IP, Password (both empty by default; user enters them), Sync, Clear, Reload, Open Web88
	app.lblIP = makeChild(hwnd, hInst, font, "STATIC", "音箱 IP", 0x00000200, 0)
	app.editIP = makeChild(hwnd, hInst, font, "EDIT", "", 0x00000080, idEditIP) // WS_BORDER | ES_AUTOHSCROLL
	_, _, _ = procSendMessageW.Call(app.editIP, emSetCueBanner, 1, uintptr(unsafe.Pointer(utf16Ptr("请输入音箱 IP"))))
	app.lblPass = makeChild(hwnd, hInst, font, "STATIC", "Web88 密码", 0x00000200, 0)
	app.editPass = makeChild(hwnd, hInst, font, "EDIT", "", 0x000000A0, idEditPass) // WS_BORDER | ES_PASSWORD | ES_AUTOHSCROLL
	_, _, _ = procSendMessageW.Call(app.editPass, emSetCueBanner, 1, uintptr(unsafe.Pointer(utf16Ptr("请输入 Web88 密码"))))

	app.btnSync = makeChild(hwnd, hInst, font, "BUTTON", "立即同步到音箱", 0x0000000B, idBtnSync)
	app.btnClear = makeChild(hwnd, hInst, font, "BUTTON", "退出并换号", 0x0000000B, idBtnClear)
	app.btnReload = makeChild(hwnd, hInst, font, "BUTTON", "刷新网页", 0x0000000B, idBtnReload)
	app.btnWeb88 = makeChild(hwnd, hInst, font, "BUTTON", "Web88 管理", 0x0000000B, idBtnWeb88)

	// Row 2 controls: Live Cookie display + Copy + Refresh
	app.lblCookie = makeChild(hwnd, hInst, font, "STATIC", "抖音 Cookie", 0x00000200, 0)
	app.editCookie = makeChild(hwnd, hInst, font, "EDIT", cookiePlaceholder, 0x00000880, idEditCookie) // WS_BORDER | ES_READONLY | ES_AUTOHSCROLL
	app.btnCopyCookie = makeChild(hwnd, hInst, font, "BUTTON", "复制 Cookie", 0x0000000B, idBtnCopyCookie)
	app.btnReadCookie = makeChild(hwnd, hInst, font, "BUTTON", "刷新 Cookie", 0x0000000B, idBtnReadCookie)

	// Row 3: Live status bar
	app.statusLabel = makeChild(hwnd, hInst, font, "STATIC",
		"请填写音箱 IP 和 Web88 密码，再在下方登录抖音。登录后将自动同步到音箱。",
		0x00002000, idStatusText)

	// Bottom host container for WebView2
	app.hostHwnd = makeChild(hwnd, hInst, 0, "STATIC", "", 0x02000000, 0)

	// If actual window DPI differs from initial system DPI, resize once cleanly
	if actualDPI != initDPI {
		nx, ny, nw, nh := calcInitialWindowRect(actualDPI)
		_, _, _ = procSetWindowPos.Call(hwnd, 0, uintptr(nx), uintptr(ny), uintptr(nw), uintptr(nh), 0x0014)
	}

	_, _, _ = procShowWindow.Call(hwnd, 5) // SW_SHOW
	_, _, _ = procUpdateWindow.Call(hwnd)
	app.layoutControls()

	// Embed Edge WebView2 inside hostHwnd
	chromium := edge.NewChromium()
	chromium.DataPath = filepath.Join(appDataDir(), "WebView2Data")
	app.chromium = chromium
	if !chromium.Embed(app.hostHwnd) {
		_, _, _ = procMessageBoxW.Call(hwnd,
			uintptr(unsafe.Pointer(utf16Ptr("未能初始化 Microsoft Edge WebView2 运行时。\n\n请确认系统已安装 Edge 浏览器或 WebView2 Runtime 后重试。"))),
			uintptr(unsafe.Pointer(utf16Ptr("小爱-抖音登录工具"))),
			0x10,
		)
		os.Exit(1)
	}
	app.webviewReady = true
	app.layoutControls()
	chromium.Navigate(douyinURL)

	// Poll every 2 seconds to auto-display Cookie and auto-sync after fresh QR/SMS login
	_, _, _ = procSetTimer.Call(hwnd, timerPollCookie, 2000, 0)

	var m msg
	for {
		ret, _, _ := procGetMessageW.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0)
		if int32(ret) <= 0 {
			break
		}
		_, _, _ = procTranslateMessage.Call(uintptr(unsafe.Pointer(&m)))
		_, _, _ = procDispatchMessageW.Call(uintptr(unsafe.Pointer(&m)))
	}
}
