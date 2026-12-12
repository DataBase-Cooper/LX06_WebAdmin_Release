//go:build windows

package main

import (
	"fmt"
	"math"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"syscall"
	"time"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

const (
	initialWindowWidth  = 1600
	initialWindowHeight = 987
	minimumWindowWidth  = 600
	minimumWindowHeight = 600
	pageZoomDefault     = 100.0
)

var pageZoomPresets = [...]float64{75, 100, 125, 150, 175, 200}

func normalizeNativePageZoom(percent float64) float64 {
	if math.IsNaN(percent) || math.IsInf(percent, 0) {
		return pageZoomDefault
	}
	nearest := pageZoomPresets[0]
	for _, candidate := range pageZoomPresets[1:] {
		if math.Abs(candidate-percent) < math.Abs(nearest-percent) {
			nearest = candidate
		}
	}
	return nearest
}

// openInDefaultBrowser opens u via the ShellExecute "open" verb
// (cmd /c start, window hidden). Never fails the app — best effort only.
func openInDefaultBrowser(u string) error {
	cmd := exec.Command("cmd.exe", "/c", "start", "", u)
	hideProcess(cmd)
	return cmd.Start()
}

func sigintCh() <-chan struct{} {
	ch := make(chan struct{})
	go func() {
		sig := make(chan os.Signal, 1)
		signal.Notify(sig, os.Interrupt, syscall.SIGTERM)
		<-sig
		close(ch)
	}()
	return ch
}

func nativeNotice(hwnd uintptr, title, text string, flags uintptr) uintptr {
	message, _ := syscall.UTF16PtrFromString(text)
	caption, _ := syscall.UTF16PtrFromString(title)
	result, _ := windows.MessageBox(windows.HWND(hwnd), message, caption, uint32(flags))
	return uintptr(result)
}

func runWebView(a *App) error {
	name, _ := windows.UTF16PtrFromString("Local\\LX06Installer-USB")
	guard, err := windows.CreateMutex(nil, false, name)
	if guard != 0 {
		defer windows.CloseHandle(guard)
	}
	if err == windows.ERROR_ALREADY_EXISTS {
		nativeNotice(0, "LX06 刷机工具", "工具已打开或正在后台完成刷写。请保持 USB 和电源连接，等待任务完成。", 0x40)
		return nil
	}
	if err != nil {
		return err
	}
	defer a.work.Wait()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return err
	}
	server := &http.Server{Handler: a.routes()}
	go func() { _ = server.Serve(listener) }()
	defer server.Close()

	a.logf("启动: WebView2 窗口创建开始")
	tv := time.Now()
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		Debug: false,
		OnClose: func(hwnd uintptr) bool {
			if a.requestWindowClose() {
				return true
			}
			a.drvMu.Lock()
			busy := a.drvBusy
			a.drvMu.Unlock()
			if busy {
				nativeNotice(hwnd, "正在安装驱动", "请先处理 Windows 授权窗口，等待驱动安装完成。", 0x40)
				return false
			}
			a.flashMu.Lock()
			task := a.flash
			a.flashMu.Unlock()
			text := "确认关闭窗口？\n\n尚未识别设备时会取消等待。已经开始的刷写会在后台继续，完成后程序自动退出。\n\n请保持 USB 和电源连接，不要关机或结束进程。结果保存在 data\\flasher.log。"
			if nativeNotice(hwnd, "关闭 LX06 刷机工具", text, 0x134) != 6 {
				return false
			}
			return a.confirmWindowClose(task)
		},
		AutoFocus: true,
		DataPath:  filepath.Join(a.dataDir, "webview2-data"),
		WindowOptions: webview2.WindowOptions{
			Title:  windowTitle,
			Width:  initialWindowWidth,
			Height: initialWindowHeight,
			IconId: 1,
			Center: false,
		},
	})
	a.logf("启动: WebView2 窗口创建完成，耗时 %d ms", time.Since(tv).Milliseconds())
	if w == nil {
		// No WebView2 Runtime (rare on Win11, possible on stock Win10):
		// fall back to the default browser so the tool still works. The
		// headless server keeps running until the user closes the process.
		u := "http://" + listener.Addr().String() + "/?v=" + url.QueryEscape(version)
		fmt.Fprintln(os.Stderr, "未检测到 WebView2 Runtime，已改用系统默认浏览器打开（本机可能为 Win10 未安装 Runtime）。")
		fmt.Fprintln(os.Stderr, "工具在后台继续运行，请勿关闭进程；按 Ctrl+C 或任务管理器结束 LX06Installer.exe 即可退出。")
		fmt.Fprintln(os.Stderr, u)
		_ = openInDefaultBrowser(u)
		<-sigintCh()
		a.flashMu.Lock()
		a.closing = true
		a.flashMu.Unlock()
		return nil
	}
	defer w.Destroy()
	a.drvMu.Lock()
	a.nativeWindow = uintptr(w.Window())
	a.drvMu.Unlock()
	w.SetSize(minimumWindowWidth, minimumWindowHeight, webview2.HintMin)
	if err := w.Bind("setNativePageZoom", func(percent float64) (float64, error) {
		percent = normalizeNativePageZoom(percent)
		return percent, w.SetZoomFactor(percent / 100)
	}); err != nil {
		return err
	}
	if err := bindSitePanel(w); err != nil {
		return err
	}
	w.Navigate("http://" + listener.Addr().String() + "/?v=" + url.QueryEscape(version))
	w.Run()
	return nil
}
