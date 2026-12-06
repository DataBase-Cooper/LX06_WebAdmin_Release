// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"fmt"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestQishuiExactSearchKeepsPublicSearchAndUsesTheAccountForPlayback(t *testing.T) {
	old := http.DefaultTransport
	defer func() { http.DefaultTransport = old }()
	detailCalls := 0
	http.DefaultTransport = testRoundTripper(func(req *http.Request) (*http.Response, error) {
		respond := func(body string) (*http.Response, error) {
			return &http.Response{StatusCode: http.StatusOK, Body: io.NopCloser(strings.NewReader(body))}, nil
		}
		if req.URL.Host != "api.qishui.com" {
			t.Fatal("unexpected provider host")
		}
		switch req.URL.Path {
		case "/luna/sug":
			if req.Header.Get("Cookie") != "" || req.URL.Query().Get("q") != "林俊杰 江南" {
				t.Fatal("catalogue request used account credentials or the wrong query")
			}
			return respond(`{"sugs":[{"suggestion":"林俊杰 江南","content_type":"track","entity":{"track":{"id":"42"}}}]}`)
		case "/luna/h5/track_v2":
			detailCalls++
			if detailCalls == 1 {
				if req.Header.Get("Cookie") != "sessionid=fixture" {
					t.Fatal("playback request did not use the saved account")
				}
				return respond(`{"status_code":403}`)
			}
			if req.Header.Get("Cookie") != "" {
				t.Fatal("public fallback reused the rejected credentials")
			}
			video := `{"video_duration":53.012,"video_list":[{"main_url":"https://fixture.invalid/audio.m4a"}]}`
			return respond(fmt.Sprintf(`{"track":{"id":"42","name":"江南","duration":267900,"artists":[{"name":"林俊杰"}]},"track_player":{"video_model":%q}}`, video))
		default:
			t.Fatalf("unexpected request: %s", req.URL.Path)
			return nil, nil
		}
	})
	tracks, err := qishuiSuggestedTracks("江南", "林俊杰", "sessionid=fixture")
	if err != nil || detailCalls != 2 || len(tracks) != 1 || tracks[0].Quality != "preview" || tracks[0].DurationMS != 53012 {
		t.Fatalf("wrong public fallback or preview: tracks=%+v calls=%d err=%v", tracks, detailCalls, err)
	}
}
