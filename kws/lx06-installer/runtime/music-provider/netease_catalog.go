// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/model"
	"github.com/guohuiyuan/music-lib/netease"
)

// The web catalogue is public. Fetch playback rights separately through the
// client's authenticated media endpoint with the user's local account.
func neteaseWebSongs(title, artist string) ([]model.Song, error) {
	params := url.Values{"s": {strings.TrimSpace(artist + " " + title)}, "type": {"1"}, "limit": {"8"}}
	request, err := http.NewRequest(http.MethodGet, "https://music.163.com/api/search/get/web?"+params.Encode(), nil)
	if err != nil {
		return nil, err
	}
	request.Header.Set("Accept", "application/json")
	request.Header.Set("User-Agent", "Mozilla/5.0")
	client := &http.Client{Timeout: 1600 * time.Millisecond}
	response, err := client.Do(request)
	if err != nil {
		return nil, err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return nil, errors.New("netease web catalogue unavailable")
	}
	var payload struct {
		Code   int `json:"code"`
		Result struct {
			Songs []struct {
				ID       int64  `json:"id"`
				Name     string `json:"name"`
				Duration int    `json:"duration"`
				Artists  []struct {
					Name string `json:"name"`
				} `json:"artists"`
			} `json:"songs"`
		} `json:"result"`
	}
	if err := json.NewDecoder(io.LimitReader(response.Body, 128<<10)).Decode(&payload); err != nil {
		return nil, err
	}
	if payload.Code != 200 {
		return nil, errors.New("netease web catalogue rejected request")
	}
	var songs []model.Song
	for _, item := range payload.Result.Songs {
		if item.ID <= 0 || item.Duration < 5000 {
			continue
		}
		var names []string
		for _, entry := range item.Artists {
			names = append(names, entry.Name)
		}
		songs = append(songs, model.Song{
			Source: "netease", ID: strconv.FormatInt(item.ID, 10), Name: item.Name,
			Artist: strings.Join(names, ", "), Duration: (item.Duration + 500) / 1000,
		})
	}
	return songs, nil
}

type neteaseMedia struct {
	URL   string `json:"url"`
	Code  int    `json:"code"`
	Time  int    `json:"time"`
	Trial *struct {
		Start int `json:"start"`
		End   int `json:"end"`
	} `json:"freeTrialInfo"`
}

func neteaseAuthorizedTrack(cookie string, song model.Song) (track, bool) {
	id, err := strconv.ParseInt(song.ID, 10, 64)
	if err != nil || id <= 0 {
		return track{}, false
	}
	payload, _ := json.Marshal(struct {
		IDs   []int64 `json:"ids"`
		Level string  `json:"level"`
		Type  string  `json:"encodeType"`
	}{[]int64{id}, "standard", "mp3"})
	form := url.Values{"params": {netease.EncryptEApi(netease.DownloadEAPI, string(payload))}}
	request, err := http.NewRequest(http.MethodPost, netease.DownloadEAPI, strings.NewReader(form.Encode()))
	if err != nil {
		return track{}, false
	}
	request.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	request.Header.Set("User-Agent", "Mozilla/5.0")
	request.Header.Set("Referer", "https://music.163.com/")
	request.Header.Set("Cookie", cookie)
	client := &http.Client{Timeout: 2100 * time.Millisecond}
	response, err := client.Do(request)
	if err != nil {
		return track{}, false
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return track{}, false
	}
	var playback struct {
		Code int            `json:"code"`
		Data []neteaseMedia `json:"data"`
	}
	if err := json.NewDecoder(io.LimitReader(response.Body, 64<<10)).Decode(&playback); err != nil ||
		playback.Code != 200 || len(playback.Data) != 1 {
		return track{}, false
	}
	return neteaseTrackFromMedia(song, playback.Data[0])
}

func neteaseTrackFromMedia(song model.Song, media neteaseMedia) (track, bool) {
	if media.Code != 200 || media.URL == "" {
		return track{}, false
	}
	result := track{URL: media.URL, Title: song.Name, Artist: song.Artist, DurationMS: song.Duration * 1000, Quality: "full"}
	if media.Time >= 5000 {
		result.DurationMS = media.Time
	}
	if media.Trial != nil {
		result.Quality = "preview"
		if media.Trial.Start >= 0 && media.Trial.End <= 900 && media.Trial.End-media.Trial.Start >= 5 {
			result.DurationMS = (media.Trial.End - media.Trial.Start) * 1000
		} else if media.Time < 5000 || media.Time+2500 >= song.Duration*1000 {
			return track{}, false
		}
	} else if result.DurationMS+2500 < song.Duration*1000 {
		result.Quality = "preview"
	}
	return result, true
}
