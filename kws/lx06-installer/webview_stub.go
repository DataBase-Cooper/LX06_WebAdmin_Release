//go:build !windows

package main

import "errors"

func openInDefaultBrowser(string) error { return errors.New("Windows required") }

func runWebView(a *App) error {
	// Non-Windows build fallback: serve the API headless.
	return serveLocal(a, "127.0.0.1:0")
}

func protectBinding([]byte, string, bool) ([]byte, error) { return nil, errors.New("Windows required") }
