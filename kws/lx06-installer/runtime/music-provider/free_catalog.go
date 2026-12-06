// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// GD Music API attribution: GD 音乐台 (https://music.gdstudio.xyz/).
// Public catalogues never receive saved provider cookies.
const gdMusicAPI = "https://music-api.gdstudio.xyz/api.php"
const audiusAPI = "https://api.audius.co/v1"

func freeMusicSearch(scope, query, artist string, output *json.Encoder) int {
	ctx, cancel := context.WithTimeout(context.Background(), 5100*time.Millisecond)
	defer cancel()
	rows, err := freeMusicTracks(ctx, http.DefaultClient, scope, query, artist)
	if err != nil && len(rows) == 0 {
		return 1
	}
	for _, song := range rows {
		if output.Encode(song) != nil {
			return 1
		}
	}
	return 0
}

func freeMusicTracks(ctx context.Context, client *http.Client, scope, query, artist string) ([]track, error) {
	switch scope {
	case "random", "song", "search", "artist":
	default:
		return nil, nil
	}
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	title := query
	if _, second, found := strings.Cut(query, "的"); scope == "song" && found {
		title = second
	}
	lookup := strings.TrimSpace(artist + " " + title)
	if scope == "artist" {
		lookup = artist
	}
	// Resolve the preferred anonymous source first. Avoid making all three
	// providers perform TLS handshakes at once on the speaker.
	miguContext, stopMigu := context.WithTimeout(ctx, 3200*time.Millisecond)
	miguTracks, upstreamError := miguFreeTracks(miguContext, client, scope, title, artist)
	stopMigu()
	if len(miguTracks) != 0 {
		return miguTracks, nil
	}
	type result struct {
		rank   int
		tracks []track
		err    error
	}
	var bySource [2][]track
	results := make(chan result, len(bySource))
	go func() {
		songs, err := gdFreeTracks(ctx, client, scope, lookup, title, artist)
		results <- result{0, songs, err}
	}()
	go func() {
		songs, err := audiusFreeTracks(ctx, client, scope, lookup, title, artist)
		results <- result{1, songs, err}
	}()
	for range bySource {
		reply := <-results
		if reply.rank == 0 && len(reply.tracks) != 0 && (scope == "song" || scope == "search") {
			return reply.tracks, nil
		}
		bySource[reply.rank] = reply.tracks
		if reply.err != nil {
			upstreamError = reply.err
		}
	}
	var unique []track
	seen := make(map[string]bool)
	for _, rows := range bySource {
		for _, song := range rows {
			key := strings.ToLower(song.Title + "\x00" + song.Artist)
			if !seen[key] {
				seen[key] = true
				unique = append(unique, song)
			}
			if len(unique) == 3 {
				return unique, nil
			}
		}
	}
	return unique, upstreamError
}

func freeJSON(ctx context.Context, client *http.Client, address string, params url.Values, result any) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, address+"?"+params.Encode(), nil)
	if err != nil {
		return err
	}
	req.Header.Set("Accept", "application/json")
	req.Header.Set("User-Agent", "LX06-Music/1.0")
	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return errors.New("free music catalogue unavailable")
	}
	return json.NewDecoder(io.LimitReader(resp.Body, 384<<10)).Decode(result)
}

func freeMatch(scope, title, artist, candidateTitle string, candidateArtists []string) string {
	if strings.TrimSpace(candidateTitle) == "" {
		return ""
	}
	if (scope == "song" || scope == "search") && !strings.EqualFold(strings.TrimSpace(title), strings.TrimSpace(candidateTitle)) {
		return ""
	}
	if artist != "" {
		for _, name := range candidateArtists {
			if strings.EqualFold(strings.TrimSpace(artist), strings.TrimSpace(name)) {
				return strings.TrimSpace(name)
			}
		}
		return ""
	}
	return strings.TrimSpace(strings.Join(candidateArtists, " / "))
}

