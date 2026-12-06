package main

import (
	"context"
	"fmt"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestMiguAnonymousCatalogKeepsRecordingVersionsSeparate(t *testing.T) {
	const album = `{"songName":"Example","duration":249,"restrictType":1,"showTags":["vip"],
		"contentId":"01","copyrightId":"11","singerList":[{"name":"Artist"}]}`
	const live = `{"songName":"Example (Live)","duration":249,"restrictType":0,
		"contentId":"02","copyrightId":"12","singerList":[{"name":"Artist"}],
		"audioFormats":[{"formatType":"PQ","resourceType":"2","asize":"3997991"}]}`
	for _, tt := range []struct {
		name, title, rangeTotal string
		want                    int
	}{
		{"explicit live version", "Example现场版", "3997991", 1},
		{"album request must not be replaced", "Example", "3997991", 0},
		{"short file rejected", "Example (Live)", "480000", 0},
	} {
		t.Run(tt.name, func(t *testing.T) {
			transport := testRoundTripper(func(r *http.Request) (*http.Response, error) {
				if r.Header.Get("Cookie") != "" || r.Header.Get("Authorization") != "" {
					return nil, fmt.Errorf("unexpected credentials")
				}
				header := make(http.Header)
				body := ""
				status := 200
				switch r.URL.Host {
				case "app.u.nf.migu.cn":
					if r.URL.Query().Get("text") != "Artist Example" {
						return nil, fmt.Errorf("wrong search query")
					}
					body = "[" + album + "," + live + "]"
				case "app.pd.nf.migu.cn":
					if r.URL.Query().Get("copyrightId") != "12" {
						return nil, fmt.Errorf("attempted playback of the VIP recording")
					}
					status = 302
					header.Set("Location", "https://freetyst.nf.migu.cn/example.mp3")
				case "freetyst.nf.migu.cn":
					if r.Header.Get("Range") != "bytes=0-4095" {
						return nil, fmt.Errorf("unbounded media read")
					}
					status = 206
					header.Set("Content-Type", "audio/mpeg")
					header.Set("Content-Range", "bytes 0-4095/"+tt.rangeTotal)
				default:
					return nil, fmt.Errorf("unexpected host %s", r.URL.Host)
				}
				return &http.Response{StatusCode: status, Header: header, Request: r,
					Body: io.NopCloser(strings.NewReader(body))}, nil
			})
			rows, err := miguFreeTracks(context.Background(), &http.Client{Transport: transport},
				"song", tt.title, "Artist")
			if err != nil || len(rows) != tt.want {
				t.Fatalf("unexpected rows: %+v, %v", rows, err)
			}
			if len(rows) != 0 && (rows[0].Title != "Example (Live)" ||
				rows[0].DurationMS != 249000 || rows[0].Quality != "full") {
				t.Fatalf("unexpected playback track: %+v", rows[0])
			}
		})
	}
}
