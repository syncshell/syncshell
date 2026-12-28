package session

import (
	"errors"
	"slices"
	"sort"
	"strings"

	"github.com/omarchy-QOL/syncshell/core/internal/syncthing"
)

func normalizeDevices(
	wire []syncthing.Device,
	connections syncthing.Connections,
) []Device {
	limit := min(len(wire), maxDevices)
	result := make([]Device, 0, limit)
	for _, device := range wire[:limit] {
		connection := connections.Connections[device.DeviceID]
		address := connection.Address
		if address == "" {
			address = preferredDeviceAddress(device.Addresses)
		}
		result = append(result, Device{ID: boundedIdentifier(device.DeviceID),
			Name:      boundedLabel(device.Name),
			Address:   boundedLabel(address),
			Paused:    device.Paused,
			Untrusted: device.Untrusted,
			Connected: connection.Connected})
	}
	sort.Slice(result, func(i, j int) bool { return result[i].ID < result[j].ID })
	return result
}

func preferredDeviceAddress(addresses []string) string {
	for _, address := range addresses {
		if strings.TrimSpace(address) != "" {
			return address
		}
	}
	return ""
}

func normalizedCounts(devices []Device, folders []Folder, localDeviceID string) Counts {
	counts := Counts{Folders: len(folders), Devices: len(devices)}
	for _, device := range devices {
		if device.ID == localDeviceID {
			counts.Devices--
			continue
		}
		if device.Connected {
			counts.ConnectedDevices++
		}
	}
	for _, folder := range folders {
		if folder.Status.Problem {
			counts.FolderProblems++
		}
		switch {
		case folderSyncing(folder.Status.State):
			counts.SyncingFolders++
		case folder.Status.OutOfSync == "waiting":
			counts.WaitingFolders++
		case folder.Status.OutOfSync != "":
			counts.OutOfSyncFolders++
		}
	}
	return counts
}

// folderSyncing reports a folder that is pulling or queued to pull, which
// ends without the user.
func folderSyncing(state string) bool {
	return state == "syncing" || state == "sync-preparing" || state == "sync-waiting"
}

// judge derives what the shells show from what Syncthing reports.
func (f *Folder) judge() {
	f.Status.OutOfSync = outOfSync(f.Type, f.Paused, f.Status)
	f.Status.Problem = hasProblem(f.Status)
}

func hasProblem(status FolderStatus) bool {
	if status.State == "error" || status.Error != "" {
		return true
	}
	if len(status.Errors) > 0 {
		return !waitsForDevice(status.Errors[0].Error)
	}
	// The texts come after the number. Until then only a folder that lacks
	// nothing has failed for sure, at reading its own files.
	return status.PullErrors > 0 && status.NeedTotalItems == 0
}

// waitsForDevice tells a file that no connected device can send from one that
// failed. Syncthing lists both, and only the text says which it is.
func waitsForDevice(text string) bool {
	return slices.ContainsFunc([]string{
		"no connected device has the required version of this file",
		"peers who had this file went away",
		"no connection to device",
		// Until the next try, right after the device went away.
		"connection closed",
		"read timeout",
	}, func(part string) bool { return strings.Contains(text, part) })
}

// outOfSync names why an idle folder still differs from the cluster. Needed
// items alone do not mean a folder is syncing: a send-only folder never pulls
// them, and other folders cannot while no device offers them.
func outOfSync(folderType string, paused bool, status FolderStatus) string {
	switch {
	case paused || status.State != "idle":
		return ""
	case folderType == "sendonly" && status.NeedTotalItems > 0:
		return "override"
	case folderType == "receiveonly" && status.ReceiveOnlyTotalItems > 0:
		return "revert"
	case status.NeedTotalItems > 0:
		return "waiting"
	}
	return ""
}

func normalizeFolder(
	folder syncthing.Folder,
	status syncthing.FolderStatus,
	errorsResponse syncthing.FolderErrors,
) (Folder, int) {
	devices := make([]FolderDevice, 0, min(len(folder.Devices), maxFolderDevices))
	for _, device := range folder.Devices[:min(len(folder.Devices), maxFolderDevices)] {
		devices = append(devices, FolderDevice{ID: boundedIdentifier(device.DeviceID), RemoteState: "unknown"})
	}
	sort.Slice(devices, func(i, j int) bool { return devices[i].ID < devices[j].ID })
	normalized := Folder{
		ID: boundedIdentifier(folder.ID), Label: boundedLabel(folder.Label),
		Path: boundedPath(folder.Path), Type: boundedIdentifier(folder.Type),
		Paused:     folder.Paused,
		MarkerName: boundedIdentifier(folder.MarkerName), Devices: devices,
		Status: normalizeFolderStatus(status, normalizeFolderErrors(errorsResponse.Errors)),
	}
	normalized.judge()
	return normalized, max(0, max(status.PullErrors, len(errorsResponse.Errors))-maxFolderErrors)
}