func gdFreeTracks(ctx context.Context, client *http.Client, scope, lookup, title, artist string) ([]track, error) {
	if scope == "random" {
		return nil, nil
	}
	var matches []struct {
		ID      string   `json:"id"`
		Name    string   `json:"name"`
		Artists []string `json:"artist"`
		Source  string   `json:"source"`
	}
	params := url.Values{"types": {"search"}, "source": {"netease"}, "name": {lookup}, "count": {"8"}, "pages": {"1"}}
	if err := freeJSON(ctx, client, gdMusicAPI, params, &matches); err != nil {
		return nil, err
	}
	var rows []track
	var upstreamError error
	probed := 0
	for _, match := range matches {
		if probed == 2 || ctx.Err() != nil {
			break
		}
		owner := freeMatch(scope, title, artist, match.Name, match.Artists)
		id, err := strconv.ParseUint(match.ID, 10, 64)
		if owner == "" || match.Source != "netease" || err != nil || id == 0 {
			continue
		}
		probed++
		song, err := gdFullTrack(ctx, client, match.ID, id, match.Name, owner)
		if err != nil {
			upstreamError = err
		}
		if song.URL != "" {
			rows = append(rows, song)
			if scope == "song" || scope == "search" {
				break
			}
		}
	}
	return rows, upstreamError
}

func gdFullTrack(ctx context.Context, client *http.Client, trackID string, id uint64, title, artist string) (track, error) {
	// Compare the returned file with the duration of this exact catalogue ID.
	// The stock player also compares its decoded duration before confirming play.
	type mediaResult struct {
		Info struct {
			URL  string
			Br   int
			Size int64
		}
		Err error
	}
	stream := make(chan mediaResult, 1)
	go func() {
		var result mediaResult
		params := url.Values{"types": {"url"}, "source": {"netease"}, "id": {trackID}, "br": {"128"}}
		result.Err = freeJSON(ctx, client, gdMusicAPI, params, &result.Info)
		stream <- result
	}()
	var detail struct {
		Code  int
		Songs []struct {
			ID       uint64
			Name     string
			Duration int
		}
	}
	err := freeJSON(ctx, client, "https://music.163.com/api/song/detail/", url.Values{"ids": {"[" + trackID + "]"}}, &detail)
	resolved := <-stream
	if err != nil {
		return track{}, err
	}
	if resolved.Err != nil {
		return track{}, resolved.Err
	}
	if detail.Code != 200 || len(detail.Songs) != 1 || detail.Songs[0].ID != id ||
		!strings.EqualFold(detail.Songs[0].Name, title) {
		return track{}, nil
	}
	duration := detail.Songs[0].Duration
	info := resolved.Info
	address, err := url.Parse(info.URL)
	if err != nil || address.Scheme != "https" || address.User != nil || address.Port() != "" ||
		!strings.HasSuffix(address.Hostname(), ".music.126.net") || duration < 5000 || duration > 900000 ||
		info.Br < 32 || info.Br > 320 || info.Size < int64(duration)*int64(info.Br)/10 {
		return track{}, nil
	}
	return track{URL: address.String(), DurationMS: duration, Title: title, Artist: artist, Quality: "full"}, nil
}

func audiusFreeTracks(ctx context.Context, client *http.Client, scope, lookup, title, artist string) ([]track, error) {
	params := url.Values{"app_name": {"LX06"}, "limit": {"8"}}
	endpoint := audiusAPI + "/tracks/search"
	if scope == "random" {
		endpoint = audiusAPI + "/tracks/trending"
	} else {
		params.Set("query", lookup)
	}
	var payload struct {
		Data []struct {
			ID               string
			Title            string
			Duration         int
			IsAvailable      bool            `json:"is_available"`
			IsStreamable     bool            `json:"is_streamable"`
			IsUnlisted       bool            `json:"is_unlisted"`
			StreamConditions json.RawMessage `json:"stream_conditions"`
			Access           struct{ Stream bool }
			User             struct{ Name string }
		}
	}
	if err := freeJSON(ctx, client, endpoint, params, &payload); err != nil {
		return nil, err
	}
	var rows []track
	for _, song := range payload.Data {
		conditions := strings.TrimSpace(string(song.StreamConditions))
		if !song.IsAvailable || !song.IsStreamable || song.IsUnlisted || !song.Access.Stream ||
			(conditions != "" && conditions != "null") || !audiusID(song.ID) || song.Duration < 5 || song.Duration > 900 {
			continue
		}
		owner := freeMatch(scope, title, artist, song.Title, []string{song.User.Name})
		if owner == "" {
			continue
		}
		address := audiusAPI + "/tracks/" + song.ID + "/stream?app_name=LX06"
		rows = append(rows, track{URL: address, DurationMS: song.Duration * 1000, Title: song.Title, Artist: owner, Quality: "full"})
		if len(rows) == 3 {
			break
		}
	}
	return rows, nil
}

func audiusID(id string) bool {
	if len(id) == 0 || len(id) > 24 {
		return false
	}
	return strings.IndexFunc(id, func(c rune) bool {
		return !(c >= '0' && c <= '9' || c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z')
	}) == -1
}
