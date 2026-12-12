package edge

import (
	"github.com/jchv/go-webview2/internal/w32"
	"unsafe"
)

func (e *Chromium) PanelRect(x, y, width, height int32) bool {
	b := w32.Rect{Left: x, Top: y, Right: x + width, Bottom: y + height}
	hr, _, _ := e.controller.vtbl.PutBounds.Call(uintptr(unsafe.Pointer(e.controller)), uintptr(unsafe.Pointer(&b)))
	return int32(hr) >= 0
}
func (e *Chromium) ClosePanel() {
	if e.controller != nil {
		e.controller.vtbl.Close.Call(uintptr(unsafe.Pointer(e.controller)))
		e.controller.vtbl.Release.Call(uintptr(unsafe.Pointer(e.controller)))
		if e.webview != nil {
			e.webview.vtbl.Release.Call(uintptr(unsafe.Pointer(e.webview)))
			e.webview.vtbl.Release.Call(uintptr(unsafe.Pointer(e.webview)))
			e.webview = nil
		}
		e.controller = nil
	}
}

func (a *ICoreWebView2NavigationCompletedEventArgs) PanelLoaded() bool {
	var ok int32
	hr, _, _ := a.vtbl.GetIsSuccess.Call(uintptr(unsafe.Pointer(a)), uintptr(unsafe.Pointer(&ok)))
	return int32(hr) >= 0 && ok != 0
}
