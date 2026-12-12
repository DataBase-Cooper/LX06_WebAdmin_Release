package main

import (
	"unsafe"
)

var (
	selectObj                       = gdi32.NewProc("SelectObject")
	solid                           = gdi32.NewProc("CreateSolidBrush")
	colorText                       = gdi32.NewProc("SetTextColor")
	colorBg                         = gdi32.NewProc("SetBkColor")
	roundBox                        = gdi32.NewProc("RoundRect")
	fill                            = user32.NewProc("FillRect")
	drawText                        = user32.NewProc("DrawTextW")
	bgBrush, whiteBrush, headerIcon uintptr
	fieldBounds                     [3]rect
)

const (
	paper     = 0xffffff
	fog       = 0xf8f6f3
	ink       = 0x3e3020
	gray      = 0x726455
	teal      = 0x716e05
	edgeColor = 0xe6dfd7
)

type paintData struct {
	dc              uintptr
	erase           int32
	area            rect
	restore, update int32
	reserved        [32]byte
}
type buttonData struct {
	kind, id, item, action, state uint32
	hwnd, dc                      uintptr
	area                          rect
	data                          uintptr
}

func makeIcon(instance uintptr, sz int32) uintptr {
	h, _, _ := user32.NewProc("LoadImageW").Call(instance, 1, 1, uintptr(sz), uintptr(sz), 0x8000)
	return h
}
func initPalette(instance uintptr) {
	bgBrush, _, _ = solid.Call(fog)
	whiteBrush, _, _ = solid.Call(paper)
	headerIcon = makeIcon(instance, 128)
}
func block(dc uintptr, r rect, brush uintptr) { fill.Call(dc, uintptr(unsafe.Pointer(&r)), brush) }
func pill(dc uintptr, r rect, border, bg uintptr, diam int32) {
	pen, _, _ := gdi32.NewProc("CreatePen").Call(0, 1, border)
	brush, _, _ := solid.Call(bg)
	p, _, _ := selectObj.Call(dc, pen)
	b, _, _ := selectObj.Call(dc, brush)
	roundBox.Call(dc, uintptr(r.Left), uintptr(r.Top), uintptr(r.Right), uintptr(r.Bottom), uintptr(diam), uintptr(diam))
	selectObj.Call(dc, p)
	selectObj.Call(dc, b)
	procDeleteObject.Call(pen)
	procDeleteObject.Call(brush)
}
func label(dc uintptr, r rect, s string, font, fg uintptr, center bool) {
	prev, _, _ := selectObj.Call(dc, font)
	colorText.Call(dc, fg)
	gdi32.NewProc("SetBkMode").Call(dc, 1)
	flags := uintptr(0x824)
	if center {
		flags++
	}
	drawText.Call(dc, uintptr(unsafe.Pointer(utf16Ptr(s))), ^uintptr(0), uintptr(unsafe.Pointer(&r)), flags)
	selectObj.Call(dc, prev)
}
func (a *uiApp) paint() {
	var ps paintData
	dc, _, _ := user32.NewProc("BeginPaint").Call(a.hwnd, uintptr(unsafe.Pointer(&ps)))
	defer user32.NewProc("EndPaint").Call(a.hwnd, uintptr(unsafe.Pointer(&ps)))
	var rc rect
	procGetClientRect.Call(a.hwnd, uintptr(unsafe.Pointer(&rc)))
	d := a.dp
	w := rc.Right
	block(dc, rc, bgBrush)
	block(dc, rect{0, 0, w, d(64)}, whiteBrush)
	user32.NewProc("DrawIconEx").Call(dc, uintptr(d(19)), uintptr(d(11)), headerIcon, uintptr(d(42)), uintptr(d(42)), 0, 0, 3)
	font, _, _ := procCreateFontW.Call(uintptr(-d(20)), 0, 0, 0, 700, 0, 0, 0, 1, 0, 0, 5, 0, uintptr(unsafe.Pointer(utf16Ptr("Microsoft YaHei UI"))))
	label(dc, rect{d(71), 0, d(255), d(64)}, "小爱-抖音登录工具", font, ink, false)
	procDeleteObject.Call(font)
	pill(dc, rect{d(259), d(20), d(320), d(44)}, 0xf0ede2, 0xf0ede2, d(12))
	label(dc, rect{d(259), d(20), d(320), d(44)}, "LX06", a.font, teal, true)
	for _, r := range fieldBounds {
		pill(dc, r, edgeColor, paper, d(14))
	}
	pill(dc, rect{d(21), d(174), d(29), d(182)}, teal, teal, d(8))
}
func (a *uiApp) paintButton(b *buttonData) {
	bg, fg, border := uintptr(paper), uintptr(ink), uintptr(edgeColor)
	if b.hwnd == a.btnSync {
		bg = teal
		fg = paper
		border = teal
	}
	if b.state&1 != 0 {
		bg = 0xe5e1d9
		if b.hwnd == a.btnSync {
			bg = 0x534e02
		}
	}
	if b.state&4 != 0 {
		bg = 0xedeae7
		fg = gray
		border = bg
	}
	if b.state&16 != 0 {
		border = 0x9b8c07
	}
	if b.hwnd == a.btnSync || b.hwnd == a.btnCopyCookie || b.hwnd == a.btnReadCookie {
		block(b.dc, b.area, bgBrush)
	} else {
		block(b.dc, b.area, whiteBrush)
	}
	pill(b.dc, b.area, border, bg, a.dp(15))
	label(b.dc, b.area, getControlText(b.hwnd), a.font, fg, true)
}
func (a *uiApp) field(i int, control uintptr, x, y, w int32) {
	d := a.dp
	fieldBounds[i] = rect{x, y, x + w, y + d(36)}
	moveCtrl(control, x+d(10), y+d(8), w-d(20), d(21))
}
func (a *uiApp) layoutControls() {
	var rc rect
	procGetClientRect.Call(a.hwnd, uintptr(unsafe.Pointer(&rc)))
	d := a.dp
	w, h := rc.Right, rc.Bottom
	if w < d(640) {
		w = d(640)
	}
	pad, gap := d(20), d(9)
	right := w - pad
	y := d(15)
	for _, c := range []uintptr{a.btnClear, a.btnReload, a.btnWeb88} {
		right -= d(104)
		moveCtrl(c, right, y, d(104), d(34))
		right -= gap
	}
	y = d(78)
	action := w - pad - d(142)
	start := pad + d(96)
	free := action - start - d(108) - gap
	ipWidth := free / 2
	moveCtrl(a.lblIP, pad, y, d(94), d(36))
	a.field(0, a.editIP, start, y, ipWidth)
	x := start + ipWidth
	moveCtrl(a.lblPass, x+d(12), y, d(94), d(36))
	a.field(1, a.editPass, x+d(108), y, free-ipWidth)
	moveCtrl(a.btnSync, action, y, d(142), d(36))
	y = d(124)
	moveCtrl(a.lblCookie, pad, y, d(94), d(36))
	x = w - pad - d(142)
	moveCtrl(a.btnCopyCookie, x, y, d(142), d(36))
	x -= gap + d(122)
	moveCtrl(a.btnReadCookie, x, y, d(122), d(36))
	a.field(2, a.editCookie, start, y, x-gap-start)
	moveCtrl(a.statusLabel, d(38), d(167), w-d(56), d(44))
	y = d(214)
	if a.hostHwnd != 0 && h > y {
		moveCtrl(a.hostHwnd, pad, y, w-pad*2, h-y-d(14))
		if a.chromium != nil && a.webviewReady {
			a.chromium.Resize()
		}
	}
	procInvalidateRect.Call(a.hwnd, 0, 1)
}
