package session

import (
	"testing"

	"github.com/omarchy-QOL/syncshell/core/internal/syncthing"
)

// A switched-off device is nothing to repair, although Syncthing lists every
// file that only it has among the errors.
func TestFolderProblemIsWhatTheUserHasToLookAt(t *testing.T) {
	gone := syncthing.FolderError{Path: "a", Error: "syncing: no connected device has the required version of this file"}
	cut := syncthing.FolderError{Path: "b", Error: "syncing: finishing: pull: connection closed"}
	denied := syncthing.FolderError{Path: "z", Error: "syncing: open z: permission denied"}
	for _, test := range []struct {
		name    string
		status  syncthing.FolderStatus
		errors  []syncthing.FolderError
		problem bool
		sync    string
	}{
		{"nothing wrong", syncthing.FolderStatus{State: "idle"}, nil, false, ""},
		{"device went away", syncthing.FolderStatus{State: "idle", PullErrors: 1, NeedTotalItems: 1}, []syncthing.FolderError{cut}, false, "waiting"},
		{"device still away", syncthing.FolderStatus{State: "idle", PullErrors: 1, NeedTotalItems: 1}, []syncthing.FolderError{gone}, false, "waiting"},
		{"one file failed as well", syncthing.FolderStatus{State: "idle", PullErrors: 2, NeedTotalItems: 2}, []syncthing.FolderError{gone, denied}, true, "waiting"},
		{"number before the texts", syncthing.FolderStatus{State: "idle", PullErrors: 1, NeedTotalItems: 1}, nil, false, "waiting"},
		{"own file unreadable", syncthing.FolderStatus{State: "idle", PullErrors: 1}, nil, true, ""},
		{"folder stopped", syncthing.FolderStatus{State: "error"}, nil, true, ""},
		{"folder stopped with a reason", syncthing.FolderStatus{State: "idle", Error: "folder marker missing"}, nil, true, ""},
	} {
		t.Run(test.name, func(t *testing.T) {
			folder, _ := normalizeFolder(syncthing.Folder{ID: "f", Type: "sendreceive"}, test.status, syncthing.FolderErrors{Errors: test.errors})
			if folder.Status.Problem != test.problem || folder.Status.OutOfSync != test.sync {
				t.Fatalf("problem = %t, out of sync = %q, want %t and %q", folder.Status.Problem, folder.Status.OutOfSync, test.problem, test.sync)
			}
			if test.name == "one file failed as well" && folder.Status.Errors[0].Path != "z" {
				t.Fatalf("the failed file is not first: %v", folder.Status.Errors)
			}
		})
	}
}

func TestLimitedErrorsNeverHideAFailedFile(t *testing.T) {
	wire := make([]syncthing.FolderError, 0, maxFolderErrors+6)
	for range maxFolderErrors + 5 {
		wire = append(wire, syncthing.FolderError{Path: "a", Error: "no connected device has the required version of this file"})
	}
	wire = append(wire, syncthing.FolderError{Path: "z", Error: "permission denied"})
	folder, _ := normalizeFolder(syncthing.Folder{ID: "f"}, syncthing.FolderStatus{State: "idle", PullErrors: len(wire), NeedTotalItems: len(wire)}, syncthing.FolderErrors{Errors: wire})
	if !folder.Status.Problem || folder.Status.Errors[0].Path != "z" {
		t.Fatalf("problem = %t, first = %v", folder.Status.Problem, folder.Status.Errors[0])
	}
}