func normalizeFolderStatus(status syncthing.FolderStatus, errors []FolderError) FolderStatus {
	return FolderStatus{State: boundedLabel(status.State), Error: boundedError(status.Error),
		PullErrors: status.PullErrors, NeedTotalItems: status.NeedTotalItems,
		NeedBytes: status.NeedBytes, GlobalFiles: status.GlobalFiles,
		GlobalBytes: status.GlobalBytes, Errors: errors,
		ReceiveOnlyTotalItems: status.ReceiveOnlyTotalItems}
}

func normalizeFolderErrors(wire []syncthing.FolderError) []FolderError {
	current := append([]syncthing.FolderError(nil), wire...)
	// Failed files first, so that the limit cannot hide them behind waiting ones.
	sort.Slice(current, func(i, j int) bool {
		if a, b := waitsForDevice(current[i].Error), waitsForDevice(current[j].Error); a != b {
			return b
		}
		if current[i].Path == current[j].Path {
			return current[i].Error < current[j].Error
		}
		return current[i].Path < current[j].Path
	})
	result := make([]FolderError, 0, min(len(current), maxFolderErrors))
	for _, folderError := range current[:min(len(current), maxFolderErrors)] {
		result = append(result, FolderError{Path: boundedLabel(folderError.Path),
			Error: boundedError(folderError.Error)})
	}
	return result
}

func normalizePendingFolders(pending syncthing.PendingFolders) map[string]PendingFolder {
	result := make(map[string]PendingFolder, min(len(pending), maxPendingFolders))
	folderIDs := sortedPendingFolderIDs(pending)
	for _, folderID := range folderIDs[:min(len(folderIDs), maxPendingFolders)] {
		folder := pending[folderID]
		offers := make(map[string]FolderOffer, min(len(folder.OfferedBy), maxPendingOffers))
		deviceIDs := make([]string, 0, len(folder.OfferedBy))
		for deviceID := range folder.OfferedBy {
			deviceIDs = append(deviceIDs, deviceID)
		}
		sort.Strings(deviceIDs)
		for _, deviceID := range deviceIDs[:min(len(deviceIDs), maxPendingOffers)] {
			offer := folder.OfferedBy[deviceID]
			offers[boundedIdentifier(deviceID)] = FolderOffer{Label: boundedLabel(offer.Label),
				ReceiveEncrypted: offer.ReceiveEncrypted, RemoteEncrypted: offer.RemoteEncrypted}
		}
		result[boundedIdentifier(folderID)] = PendingFolder{OfferedBy: offers}
	}
	return result
}

