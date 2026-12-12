package main

import (
	"errors"

	webview2 "github.com/jchv/go-webview2"
	"github.com/jchv/go-webview2/pkg/edge"
	"golang.org/x/sys/windows"
	"math"
	"os"
	"path/filepath"
	"unsafe"
)

func protectBinding(data []byte, key string, decode bool) ([]byte, error) {
	if len(data) == 0 || key == "" {
		return nil, expiredSession
	}
	blob := func(b []byte) *windows.DataBlob { return &windows.DataBlob{Size: uint32(len(b)), Data: &b[0]} }
	var out windows.DataBlob
	var e error
	if decode {
		e = windows.CryptUnprotectData(blob(data), nil, blob([]byte(key)), 0, nil, 1, &out)
	} else {
		e = windows.CryptProtectData(blob(data), nil, blob([]byte(key)), 0, nil, 1, &out)
	}
	if e != nil {
		return nil, e
	}
	defer windows.LocalFree(windows.Handle(unsafe.Pointer(out.Data)))
	return append([]byte(nil), unsafe.Slice(out.Data, int(out.Size))...), nil
}

// The external site uses a separate WebView controller and no host bindings.
// Queue WebView creation outside the first controller's JS callback.
func bindSitePanel(w webview2.WebView) error {
	user := windows.NewLazySystemDLL("user32.dll")
	create := user.NewProc("CreateWindowExW")
	destroy := user.NewProc("DestroyWindow")
	place := user.NewProc("SetWindowPos")
	class, _ := windows.UTF16PtrFromString("STATIC")
	var host uintptr
	var current string
	var site *edge.Chromium
	var target string
	var bounds [4]int
	var queued bool
	resize := func() {
		x, y, width, height := bounds[0], bounds[1], bounds[2], bounds[3]
		ok, _, _ := place.Call(host, 0, uintptr(x), uintptr(y), uintptr(width), uintptr(height), 0x50)
		if ok == 0 || !site.PanelRect(0, 0, int32(width), int32(height)) {
			site.ClosePanel()
			destroy.Call(host)
			host = 0
			site = nil
			current = ""
			w.Eval("window.siteFailed()")
			return
		}
		scale := 1.0
		if dpi := user.NewProc("GetDpiForWindow"); dpi.Find() == nil {
			if n, _, _ := dpi.Call(host); n >= 96 {
				scale = float64(n) / 96
			}
		}
		site.GetController().PutZoomFactor(math.Max(0.45, math.Min(1.0, math.Min(float64(width)/1020, float64(height)/550)/scale)))
		site.Show()
	}
	if e := w.Bind("reloadOfficialSite", func() {
		if site != nil && current == target {
			site.Navigate("https://www.douyin.com/")
		} else {
			w.Eval("window.siteReflow()")
		}
	}); e != nil {
		return e
	}
	return w.Bind("placeOfficialSite", func(id string, x, y, width, height int) error {
		if id != "" && (!validSiteProfile(id) || x < 0 || y < 0 || width < 80 || height < 80 || x+width > 32000 || y+height > 32000) {
			return errors.New("窗口尺寸无效")
		}
		target = id
		bounds = [4]int{x, y, width, height}
		if site != nil && id == current && !queued {
			resize()
			return nil
		}
		if queued {
			return nil
		}
		queued = true
		w.Dispatch(func() {
			id := target
			queued = false
			if current != id && site != nil {
				site.NavigationCompletedCallback = nil
				site.ClosePanel()
				destroy.Call(host)
				host = 0
				site = nil
				current = ""
			}
			if id == "" {
				return
			}
			fail := func() { w.Eval("window.siteFailed()") }
			if site == nil {
				base, err := os.UserCacheDir()
				if err != nil {
					fail()
					return
				}
				child := edge.NewChromium()
				queued = true
				defer func() { queued = false }()
				child.DataPath = filepath.Join(base, "LX06Installer", "DouyinSite", id)
				pane, _, _ := create.Call(0, uintptr(unsafe.Pointer(class)), 0, 0x46000000, uintptr(x), uintptr(y), uintptr(width), uintptr(height), uintptr(w.Window()), 0, 0, 0)
				if pane == 0 {
					fail()
					return
				}
				if !child.Embed(pane) || child.GetController() == nil {
					destroy.Call(pane)
					fail()
					return
				}
				w.Dispatch(func() {}) // Wake callbacks queued while Embed pumped the UI thread.

				if id != target {
					child.ClosePanel()
					destroy.Call(pane)
					if target != "" {
						w.Eval("window.siteReflow()")
					}
					return
				}
				host = pane
				site = child
				child.NavigationCompletedCallback = func(_ *edge.ICoreWebView2, args *edge.ICoreWebView2NavigationCompletedEventArgs) {
					if site != child {
						return
					}

					if args.PanelLoaded() {
						w.Eval("window.siteLoaded()")
					} else {
						fail()
					}
				}
				current = id

				site.Navigate("https://www.douyin.com/")
			}
			resize()
		})
		return nil
	})
}
