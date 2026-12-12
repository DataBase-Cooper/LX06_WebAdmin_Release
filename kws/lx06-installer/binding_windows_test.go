package main

import (
	"bytes"
	"crypto/rand"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

func TestBindingResponses(t *testing.T) {
	for _, code := range []int{401, 200, 403} {
		ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			if r.URL.Path == "/api/login" {
				if code == 401 {
					w.WriteHeader(401)
					return
				}
				http.SetCookie(w, &http.Cookie{Name: "webd", Value: "mock"})
			} else {
				c, e := r.Cookie("webd")
				if e != nil || c.Value != "mock" || code == 403 {
					w.WriteHeader(401)
					return
				}
			}
			w.Write([]byte(`{"ok":true}`))
		}))
		_, e := loginSpeaker(ts.URL, "test")
		ts.Close()
		if code == 401 && e != badPassword || code == 403 && e != expiredSession || code == 200 && e != nil {
			t.Fatal(code, e)
		}
	}
	id := rand.Text()
	b, e := protectBinding([]byte("demo-session"), id, false)
	if e != nil || bytes.Contains(b, []byte("demo-session")) {
		t.Fatal("encryption")
	}
	if _, e := protectBinding(b, "another-device", true); e == nil {
		t.Fatal("device isolation")
	}
}
func TestRealWeb88Binding(t *testing.T) {
	ip := os.Getenv("LX06_VERIFY_SPEAKER")
	pass := os.Getenv("LX06_BOX_PASS")
	if !privateAddr(ip) || pass == "" {
		t.Skip()
	}
	if readVersion(ip) == "" {
		t.Fatal("not an LX06")
	}
	d := deviceManager{file: filepath.Join(t.TempDir(), "speakers.json")}
	s := speaker{IP: ip, Profile: rand.Text(), Online: true, MAC: readNeighbors()[ip]}
	if e := d.bind(s, pass); e != nil {
		t.Fatal(e)
	}
	defer d.unbind(s)
	if d.recheck(&s) != nil || !s.Bound {
		t.Fatal("recheck failed")
	}
	t.Log("binding verified")
	msg, e := checkSpeakerMusic(s.baseURL(), d.session(s))
	t.Log(msg, e)
	if e == expiredSession || e == unreachable {
		t.Fatal("session invalid")
	}
}
