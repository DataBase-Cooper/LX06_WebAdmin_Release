// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/model"
)

// The public suggestion endpoint returns IDs even when guest full-text search
// is empty. A suggestion is only a lookup hint. The track's detail determines
// its title and performers before it can enter the playback queue.
func qishuiSuggestedTracks(title, artist, cookie string) ([]track, error) {
	keyword := strings.TrimSpace(artist + " " + title)
	var result struct {
		Suggestions []struct {
			Label  string `json:"suggestion"`
			Kind   string `json:"content_type"`
			Entity struct {
				Track struct {
					ID string `json:"id"`
				} `json:"track"`
			} `json:"entity"`
		} `json:"sugs"`
	}
	client := &http.Client{Timeout: 1800 * time.Millisecond, CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
		return http.ErrUseLastResponse
	}}
	params := url.Values{"q": {keyword}, "sug_scene": {"search_sug"}}
	if err := qishuiGetJSON(client, "/luna/sug", params, "", &result); err != nil {
		return nil, err
	}
	var tracks []track
	seen := make(map[string]bool)
	attempts := 0
	for _, suggestion := range result.Suggestions {
		if attempts == 3 {
			break
		}
		id := suggestion.Entity.Track.ID
		if suggestion.Kind != "track" || seen[id] || !strings.Contains(strings.ToLower(suggestion.Label), strings.ToLower(title)) {
			continue
		}
		if _, err := strconv.ParseUint(id, 10, 64); err != nil {
			continue
		}
		seen[id] = true
		attempts++
		if item, ok := qishuiPublicTrack(client, id, title, artist, cookie); ok {
			tracks = append(tracks, item)
			if artist != "" && item.Quality == "full" {
				break
			}
		}
	}
	return tracks, nil
}

func qishuiGetJSON(client *http.Client, path string, params url.Values, cookie string, result any) error {
	request, err := http.NewRequest(http.MethodGet, "https://api.qishui.com"+path+"?"+params.Encode(), nil)
	if err != nil {
		return err
	}
	request.Header.Set("Accept", "application/json")
	request.Header.Set("User-Agent", "Mozilla/5.0")
	if cookie != "" {
		request.Header.Set("Cookie", cookie)
	}
	response, err := client.Do(request)
	if err != nil {
		return err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return fmt.Errorf("汽水查询 HTTP %d", response.StatusCode)
	}
	return json.NewDecoder(io.LimitReader(response.Body, 512<<10)).Decode(result)
}

func qishuiPublicTrack(client *http.Client, id, title, artist, cookie string) (track, bool) {
	type trackDetail struct {
		Status int `json:"status_code"`
		Track  struct {
			ID       string `json:"id"`
			Name     string `json:"name"`
			Duration int    `json:"duration"`
			Artists  []struct {
				Name string `json:"name"`
			} `json:"artists"`
		} `json:"track"`
		Player struct {
			Model string `json:"video_model"`
		} `json:"track_player"`
	}
	var detail trackDetail
	params := url.Values{"track_id": {id}, "device_platform": {"web"}}
	err := qishuiGetJSON(client, "/luna/h5/track_v2", params, cookie, &detail)
	if cookie != "" && (err != nil || detail.Status != 0 || detail.Player.Model == "") {
		// A stale session must not suppress the publicly playable catalogue.
		detail = trackDetail{}
		err = qishuiGetJSON(client, "/luna/h5/track_v2", params, "", &detail)
	}
	if err != nil || detail.Status != 0 || detail.Track.ID != id || detail.Track.Duration < 5000 {
		return track{}, false
	}
	var artists []string
	for _, entry := range detail.Track.Artists {
		if name := strings.TrimSpace(entry.Name); name != "" {
			artists = append(artists, name)
		}
	}
	owner := strings.Join(artists, " / ")
	if owner == "" || !qishuiSongMatches(model.Song{Name: detail.Track.Name, Artist: owner}, title, artist) {
		return track{}, false
	}
	var media struct {
		Duration float64 `json:"video_duration"`
		PlayAuth string  `json:"play_auth"`
		Spade    string  `json:"spade_a"`
		List     []struct {
			URL      string `json:"main_url"`
			PlayAuth string `json:"play_auth"`
			Spade    string `json:"spade_a"`
			Meta     struct {
				PlayAuth string `json:"play_auth"`
				Spade    string `json:"spade_a"`
			} `json:"video_meta"`
		} `json:"video_list"`
	}
	if err := json.Unmarshal([]byte(detail.Player.Model), &media); err != nil ||
		media.Duration < 5 || media.Duration > 900 || media.PlayAuth != "" || media.Spade != "" {
		return track{}, false
	}
	duration := int(media.Duration*1000 + 0.5)
	quality := "full"
	if duration+2000 < detail.Track.Duration {
		quality = "preview"
	}
	for _, entry := range media.List {
		address, err := url.Parse(entry.URL)
		if err == nil && address.Scheme == "https" && address.Host != "" && address.User == nil &&
			entry.PlayAuth == "" && entry.Spade == "" && entry.Meta.PlayAuth == "" && entry.Meta.Spade == "" {
			return track{URL: entry.URL, DurationMS: duration, Title: detail.Track.Name, Artist: owner, Quality: quality}, true
		}
	}
	return track{}, false
}

func qishuiSongMatches(song model.Song, title, artist string) bool {
	if !strings.EqualFold(strings.TrimSpace(song.Name), strings.TrimSpace(title)) {
		return false
	}
	if artist == "" {
		return true
	}
	for _, name := range strings.Split(song.Artist, " / ") {
		if strings.EqualFold(strings.TrimSpace(name), strings.TrimSpace(artist)) {
			return true
		}
	}
	return false
}
