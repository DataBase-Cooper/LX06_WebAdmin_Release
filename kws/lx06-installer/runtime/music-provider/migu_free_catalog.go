// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"context"
	"fmt"
	"net/http"
	"net/url"
	"os/exec"
	"runtime"
	"slices"
	"strconv"
	"strings"
)

const miguPublicSearch = "https://app.u.nf.migu.cn/pc/resource/song/item/search/v1.0"
const miguPublicListen = "https://app.pd.nf.migu.cn/MIGUM2.0/v1.0/content/sub/listenSong.do"

type miguPublicSong struct {
	Title       string   `json:"songName"`
	Duration    int      `json:"duration"`
	CopyrightID string   `json:"copyrightId"`
	ContentID   string   `json:"contentId"`
	Restrict    *int     `json:"restrictType"`
	Tags        []string `json:"showTags"`
	Singers     []struct {
		Name string `json:"name"`
	} `json:"singerList"`
	Formats []struct {
		Type         string `json:"formatType"`
		ResourceType string `json:"resourceType"`
		Bytes        string `json:"asize"`
	} `json:"audioFormats"`
}

func miguLiveTitle(title string) string {
	title = strings.TrimSpace(title)
	switch {
	case strings.HasSuffix(title, "现场版"):
		return strings.TrimSpace(strings.TrimSuffix(title, "现场版")) + " (Live)"
	case strings.HasSuffix(title, "現場版"):
		return strings.TrimSpace(strings.TrimSuffix(title, "現場版")) + " (Live)"
	case strings.HasSuffix(title, "（Live）"):
		return strings.TrimSpace(strings.TrimSuffix(title, "（Live）")) + " (Live)"
	default:
		return title
	}
}

func miguFreeTracks(ctx context.Context, client *http.Client, scope, title, artist string) ([]track, error) {
	if scope == "random" {
		return nil, nil
	}
	title = miguLiveTitle(title)
	lookup := strings.TrimSpace(artist + " " + strings.TrimSuffix(title, " (Live)"))
	pages := 1
	if scope == "artist" {
		lookup, pages = artist, 2
	}
	if lookup == "" {
		return nil, nil
	}

	// This endpoint hands off to the free HTTPS CDN. Verify that boundary
	// explicitly and keep the catalogue independent of all account sessions.
	transport := client.Transport
	if client == http.DefaultClient && runtime.GOOS == "linux" && runtime.GOARCH == "arm" {
		if curl, err := exec.LookPath("curl"); err == nil {
			transport = miguCurlTransport(curl)
		}
	}
	anon := &http.Client{
		Transport: transport,
		Timeout:   client.Timeout,
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	var tracks []track
	var upstreamError error
	seen := make(map[string]bool)
	probes := 0
	for page := 1; page <= pages && probes < 4; page++ {
		var songs []miguPublicSong
		params := url.Values{"text": {lookup}, "pageNo": {strconv.Itoa(page)}, "pageSize": {"20"}}
		if err := freeJSON(ctx, anon, miguPublicSearch, params, &songs); err != nil {
			return tracks, err
		}
		for _, song := range songs {
			if probes == 4 || ctx.Err() != nil {
				break
			}
			if seen[song.ContentID] || song.Restrict == nil || *song.Restrict != 0 ||
				slices.Contains(song.Tags, "vip") || song.Duration < 5 || song.Duration > 900 {
				continue
			}
			if scope == "artist" && strings.Contains(strings.ToLower(song.Title), "demo") {
				continue
			}
			if scope == "artist" && strings.Contains(song.Title, "伴奏") {
				continue
			}
			if !miguTrackID(song.CopyrightID) || !miguTrackID(song.ContentID) {
				continue
			}
			var singers []string
			for _, singer := range song.Singers {
				singers = append(singers, singer.Name)
			}
			owner := freeMatch(scope, title, artist, miguLiveTitle(song.Title), singers)
			if owner == "" {
				continue
			}
			seen[song.ContentID] = true
			probes++
			address, err := miguFreeStream(ctx, anon, song)
			if err != nil {
				upstreamError = err
			}
			if address == "" {
				continue
			}
			tracks = append(tracks, track{URL: address, DurationMS: song.Duration * 1000,
				Title: song.Title, Artist: owner, Quality: "full"})
			if scope != "artist" || len(tracks) == 3 {
				return tracks, nil
			}
		}
	}
	return tracks, upstreamError
}

func miguTrackID(id string) bool {
	return len(id) > 0 && len(id) <= 32 && strings.IndexFunc(id, func(c rune) bool {
		return !(c >= '0' && c <= '9' || c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z')
	}) == -1
}

func miguFreeStream(ctx context.Context, client *http.Client, song miguPublicSong) (string, error) {
	var expected int64
	for _, format := range song.Formats {
		if format.Type == "PQ" && format.ResourceType == "2" {
			expected, _ = strconv.ParseInt(format.Bytes, 10, 64)
			break
		}
	}
	// PQ is 128 kbps. Require enough bytes for the catalogue duration
	// before probing the actual file's Content-Range.
	if expected < int64(song.Duration)*12000 || expected > 20<<20 {
		return "", nil
	}
	params := url.Values{"toneFlag": {"PQ"}, "netType": {"00"}, "ua": {"Android_migu"},
		"version": {"5.1"}, "copyrightId": {song.CopyrightID}, "contentId": {song.ContentID},
		"resourceType": {"2"}, "channel": {"0"}}
	lease, err := http.NewRequestWithContext(ctx, http.MethodGet, miguPublicListen+"?"+params.Encode(), nil)
	if err != nil {
		return "", err
	}
	lease.Header.Set("Referer", "https://music.migu.cn/")
	response, err := client.Do(lease)
	if err != nil {
		return "", err
	}
	response.Body.Close()
	if response.StatusCode == http.StatusTooManyRequests || response.StatusCode >= 500 {
		return "", fmt.Errorf("Migu free music unavailable: HTTP %d", response.StatusCode)
	}
	if response.StatusCode != http.StatusFound {
		return "", nil
	}
	address, err := response.Location()
	if err != nil || address.Scheme != "https" || address.Host != "freetyst.nf.migu.cn" || address.User != nil {
		return "", nil
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, address.String(), nil)
	if err != nil {
		return "", err
	}
	req.Header.Set("Range", "bytes=0-4095")
	media, err := client.Do(req)
	if err != nil {
		return "", err
	}
	media.Body.Close()
	length := strconv.FormatInt(expected, 10)
	if media.StatusCode != http.StatusPartialContent ||
		media.Header.Get("Content-Range") != "bytes 0-4095/"+length ||
		!strings.HasPrefix(media.Header.Get("Content-Type"), "audio/mpeg") {
		return "", nil
	}
	return address.String(), nil
}
