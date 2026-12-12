package edge

import (
	"errors"
	"fmt"
	"sync"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
)

// Cookie represents a browser cookie returned by WebView2's ICoreWebView2CookieManager
// (including HttpOnly cookies such as Douyin's sessionid / sid_guard).
type Cookie struct {
	Name       string
	Value      string
	Domain     string
	Path       string
	IsHttpOnly bool
}

type iCoreWebView2CookieVtbl struct {
	_IUnknownVtbl
	GetName       ComProc
	GetValue      ComProc
	PutValue      ComProc
	GetDomain     ComProc
	GetPath       ComProc
	GetExpires    ComProc
	PutExpires    ComProc
	GetIsHttpOnly ComProc
	PutIsHttpOnly ComProc
	GetSameSite   ComProc
	PutSameSite   ComProc
	GetIsSecure   ComProc
	PutIsSecure   ComProc
	GetIsSession  ComProc
}

type ICoreWebView2Cookie struct {
	vtbl *iCoreWebView2CookieVtbl
}

func (c *ICoreWebView2Cookie) Release() uintptr {
	r, _, _ := c.vtbl.Release.Call(uintptr(unsafe.Pointer(c)))
	return r
}

func (c *ICoreWebView2Cookie) getString(proc ComProc) (string, error) {
	var ptr *uint16
	hr, _, _ := proc.Call(uintptr(unsafe.Pointer(c)), uintptr(unsafe.Pointer(&ptr)))
	if int32(hr) < 0 {
		return "", syscall.Errno(hr)
	}
	if ptr == nil {
		return "", nil
	}
	defer windows.CoTaskMemFree(unsafe.Pointer(ptr))
	return windows.UTF16PtrToString(ptr), nil
}

func (c *ICoreWebView2Cookie) toCookie() Cookie {
	name, _ := c.getString(c.vtbl.GetName)
	val, _ := c.getString(c.vtbl.GetValue)
	domain, _ := c.getString(c.vtbl.GetDomain)
	path, _ := c.getString(c.vtbl.GetPath)
	var httpOnly int32
	_, _, _ = c.vtbl.GetIsHttpOnly.Call(uintptr(unsafe.Pointer(c)), uintptr(unsafe.Pointer(&httpOnly)))
	return Cookie{
		Name:       name,
		Value:      val,
		Domain:     domain,
		Path:       path,
		IsHttpOnly: httpOnly != 0,
	}
}

type iCoreWebView2CookieListVtbl struct {
	_IUnknownVtbl
	GetCount        ComProc
	GetValueAtIndex ComProc
}

type ICoreWebView2CookieList struct {
	vtbl *iCoreWebView2CookieListVtbl
}

func (l *ICoreWebView2CookieList) Release() uintptr {
	r, _, _ := l.vtbl.Release.Call(uintptr(unsafe.Pointer(l)))
	return r
}

func (l *ICoreWebView2CookieList) readAll() ([]Cookie, error) {
	var count uint32
	hr, _, _ := l.vtbl.GetCount.Call(uintptr(unsafe.Pointer(l)), uintptr(unsafe.Pointer(&count)))
	if int32(hr) < 0 {
		return nil, syscall.Errno(hr)
	}
	out := make([]Cookie, 0, count)
	for i := uint32(0); i < count; i++ {
		var item *ICoreWebView2Cookie
		hr, _, _ = l.vtbl.GetValueAtIndex.Call(
			uintptr(unsafe.Pointer(l)),
			uintptr(i),
			uintptr(unsafe.Pointer(&item)),
		)
		if int32(hr) < 0 || item == nil {
			continue
		}
		out = append(out, item.toCookie())
		item.Release()
	}
	return out, nil
}

type iCoreWebView2CookieManagerVtbl struct {
	_IUnknownVtbl
	CreateCookie                   ComProc
	CopyCookie                     ComProc
	GetCookies                     ComProc
	AddOrUpdateCookie              ComProc
	DeleteCookie                   ComProc
	DeleteCookies                  ComProc
	DeleteCookiesWithDomainAndPath ComProc
	DeleteAllCookies               ComProc
}

type ICoreWebView2CookieManager struct {
	vtbl *iCoreWebView2CookieManagerVtbl
}

func (m *ICoreWebView2CookieManager) Release() uintptr {
	r, _, _ := m.vtbl.Release.Call(uintptr(unsafe.Pointer(m)))
	return r
}

type iCoreWebView2GetCookiesCompletedHandlerVtbl struct {
	_IUnknownVtbl
	Invoke ComProc
}

type iCoreWebView2GetCookiesCompletedHandler struct {
	vtbl *iCoreWebView2GetCookiesCompletedHandlerVtbl
	id   uintptr
}

var (
	cookieHandlerMu   sync.Mutex
	cookieHandlerNext uintptr = 1
	cookieHandlers    = map[uintptr]*cookieCallbackEntry{}
)

type cookieCallbackEntry struct {
	handler *iCoreWebView2GetCookiesCompletedHandler
	cb      func([]Cookie, error)
}

