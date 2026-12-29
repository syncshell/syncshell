package session

import (
	"context"
	"fmt"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"golang.org/x/sys/unix"

	"github.com/omarchy-QOL/syncshell/core/internal/syncthing"
	"github.com/omarchy-QOL/syncshell/core/internal/systemduser"
)

type startingUnit struct {
	active, sub string
	restarts    int
	age         time.Duration
}

func (u startingUnit) write(t *testing.T, path string) {
	t.Helper()
	var now unix.Timespec
	if err := unix.ClockGettime(unix.CLOCK_MONOTONIC, &now); err != nil {
		t.Fatal(err)
	}
	writeState(t, path, fmt.Sprintf("ActiveState=%s\nSubState=%s\nNRestarts=%d\nInactiveExitTimestampMonotonic=%d",
		u.active, u.sub, u.restarts, (time.Duration(now.Nano())-u.age)/time.Microsecond))
}

// startingSession watches an address whose service state is read from a file.
func startingSession(t *testing.T, address, device string) (*Session, string) {
	t.Helper()
	directory := t.TempDir()
	configPath, unit := filepath.Join(directory, "config.xml"), filepath.Join(directory, "unit")
	config := fmt.Sprintf(`<configuration><gui tls="false"><address>%s</address><apikey>%s</apikey></gui></configuration>`,
		address, sessionTestKey)
	command := filepath.Join(directory, "systemctl")
	script := fmt.Sprintf(`#!/bin/bash
printf '%%s\n' LoadState=loaded UnitFileState=enabled FragmentPath=/syncthing.service \
  'ExecStart=/usr/bin/syncthing serve --home=%s' Environment= "$(<%q)"
`, directory, unit)
	for path, content := range map[string]string{configPath: config, command: script} {
		if err := os.WriteFile(path, []byte(content), 0o700); err != nil {
			t.Fatal(err)
		}
	}
	coreSession, err := New(context.Background(), Config{
		Discovery: syncthing.DiscoveryOptions{ConfigPath: configPath, ExpectedDeviceID: device},
		Lifecycle: systemduser.Binding{Authorized: true, Unit: "syncthing.service",
			ConfigPath: configPath},
		SystemdCommand: command,
	})
	if err != nil {
		t.Fatal(err)
	}
	return coreSession, unit
}

// closedAddress refuses connections, as Syncthing does until its API is up.
func closedAddress(t *testing.T) string {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	return listener.Addr().String()
}

func TestAFreshStartIsNotAConnectionError(t *testing.T) {
	for _, test := range []struct {
		name  string
		unit  startingUnit
		phase string
		code  string
	}{
		{"just started", startingUnit{"active", "running", 0, 2 * time.Second}, "starting", ""},
		{"started too long ago", startingUnit{"active", "running", 0, 31 * time.Second}, "error", "connection"},
		{"brought back after a crash", startingUnit{"active", "running", 1, time.Second}, "error", "connection"},
		{"crashed, restart is due", startingUnit{"activating", "auto-restart", 0, time.Second}, "error", "connection"},
		{"crashed for good", startingUnit{"failed", "failed", 0, time.Second}, "error", "connection"},
	} {
		t.Run(test.name, func(t *testing.T) {
			coreSession, unit := startingSession(t, closedAddress(t), "")
			test.unit.write(t, unit)
			published, err := coreSession.Refresh(context.Background())
			connection := published.State.Connection
			code := ""
			if connection.Error != nil {
				code = connection.Error.Code
			}
			if err == nil || connection.Online || connection.Phase != test.phase || code != test.code {
				t.Fatalf("phase %q, code %q, err %v", connection.Phase, code, err)
			}
		})
	}
}

func TestAFreshStartHidesNoOtherFailure(t *testing.T) {
	for name, test := range map[string]struct {
		status       int
		device, code string
	}{
		"wrong key":    {http.StatusForbidden, "", "unauthorized"},
		"wrong device": {http.StatusOK, "OTHER", "identity"},
	} {
		t.Run(name, func(t *testing.T) {
			server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
				if request.URL.Path == "/rest/noauth/health" {
					writeSessionJSON(writer, `{"status":"OK"}`)
					return
				}
				writer.WriteHeader(test.status)
				fmt.Fprint(writer, `{"myID":"LOCAL"}`)
			}))
			defer server.Close()
			coreSession, unit := startingSession(t, strings.TrimPrefix(server.URL, "http://"), test.device)
			startingUnit{"active", "running", 0, time.Second}.write(t, unit)
			published, _ := coreSession.Refresh(context.Background())
			connection := published.State.Connection
			if connection.Phase != "error" || connection.Error == nil || connection.Error.Code != test.code {
				t.Fatalf("connection: %#v %v", connection, connection.Error)
			}
		})
	}
}

func waitForPhase(t *testing.T, updates <-chan PublishedSnapshot, phase string) {
	t.Helper()
	seen, deadline := "", time.After(5*time.Second)
	for {
		select {
		case published := <-updates:
			seen = published.State.Connection.Phase
			if seen == phase {
				return
			}
		case <-deadline:
			t.Fatalf("phase %q never came, last was %q", phase, seen)
		}
	}
}

func TestStartingEndsByItself(t *testing.T) {
	fresh := startingUnit{"active", "running", 0, 0}
	t.Run("when Syncthing answers", func(t *testing.T) {
		address := closedAddress(t)
		coreSession, unit := startingSession(t, address, "")
		fresh.write(t, unit)
		ctx, cancel := context.WithCancel(context.Background())
		defer cancel()
		updates := coreSession.Updates(ctx)
		waitForPhase(t, updates, "starting")
		active := filepath.Join(t.TempDir(), "active")
		writeState(t, active, "active")
		listener, err := net.Listen("tcp", address)
		if err != nil {
			t.Fatal(err)
		}
		server := httptest.NewUnstartedServer(lifecycleAPI{activeFile: active})
		server.Listener.Close()
		server.Listener = listener
		server.Start()
		defer server.Close()
		waitForPhase(t, updates, "ready")
	})
	t.Run("when the time is up", func(t *testing.T) {
		coreSession, unit := startingSession(t, closedAddress(t), "")
		coreSession.startWindow = 1500 * time.Millisecond
		fresh.write(t, unit)
		ctx, cancel := context.WithCancel(context.Background())
		defer cancel()
		updates := coreSession.Updates(ctx)
		waitForPhase(t, updates, "starting")
		waitForPhase(t, updates, "error")
	})
	t.Run("when Syncthing crashes", func(t *testing.T) {
		coreSession, unit := startingSession(t, closedAddress(t), "")
		fresh.write(t, unit)
		ctx, cancel := context.WithCancel(context.Background())
		defer cancel()
		updates := coreSession.Updates(ctx)
		waitForPhase(t, updates, "starting")
		startingUnit{"activating", "auto-restart", 0, 0}.write(t, unit)
		waitForPhase(t, updates, "error")
	})
}

func TestAServiceStartedElsewhereIsStartingToo(t *testing.T) {
	coreSession, unit := startingSession(t, closedAddress(t), "")
	startingUnit{"inactive", "dead", 0, 0}.write(t, unit)
	coreSession.Refresh(context.Background())
	startingUnit{"active", "running", 0, 0}.write(t, unit)
	connection := coreSession.refreshLifecycle(context.Background()).State.Connection
	if connection.Phase != "starting" || connection.Error != nil {
		t.Fatalf("connection: %#v", connection)
	}
}
