// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"bufio"
	"bytes"
	"errors"
	"io"
	"net/http"
	"os/exec"
)

// Use LX06's native TLS stack for the anonymous requests on its small CPU.
type miguCurlTransport string

func (curl miguCurlTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	const maxBody = 384 << 10
	const maxResponse = maxBody + (16 << 10)
	if req.URL.Scheme != "https" || req.URL.User != nil || req.Method != http.MethodGet {
		return nil, errors.New("invalid Migu public request")
	}
	switch req.URL.Host {
	case "app.u.nf.migu.cn", "app.pd.nf.migu.cn", "freetyst.nf.migu.cn":
	default:
		return nil, errors.New("Migu public request left its provider")
	}
	args := []string{"-q", "--silent", "--raw", "--include", "--http1.1", "--proto", "=https",
		"--connect-timeout", "2", "--max-time", "3", "--max-filesize", "393216"}
	for _, header := range []string{"Accept", "User-Agent", "Referer", "Range"} {
		if value := req.Header.Get(header); value != "" {
			args = append(args, "--header", header+": "+value)
		}
	}
	args = append(args, "--url", req.URL.String())
	cmd := exec.CommandContext(req.Context(), string(curl), args...)
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	raw, readErr := io.ReadAll(io.LimitReader(stdout, maxResponse+1))
	if readErr != nil || len(raw) > maxResponse {
		_ = cmd.Process.Kill()
	}
	if err := cmd.Wait(); err != nil {
		return nil, err
	}
	if readErr != nil || len(raw) > maxResponse {
		return nil, errors.New("invalid Migu public response size")
	}
	return http.ReadResponse(bufio.NewReader(bytes.NewReader(raw)), req)
}
