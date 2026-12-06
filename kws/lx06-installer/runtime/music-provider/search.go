// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"encoding/json"
	"net/url"
	"strings"
	"time"

	"github.com/guohuiyuan/music-lib/kugou"
	"github.com/guohuiyuan/music-lib/model"
	"github.com/guohuiyuan/music-lib/netease"
	"github.com/guohuiyuan/music-lib/soda"
)

type catalog interface {
	Search(string) ([]model.Song, error)
	GetHotSongs(int) ([]model.Song, error)
	SearchAlbum(string) ([]model.Playlist, error)
	GetAlbumSongs(string) ([]model.Song, error)
	SearchPlaylist(string) ([]model.Playlist, error)
	GetPlaylistSongs(string) ([]model.Song, error)
}

type track struct {
	URL        string `json:"url"`
	DurationMS int    `json:"duration_ms"`
	Title      string `json:"title"`
	Artist     string `json:"artist"`
	Quality    string `json:"quality"`
}

func candidates(c catalog, scope, query, artist string) ([]model.Song, error) {
	var lists []model.Playlist
	var err error
	switch scope {
	case "song":
		return c.Search(strings.Join(strings.SplitN(query, "的", 2), " "))
	case "search":
		return c.Search(query)
	case "artist":
		return c.Search(artist)
	case "random":
		return c.GetHotSongs(8)
	case "album":
		query = strings.TrimSpace(strings.Replace(query, "的专辑", " ", 1))
		lists, err = c.SearchAlbum(query)
	case "chart", "theme":
		lists, err = c.SearchPlaylist(query)
	default:
		return nil, nil
	}
	if err != nil || len(lists) == 0 || lists[0].ID == "" {
		return nil, err
	}
	if scope == "album" {
		if lists[0].Name == "" || !strings.Contains(query, lists[0].Name) {
			return nil, nil
		}
		return c.GetAlbumSongs(lists[0].ID)
	}
	return c.GetPlaylistSongs(lists[0].ID)
}

func search(name, scope, query, artist string, output *json.Encoder) int {
	cookie := loadAccount(name)
	if cookie == "" && name != "qishui" {
		return 0
	}
	var c catalog
	var download func(*model.Song) (string, error)
	var qishui *soda.Soda
	switch name {
	case "qishui":
		qishui = soda.New(cookie)
		c = qishui
	case "netease":
		c = netease.New(cookie)
	case "kugou":
		client := kugou.New(cookie)
		c = client
		download = func(song *model.Song) (string, error) {
			link, err := client.GetDownloadURLWithQuality(song, "standard")
			if err == nil && link != "" {
				return link, nil
			}
			return client.GetDownloadURL(song)
		}
		if scope == "song" || scope == "search" {
			c = kugou.New("")
		}
	default:
		return 2
	}
	title := query
	if _, specific, found := strings.Cut(query, "的"); scope == "song" && found {
		title = specific
	}
	qishuiExact := qishui != nil && (scope == "song" || scope == "search")
	if qishuiExact && !qishui.CanFetchSignedStream() {
		return emitQishuiTracks(output, title, artist, cookie)
	}
	var songs []model.Song
	var err error
	if name == "netease" && (scope == "song" || scope == "search") {
		songs, err = neteaseWebSongs(title, artist)
	} else {
		songs, err = candidates(c, scope, query, artist)
	}
	if err != nil {
		if qishuiExact {
			return emitQishuiTracks(output, title, artist, cookie)
		}
		return 1
	}
	deadline := time.Now().Add(1800 * time.Millisecond)
	probes, emitted := 0, 0
	for _, s := range songs {
		if time.Now().After(deadline) || probes >= 3 {
			break
		}
		if s.Name == "" || s.Artist == "" || (artist != "" && !strings.Contains(s.Artist, artist)) {
			continue
		}
		if scope == "song" || scope == "search" {
			if !strings.EqualFold(strings.TrimSpace(s.Name), strings.TrimSpace(title)) {
				continue
			}
		}
		probes++
		row := track{Title: s.Name, Artist: s.Artist, DurationMS: s.Duration * 1000, Quality: "full"}
		if qishui != nil {
			// The platform's default selection also returns authorized previews.
			info, err := qishui.GetDownloadInfo(&s)
			if err != nil || info == nil || info.PlayAuth != "" {
				continue
			}
			row.URL = info.URL
			if info.Preview {
				row.Quality = "preview"
				row.DurationMS = int(info.Duration * 1000)
			}
		} else if name == "netease" {
			var ok bool
			row, ok = neteaseAuthorizedTrack(cookie, s)
			if !ok {
				continue
			}
		} else {
			row.URL, _ = download(&s)
		}
		address, err := url.Parse(row.URL)
		if err != nil || (address.Scheme != "https" && address.Scheme != "http") ||
			address.Host == "" || address.User != nil || row.DurationMS < 5000 || row.DurationMS > 900000 {
			continue
		}
		if output.Encode(row) != nil {
			return 1
		}
		emitted++
	}
	if qishuiExact && emitted == 0 {
		return emitQishuiTracks(output, title, artist, cookie)
	}
	return 0
}

func emitQishuiTracks(output *json.Encoder, title, artist, cookie string) int {
	tracks, err := qishuiSuggestedTracks(title, artist, cookie)
	if err != nil {
		return 1
	}
	for _, item := range tracks {
		if output.Encode(item) != nil {
			return 1
		}
	}
	return 0
}