func normalizePendingDevices(pending syncthing.PendingDevices) []PendingDevice {
	ids := make([]string, 0, len(pending))
	for id := range pending {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	result := make([]PendingDevice, 0, min(len(ids), maxPendingDevices))
	for _, id := range ids[:min(len(ids), maxPendingDevices)] {
		device := pending[id]
		result = append(result, PendingDevice{ID: boundedIdentifier(id),
			Name: boundedLabel(device.Name), Address: boundedLabel(device.Address)})
	}
	return result
}

func normalizeNearbyDevices(
	discovery syncthing.DiscoveryCache,
	configured []syncthing.Device,
	localID string,
) []NearbyDevice {
	ids := nearbyDeviceIDs(discovery, configured, localID)
	result := make([]NearbyDevice, 0, min(len(ids), maxNearbyDevices))
	for _, id := range ids[:min(len(ids), maxNearbyDevices)] {
		addresses := discovery[id].Addresses
		bounded := make([]string, 0, min(len(addresses), maxDeviceAddresses))
		for _, address := range addresses[:min(len(addresses), maxDeviceAddresses)] {
			bounded = append(bounded, boundedLabel(address))
		}
		result = append(result, NearbyDevice{ID: boundedIdentifier(id), Addresses: bounded})
	}
	return result
}

func nearbyDeviceIDs(
	discovery syncthing.DiscoveryCache,
	configured []syncthing.Device,
	localID string,
) []string {
	ignored := make(map[string]struct{}, len(configured)+1)
	ignored[localID] = struct{}{}
	for _, device := range configured {
		ignored[device.DeviceID] = struct{}{}
	}
	ids := make([]string, 0, len(discovery))
	for id := range discovery {
		if _, exists := ignored[id]; !exists {
			ids = append(ids, id)
		}
	}
	sort.Strings(ids)
	return ids
}

func collectionTruncation(
	devices []syncthing.Device,
	folders []syncthing.Folder,
	pending syncthing.PendingFolders,
) Truncation {
	truncation := Truncation{
		Devices:        max(0, len(devices)-maxDevices),
		Folders:        max(0, len(folders)-maxFolders),
		PendingFolders: max(0, len(pending)-maxPendingFolders),
	}
	for _, folder := range folders[:min(len(folders), maxFolders)] {
		truncation.FolderDevices += max(0, len(folder.Devices)-maxFolderDevices)
	}
	folderIDs := sortedPendingFolderIDs(pending)
	for _, folderID := range folderIDs[:min(len(folderIDs), maxPendingFolders)] {
		truncation.PendingOffers += max(0,
			len(pending[folderID].OfferedBy)-maxPendingOffers)
	}
	return truncation
}

func sortedPendingFolderIDs(pending syncthing.PendingFolders) []string {
	result := make([]string, 0, len(pending))
	for folderID := range pending {
		result = append(result, folderID)
	}
	sort.Strings(result)
	return result
}

func webURL(endpoint string) string {
	if strings.HasPrefix(endpoint, "http://") || strings.HasPrefix(endpoint, "https://") {
		return endpoint
	}
	return ""
}

func publicError(err error) *Error {
	var target *syncthing.Error
	if errors.As(err, &target) {
		return &Error{Code: string(target.Code), Message: boundedError(target.Error())}
	}
	return &Error{Code: "internal", Message: "Syncshell core request failed"}
}

func rejected(code, message string) ActionResult {
	return ActionResult{Error: &Error{Code: code, Message: message}}
}

func boundedIdentifier(value string) string { return boundedTo(value, maxIdentifier) }

func boundedLabel(value string) string { return boundedTo(value, maxLabel) }

func boundedError(value string) string { return boundedTo(value, maxErrorText) }

func boundedPath(value string) string { return boundedTo(value, maxPublicString) }

func boundedTo(value string, maximum int) string {
	value = strings.TrimSpace(value)
	if len(value) <= maximum {
		return value
	}
	return value[:maximum]
}

func clonePublished(source PublishedSnapshot) PublishedSnapshot {
	copy := source
	if source.State.Connection.Error != nil {
		errorCopy := *source.State.Connection.Error
		copy.State.Connection.Error = &errorCopy
	}
	copy.State.Devices = append([]Device(nil), source.State.Devices...)
	copy.State.Folders = append([]Folder(nil), source.State.Folders...)
	for index := range copy.State.Folders {
		copy.State.Folders[index].Devices = append([]FolderDevice(nil), source.State.Folders[index].Devices...)
		copy.State.Folders[index].Status.Errors = append([]FolderError(nil),
			source.State.Folders[index].Status.Errors...)
	}
	copy.State.PendingFolders = make(map[string]PendingFolder, len(source.State.PendingFolders))
	for folderID, folder := range source.State.PendingFolders {
		offers := make(map[string]FolderOffer, len(folder.OfferedBy))
		for deviceID, offer := range folder.OfferedBy {
			offers[deviceID] = offer
		}
		copy.State.PendingFolders[folderID] = PendingFolder{OfferedBy: offers}
	}
	copy.State.PendingDevices = append([]PendingDevice(nil), source.State.PendingDevices...)
	copy.State.NearbyDevices = append([]NearbyDevice(nil), source.State.NearbyDevices...)
	for index := range copy.State.NearbyDevices {
		copy.State.NearbyDevices[index].Addresses = append([]string(nil),
			source.State.NearbyDevices[index].Addresses...)
	}
	copy.State.Activity.Files = append([]Activity(nil), source.State.Activity.Files...)
	if source.State.Activity.Current != nil {
		current := *source.State.Activity.Current
		copy.State.Activity.Current = &current
	}
	return copy
}
