// SPDX-License-Identifier: AGPL-3.0-only
package main

import (
	"errors"
	"net/http"
	"strings"
)

// Some SDK routes still use legacy HTTP URLs. Keep the account cookie and any
// account parameters on the provider's HTTPS endpoints, including redirects.
type accountTransport struct {
	base   http.RoundTripper
	domain string
}

func (t accountTransport) RoundTrip(request *http.Request) (*http.Response, error) {
	host := strings.ToLower(request.URL.Hostname())
	if host != t.domain && !strings.HasSuffix(host, "."+t.domain) {
		return nil, errors.New("music account request left the provider domain")
	}
	secure := request.Clone(request.Context())
	secure.URL.Scheme = "https"
	secure.Header.Del("X-Forwarded-For")
	secure.Header.Del("X-Real-IP")
	return t.base.RoundTrip(secure)
}
