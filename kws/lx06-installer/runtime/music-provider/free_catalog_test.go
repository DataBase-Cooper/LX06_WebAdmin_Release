package main

import (
	"context"
	"fmt"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestFreeCatalogMergesSourcesAndRejectsGatedTracks(t *testing.T) {
	t.Parallel()
	client := &http.Client{Transport: freeTestTransport(4_480_000)}
	rows, err := freeMusicTracks(context.Background(), client, "artist", "Example的歌", "Example")
	if err != nil || len(rows) != 2 || rows[0].Title != "First" || rows[1].Title != "Second" {
		t.Fatalf("unexpected merged catalogue: %+v, %v", rows, err)
	}
	for _, row := range rows {
		if row.Quality != "full" || row.Artist != "Example" {
			t.Fatalf("unexpected row: %+v", row)
		}
	}
}

func TestFreeCatalogRejectsPreviewInsteadOfReturningAnUnrelatedTrack(t *testing.T) {
	t.Parallel()
	client := &http.Client{Transport: freeTestTransport(480_000)}
	rows, err := freeMusicTracks(context.Background(), client, "song", "Example的First", "Example")
	if err != nil || len(rows) != 0 {
		t.Fatalf("preview or unrelated track leaked: %+v, %v", rows, err)
	}
}

func freeTestTransport(gdSize int) testRoundTripper {
	return func(r *http.Request) (*http.Response, error) {
		if r.Header.Get("Cookie") != "" || r.Header.Get("Authorization") != "" {
			return nil, fmt.Errorf("unexpected credentials on a free catalogue request")
		}
		var data string
		switch {
		case r.URL.Host == "app.u.nf.migu.cn":
			data = "[]"
		case r.URL.Host == "music-api.gdstudio.xyz" && r.URL.Query().Get("types") == "search":
			data = `[{"id":"13","name":"First","artist":["Example"],"source":"netease"}]`
		case r.URL.Host == "music-api.gdstudio.xyz" && r.URL.Query().Get("id") == "13":
			data = fmt.Sprintf(`{"url":"https://m1.music.126.net/example.mp3","br":128,"size":%d}`, gdSize)
		case r.URL.Host == "music.163.com" && r.URL.Query().Get("ids") == "[13]":
			data = `{"code":200,"songs":[{"id":13,"name":"First","duration":280000}]}`
		case r.URL.Host == "api.audius.co":
			data = `{"data":[
				{"id":"a1","title":"Second","duration":213,"is_available":true,"is_streamable":true,"access":{"stream":true},"user":{"name":"Example"}},
				{"id":"a2","title":"First","duration":280,"is_available":true,"is_streamable":true,"access":{"stream":true},"stream_conditions":{"token":true},"user":{"name":"Example"}},
				{"id":"a3","title":"Other","duration":213,"is_available":true,"is_streamable":true,"access":{"stream":true},"user":{"name":"Another"}}
			]}`
		default:
			return nil, fmt.Errorf("unexpected request: %s", r.URL)
		}
		return &http.Response{StatusCode: http.StatusOK, Body: io.NopCloser(strings.NewReader(data))}, nil
	}
}
