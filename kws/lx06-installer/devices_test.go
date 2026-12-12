package main

import (
	"net/http"
	"net/http/httptest"

	"os"
	"path/filepath"
	"regexp"
	"testing"
)

func TestConfirmedCloseStages(t *testing.T) {
	for _, phase := range []flashPhase{phaseConnect, phaseWrite, phaseBake, phaseReboot} {
		a := &App{}
		if !a.beginFlash("official", SSHConfig{}, nil, false) {
			t.Fatal("begin")
		}
		f := a.flash
		f.phase = phase
		if a.confirmWindowClose(&flashState{}) || !a.confirmWindowClose(f) || !a.closing {
			t.Fatal("close")
		}
		if (phase == phaseConnect) != f.cancelOK {
			t.Fatal(phase)
		}
		f.active = false
		if a.beginFlash("official", SSHConfig{}, nil, false) {
			t.Fatal("started after close")
		}
		a.work.Done()
	}
	f := &flashState{phase: phaseConnect, active: true, wipeDecided: true}
	a := &App{flash: f}
	if !a.confirmWindowClose(f) || f.cancelOK {
		t.Fatal("interrupted DATA")
	}
}
func TestXiaomiDiscovery(t *testing.T) {
	ips := map[string]string{}
	addXiaomiNeighbors(ips, map[string]string{"192.168.1.17": "8c:de:f9:00:00:01", "192.168.1.23": "00:00:00:00:00:01", "8.8.8.8": "8c:de:f9:00:00:03"})
	if _, ok := ips["192.168.1.17"]; !ok || len(ips) != 1 {
		t.Fatal("neighbor selection")
	}
	if validSiteProfile("../folder") {
		t.Fatal("unsafe profile")
	}
}
func TestDeviceListSafety(t *testing.T) {
	for _, bad := range []string{"127.0.0.1", "8.8.8.8", "10.2.3.4:80", "localhost", "::1"} {
		if privateAddr(bad) {
			t.Fatal(bad)
		}
	}
	dir := t.TempDir()
	d := deviceManager{file: filepath.Join(dir, "speakers.json"), list: []speaker{{IP: "10.1.1.1"}, {IP: "10.1.1.2"}}}
	if e := d.save(); e != nil {
		t.Fatal(e)
	}
	first := d.list[0].Profile
	if !regexp.MustCompile("^[A-Z2-7]{26}$").MatchString(first) || first == d.list[1].Profile {
		t.Fatal("profile")
	}
	if d.save() != nil || d.list[0].Profile != first {
		t.Fatal("changed profile")
	}
	mux := http.NewServeMux()
	registerDevices(mux, &App{dataDir: dir})
	w := httptest.NewRecorder()
	req := httptest.NewRequest("POST", "http://127.0.0.1:3333/api/devices", nil)
	req.RemoteAddr = "127.0.0.1:1234"
	mux.ServeHTTP(w, req)
	if w.Code != 403 {
		t.Fatal(w.Code)
	}
}
func TestSelectedSpeaker(t *testing.T) {
	ip := os.Getenv("LX06_VERIFY_SPEAKER")
	if ip == "" {
		t.Skip()
	}
	d := deviceManager{}
	d.refresh(true)
	for _, s := range d.list {
		if s.IP == ip && s.Online {
			t.Log("discovered", s.IP, s.Version)
			return
		}
	}
	t.Fatal("not discovered")
}
