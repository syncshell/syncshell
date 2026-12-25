package session

import (
	"context"
	"os"
	"path/filepath"
	"testing"

	"github.com/omarchy-QOL/syncshell/core/internal/syncthing"
)

// An install after the session started must show on the next hydrate, as the
// panel's "install, then refresh" advice promises.
func TestInstallationFollowsPath(t *testing.T) {
	dir := t.TempDir()
	t.Setenv("PATH", dir)
	if got := installation(syncthing.FindExecutable("")); got.Available {
		t.Fatalf("installation available before install: %+v", got)
	}
	binary := filepath.Join(dir, "syncthing")
	if err := os.WriteFile(binary, []byte("#!/bin/sh\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	got := installation(syncthing.FindExecutable(""))
	if !got.Available || got.ExecutablePath != binary {
		t.Fatalf("installation after install = %+v, want %s", got, binary)
	}
}

// The panels hide the service switch without an installation, so its return
// must not wait for the next full refresh.
func TestTheLifecycleProbeFindsAnInstallation(t *testing.T) {
	coreSession, unit := startingSession(t, closedAddress(t), "")
	startingUnit{"inactive", "dead", 0, 0}.write(t, unit)
	directory := t.TempDir()
	t.Setenv("PATH", directory+":/usr/bin:/bin")
	coreSession.syncthingBinary = filepath.Join(directory, "syncthing")
	coreSession.Refresh(context.Background())
	if coreSession.Current().State.Installation.Available {
		t.Fatal("installed before it was")
	}
	if err := os.WriteFile(coreSession.syncthingBinary, []byte("#!/bin/sh\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	before := coreSession.Current().Revision
	published := coreSession.refreshLifecycle(context.Background())
	if !published.State.Installation.Available || published.Revision == before {
		t.Fatalf("not found by the probe: %+v", published.State.Installation)
	}
}