func getCookiesHandlerQueryInterface(this *iCoreWebView2GetCookiesCompletedHandler, refiid, object uintptr) uintptr {
	if object == 0 {
		return 0x80004003 // E_POINTER
	}
	*(*uintptr)(unsafe.Pointer(object)) = uintptr(unsafe.Pointer(this))
	return 0 // S_OK
}

func getCookiesHandlerAddRef(this *iCoreWebView2GetCookiesCompletedHandler) uintptr {
	return 1
}

func getCookiesHandlerRelease(this *iCoreWebView2GetCookiesCompletedHandler) uintptr {
	return 1
}

func getCookiesHandlerInvoke(this *iCoreWebView2GetCookiesCompletedHandler, hr uintptr, list *ICoreWebView2CookieList) uintptr {
	cookieHandlerMu.Lock()
	entry := cookieHandlers[this.id]
	delete(cookieHandlers, this.id)
	cookieHandlerMu.Unlock()
	if entry == nil || entry.cb == nil {
		return 0
	}
	if int32(hr) < 0 {
		entry.cb(nil, fmt.Errorf("GetCookies failed: 0x%x", uint32(hr)))
		return 0
	}
	if list == nil {
		entry.cb(nil, nil)
		return 0
	}
	cookies, err := list.readAll()
	entry.cb(cookies, err)
	return 0
}

var getCookiesCompletedHandlerVtbl = &iCoreWebView2GetCookiesCompletedHandlerVtbl{
	_IUnknownVtbl: _IUnknownVtbl{
		QueryInterface: NewComProc(getCookiesHandlerQueryInterface),
		AddRef:         NewComProc(getCookiesHandlerAddRef),
		Release:        NewComProc(getCookiesHandlerRelease),
	},
	Invoke: NewComProc(getCookiesHandlerInvoke),
}

func (e *Chromium) getCookieManager() (*ICoreWebView2CookieManager, error) {
	if e == nil || e.webview == nil {
		return nil, errors.New("webview not initialized")
	}
	var wv2 *ICoreWebView2_2
	iid := NewGUID("{9E8F0CF8-E670-4B5E-B2BC-73E061E3184C}")
	hr, _, _ := e.webview.vtbl.QueryInterface.Call(
		uintptr(unsafe.Pointer(e.webview)),
		uintptr(unsafe.Pointer(iid)),
		uintptr(unsafe.Pointer(&wv2)),
	)
	if int32(hr) < 0 || wv2 == nil {
		return nil, fmt.Errorf("QueryInterface(ICoreWebView2_2) failed: 0x%x", uint32(hr))
	}
	defer wv2.vtbl.Release.Call(uintptr(unsafe.Pointer(wv2)))

	var mgr *ICoreWebView2CookieManager
	hr, _, _ = wv2.vtbl.GetCookieManager.Call(
		uintptr(unsafe.Pointer(wv2)),
		uintptr(unsafe.Pointer(&mgr)),
	)
	if int32(hr) < 0 || mgr == nil {
		return nil, fmt.Errorf("GetCookieManager failed: 0x%x", uint32(hr))
	}
	return mgr, nil
}

// GetCookies asynchronously retrieves all cookies (including HttpOnly) matching uri.
// Must be called on the UI / WebView2 STA thread.
func (e *Chromium) GetCookies(uri string, cb func([]Cookie, error)) error {
	mgr, err := e.getCookieManager()
	if err != nil {
		return err
	}
	defer mgr.Release()

	uriPtr, err := windows.UTF16PtrFromString(uri)
	if err != nil {
		return err
	}

	cookieHandlerMu.Lock()
	id := cookieHandlerNext
	cookieHandlerNext++
	handler := &iCoreWebView2GetCookiesCompletedHandler{
		vtbl: getCookiesCompletedHandlerVtbl,
		id:   id,
	}
	cookieHandlers[id] = &cookieCallbackEntry{handler: handler, cb: cb}
	cookieHandlerMu.Unlock()

	hr, _, _ := mgr.vtbl.GetCookies.Call(
		uintptr(unsafe.Pointer(mgr)),
		uintptr(unsafe.Pointer(uriPtr)),
		uintptr(unsafe.Pointer(handler)),
	)
	if int32(hr) < 0 {
		cookieHandlerMu.Lock()
		delete(cookieHandlers, id)
		cookieHandlerMu.Unlock()
		return fmt.Errorf("ICoreWebView2CookieManager.GetCookies failed: 0x%x", uint32(hr))
	}
	return nil
}

// DeleteAllCookies clears all cookies in the WebView2 profile.
// Must be called on the UI / WebView2 STA thread.
func (e *Chromium) DeleteAllCookies() error {
	mgr, err := e.getCookieManager()
	if err != nil {
		return err
	}
	defer mgr.Release()

	hr, _, _ := mgr.vtbl.DeleteAllCookies.Call(uintptr(unsafe.Pointer(mgr)))
	if int32(hr) < 0 {
		return fmt.Errorf("DeleteAllCookies failed: 0x%x", uint32(hr))
	}
	return nil
}
