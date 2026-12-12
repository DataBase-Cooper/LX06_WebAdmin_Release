package main

import (
	webview2 "github.com/jchv/go-webview2"
	"github.com/jchv/go-webview2/pkg/edge"
	"os"
	"path/filepath"
	"runtime"
	"testing"
	"time"
)

func TestNativePanel(t *testing.T) {
	if os.Getenv("LX06_TEST_PANEL") != "1" {
		t.Skip()
	}
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	dir, err := os.MkdirTemp("", "LX06PanelTest-")
	if err != nil {
		t.Fatal(err)
	}
	defer os.RemoveAll(dir)
	w := webview2.NewWithOptions(webview2.WebViewOptions{DataPath: filepath.Join(dir, "parent"), WindowOptions: webview2.WindowOptions{Title: "LX06 · 窗口兼容性测试", Width: 760, Height: 560}})
	if w == nil {
		t.Fatal("parent")
	}
	defer w.Destroy()
	w.SetHtml("<h2> LX06 </h2>")
	done := false
	w.Dispatch(func() {
		child := edge.NewChromium()
		child.DataPath = filepath.Join(dir, "child")
		if !child.Embed(uintptr(w.Window())) || !child.PanelRect(20, 80, 650, 360) {
			t.Error("embed")
			w.Terminate()
			return
		}
		child.NavigateToString("<h3>WebView2</h3>")
		child.Show()
		time.AfterFunc(600*time.Millisecond, func() {
			w.Dispatch(func() {
				if !child.PanelRect(30, 90, 560, 300) {
					t.Error("resize")
				}
				child.ClosePanel()
				done = true
				w.Terminate()
			})
		})
	})
	w.Run()
	if !done {
		t.Error("not completed")
	}
}
