package main

import (
	"encoding/json"
	"errors"
	"net/http"
	"net/http/cookiejar"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"

	"golang.org/x/crypto/ssh"
)

func TestLANWebChecksIdentityAndHomePage(t *testing.T) {
	expected := reply{OK: true, Version: newVersion, Source: "image", RunningSlot: "boot1",
		BootID: "11111111-1111-1111-1111-111111111111"}
	for _, scenario := range []struct {
		name, failed string
	}{
		{"healthy", ""},
		{"different speaker", "不匹配"},
		{"home missing", "HTTP 404"},
		{"empty home", "长度异常"},
		{"short response", "传输中断"},
	} {
		t.Run(scenario.name, func(t *testing.T) {
			s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.URL.Path == "/api/version" {
					v := expected
					if scenario.name == "different speaker" {
						v.BootID = "22222222-2222-2222-2222-222222222222"
					}
					json.NewEncoder(w).Encode(v)
					return
				}
				w.Header().Set("Content-Type", "text/html; charset=utf-8")
				switch scenario.name {
				case "home missing":
					w.WriteHeader(http.StatusNotFound)
				case "empty home":
					return
				case "short response":
					w.Header().Set("Content-Length", "800")
				}
				w.Write([]byte("<!doctype html><h1>LX06</h1>"))
			}))
			defer s.Close()
			err := checkLANWeb(api{s.URL, s.Client()}, expected)
			if scenario.failed == "" && err != nil ||
				scenario.failed != "" && (err == nil || !strings.Contains(err.Error(), scenario.failed)) {
				t.Fatalf("got %v, expected %q", err, scenario.failed)
			}
		})
	}
}

func TestPackedRC71Home(t *testing.T) {
	host := os.Getenv("LX06_RC71_FIXTURE_IP")
	if host == "" {
		t.Skip("isolated packed RC71 image only")
	}
	expected := reply{Version: newVersion, Source: "image", RunningSlot: "boot1",
		BootID: os.Getenv("LX06_RC71_FIXTURE_BOOT_ID")}
	if err := checkLANWeb(lanAPI(host), expected); err != nil {
		t.Fatal(err)
	}
}

func TestBootProof(t *testing.T) {
	id := "11111111-1111-1111-1111-111111111111"
	v := reply{Version: newVersion, Source: "image", BootID: id, RunningSlot: "boot1"}
	if !targetBoot(v, "22222222-2222-2222-2222-222222222222") || targetBoot(v, id) {
		t.Fatal("boot-id gating")
	}
	v.RunningSlot = "unknown"
	if targetBoot(v, "") {
		t.Fatal("wrong slot")
	}
}
func TestUploadErrors(t *testing.T) {
	for _, drop := range []bool{false, true} {
		calls := 0
		s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			calls++
			if r.Header.Get("X-LX06-Wipe") != "0" || r.Header.Get("X-LX06-Receipt") != "test" || r.URL.Path != "/api/upgrade/install" {
				t.Error("headers")
			}
			if drop {
				c, _, _ := w.(http.Hijacker).Hijack()
				c.Close()
				return
			}
			w.WriteHeader(413)
			w.Write([]byte(`{"ok":false,"error":"image_too_large_for_slot"}`))
		}))
		f, e := os.Open("activate.sh")
		if e != nil {
			t.Fatal(e)
		}
		_, e = (api{s.URL, s.Client()}).upload("install", f, 10, "test")
		f.Close()
		s.Close()
		if calls != 1 || e == nil {
			t.Fatal("must not retry")
		}
		var rej *serverError
		if errors.As(e, &rej) == drop {
			t.Fatal(e)
		}
	}
}
func TestARM(t *testing.T) {
	pass := os.Getenv("LX06_FIXTURE_PASSWORD")
	if pass == "" {
		t.Skip("isolated ARM fixture only")
	}
	jar, _ := cookiejar.New(nil)
	w := api{"http://127.0.0.1:88", &http.Client{Jar: jar, Timeout: 100 * time.Second}}
	if key := os.Getenv("LX06_FIXTURE_HOSTKEY"); key != "" {
		pub, _, _, _, err := ssh.ParseAuthorizedKey([]byte(key))
		if err != nil {
			t.Fatal(err)
		}
		cfg := &ssh.ClientConfig{User: "root", Auth: []ssh.AuthMethod{ssh.Password(pass)}, HostKeyCallback: ssh.FixedHostKey(pub)}
		c, err := connect("127.0.0.1", cfg)
		if err != nil {
			t.Fatal(err)
		}
		defer c.Close()
		w = sshAPI(c, "127.0.0.1")
		if err := activate(c); err != nil {
			t.Fatal(err)
		}
	}
	if e := w.login([]byte(pass)); e != nil {
		t.Fatal(e)
	}
	v, e := w.request("/api/version", nil, 0, nil)
	if e != nil || v.Version != oldVersion {
		t.Fatal(v, e)
	}
	f, e := verifiedFile(os.Getenv("LX06_FIXTURE_OTA"))
	if e != nil {
		t.Fatal(e)
	}
	defer f.Close()
	p, e := w.upload("verify", f, otaSize, "")
	if e != nil || !planOK(p, v) {
		t.Fatal("verify", e, p.Version, p.Source)
	}
	a, e := w.upload("install", f, otaSize, p.Receipt)
	if e != nil || !a.Accepted || a.Target != "boot1" || a.Source != "boot0" || a.Version != newVersion || strings.Trim(string(a.Wipe), "\"") != "0" {
		t.Fatal("install", a, e)
	}
	st, e := w.request("/api/upgrade/status", nil, 0, nil)
	if e != nil || st.OTA.State != "succeeded" || st.OTA.Target != "boot1" {
		t.Fatal(st, e)
	}
}
