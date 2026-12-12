package main

import (
	"crypto/rand"
	"encoding/json"
	"fmt"
	webview2 "github.com/jchv/go-webview2"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"runtime"
	"testing"
	"time"
)

func TestOfficialLayout(t *testing.T) {
	if os.Getenv("LX06_TEST_OFFICIAL") != "1" {
		t.Skip()
	}
	enableProcessDPI()
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	dir, e := os.MkdirTemp("", "LX06WebTest-")
	if e != nil {
		t.Fatal(e)
	}
	defer os.RemoveAll(dir)
	t.Setenv("LOCALAPPDATA", dir)
	profile := rand.Text()
	a := &App{dataDir: dir}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/" {
			a.handleIndex(w, r)
			return
		}
		w.Header().Set("Content-Type", "application/json")
		if r.URL.Path == "/api/devices" {
			var q struct{ Action string }
			json.NewDecoder(r.Body).Decode(&q)
			t.Log(q.Action)
			if q.Action == "login" {
				fmt.Fprintf(w, `{"profile":%q}`, profile)
			} else {
				fmt.Fprint(w, `{"list":[{"Name":"展示音箱","Online":true,"Bound":true,"IP":"192.168.1.8"}]}`)
			}
			return
		}
		fmt.Fprint(w, `{"ok":true,"flash":{"active":false},"driver":{},"lines":[]}`)
	}))
	defer srv.Close()
	w := webview2.NewWithOptions(webview2.WebViewOptions{DataPath: filepath.Join(dir, "parent"), WindowOptions: webview2.WindowOptions{Title: "LX06 · 官网面板验证", Width: 2210, Height: 1590, Center: true}})
	if w == nil {
		t.Fatal("parent")
	}
	defer w.Destroy()
	if e := bindSitePanel(w); e != nil {
		t.Fatal(e)
	}
	loaded := 0
	w.Bind("testSignal", func(v string) {
		t.Log(v)
		if v == "ready" {
			loaded++
		}
	})
	w.SetSize(1950, 1460, webview2.HintMin)
	w.Init(`window.addEventListener("error",e=>window.testSignal(e.message));window.addEventListener('load',()=>{setTimeout(()=>{window.testSignal('start');const p=window.placeOfficialSite;window.placeOfficialSite=(id,...args)=>{window.testSignal('place '+id.length+' '+args.join(','));return p(id,...args)};setTimeout(()=>window.testSignal(document.querySelector('#hubMsg').textContent+' '+JSON.stringify(document.querySelector('#officialView').getBoundingClientRect())),3000);const done=window.siteLoaded;window.siteLoaded=()=>{window.testSignal('ready');done();if(!window.retried){window.retried=true;setTimeout(()=>document.querySelector('#reloadSite').click(),2200)}};document.querySelector('#openHub').click();let timer=setInterval(()=>{const b=document.querySelector('#speakerRows .primary');if(b){clearInterval(timer);b.click()}},150)},16000)})`)
	w.Navigate(srv.URL)
	time.AfterFunc(42*time.Second, func() { w.Dispatch(w.Terminate) })
	w.Run()
	if loaded < 2 {
		t.Error("No verified navigation")
	}
}
