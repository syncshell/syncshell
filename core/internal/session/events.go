package session

import (
	"context"
	"sync"
	"time"

	"github.com/omarchy-QOL/syncshell/core/internal/syncthing"
)

const (
	loopTick                = time.Second
	deviceTelemetryInterval = 10 * time.Second
	startPoll               = time.Second
	goneRetries             = 4
)

var eventTypes = []string{
	"ConfigSaved", "ClusterConfigReceived", "FolderCompletion",
	"DeviceConnected", "DeviceDisconnected", "DevicePaused",
	"DeviceResumed", "DownloadProgress",
	"FolderErrors", "FolderPaused", "FolderResumed",
	"FolderSummary", "ItemFinished", "ItemStarted", "LocalIndexUpdated",
	"PendingDevicesChanged", "PendingFoldersChanged", "DeviceDiscovered",
	"RemoteDownloadProgress", "StateChanged",
	"StartupComplete",
}

type eventAnswer struct {
	events []syncthing.Event
	err    error
}

// pollEvents waits for Syncthing in the background: the loop keeps its own
// deadlines, however long one request may take.
func (s *Session) pollEvents(
	ctx context.Context, since int64, limit, seconds int,
) <-chan eventAnswer {
	answer := make(chan eventAnswer, 1)
	go func() {
		events, err := s.client.Events(ctx, since, limit, seconds, eventTypes)
		answer <- eventAnswer{events, err}
	}()
	return answer
}

// Updates starts the one Event API cursor and returns complete changed state.
func (s *Session) Updates(ctx context.Context) <-chan PublishedSnapshot {
	updates := make(chan PublishedSnapshot, 1)
	started := false
	s.eventsOnce.Do(func() {
		started = true
		go s.eventLoop(ctx, updates)
	})
	if !started {
		close(updates)
	}
	return updates
}

func (s *Session) eventLoop(ctx context.Context, updates chan PublishedSnapshot) {
	loopCtx, stopSharing := context.WithCancel(ctx)
	var bg sync.WaitGroup
	bg.Go(func() { s.runSharingWorkers(loopCtx, false) })
	defer func() {
		stopSharing()
		bg.Wait()
		close(updates)
	}()
	cursor, retry := s.initializeEvents(ctx, updates)
	if retry < 0 {
		return
	}
	// Seed the cursor before hydration so startup changes are not skipped.
	if s.Current().Revision == 0 {
		published, _ := s.Refresh(ctx)
		emitLatest(updates, published)
	}
	// A successful event request does not prove snapshot hydration succeeded.
	if !s.Current().State.Connection.Online {
		retry = max(1, retry)
	}
	nextRefresh := time.Now().Add(s.RefreshInterval())
	nextLifecycle := time.Now().Add(s.ProbeInterval())
	nextTelemetry := time.Now().Add(deviceTelemetryInterval)
	nextActivity := time.Now().Add(activityCycle)
	gate := hydrationGate{interval: s.hydrationInterval}
	var pending <-chan eventAnswer
	for {
		if pending == nil {
			since, limit, seconds := cursor, 256, s.eventPollSeconds
			if retry > 0 {
				since, limit, seconds = 0, 1, 1
			}
			pending = s.pollEvents(ctx, since, limit, seconds)
		}
		var events []syncthing.Event
		var err error
		answered := true
		select {
		case answer := <-pending:
			events, err, pending = answer.events, answer.err, nil
		case <-time.After(loopTick):
			answered = false
		}
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			emitLatest(updates, s.setFresh(false))
			delay := retryDelay(retry)
			if s.starting() {
				delay = min(delay, startPoll)
			}
			now := time.Now()
			for _, deadline := range []time.Time{
				nextRefresh, nextLifecycle, nextTelemetry, nextActivity,
			} {
				if remaining := deadline.Sub(now); remaining < delay {
					delay = max(0, remaining)
				}
			}
			if !waitContext(ctx, delay) {
				return
			}
			retry++
			// Starting ends by an answer, a crash or the time limit. An instance
			// gone for a few seconds is no restart of its own any more.
			if s.starting() || retry == goneRetries && s.Current().State.Connection.Online {
				nextRefresh = time.Now()
			}
			s.reconcileScheduled(ctx, updates, time.Now(), &gate,
				&nextRefresh, &nextLifecycle, &nextTelemetry, &nextActivity)
			continue
		}
		if answered && retry > 0 { // preserve unread activity when the old sequence survives
			if len(events) == 0 || events[len(events)-1].ID < cursor {
				cursor = 0
			}
			s.resetSharing() // events may have been missed
			published, _ := s.Refresh(ctx)
			emitLatest(updates, published)
			nextRefresh = time.Now().Add(s.RefreshInterval())
			nextLifecycle = time.Now().Add(s.ProbeInterval())
			nextTelemetry = time.Now().Add(deviceTelemetryInterval)
			gate.done(time.Now())
			retry = 0
			continue
		}
		if len(events) > 0 {
			gap := eventDiscontinuity(cursor, events)
			cursor = events[len(events)-1].ID
			// Report files first: a refresh can take a second under load.
			if s.processActivityEvents(ctx, events, time.Now()) {
				emitLatest(updates, s.publishActivity(false, time.Now()))
			}
			effect := s.applyEvents(events)
			if gap {
				s.resetSharing()
			}
			if effect.changed {
				emitLatest(updates, s.Current())
			}
			if gap || effect.hydrate {
				gate.request()
			}
		}
		if s.sharingChanged.Swap(false) {
			emitLatest(updates, s.Current())
		}
		// The tick lets a trailing hydration run promptly.
		if gate.due(time.Now()) {
			published, _ := s.Refresh(ctx)
			emitLatest(updates, published)
			nextRefresh = time.Now().Add(s.RefreshInterval())
			nextLifecycle = time.Now().Add(s.ProbeInterval())
			nextTelemetry = time.Now().Add(deviceTelemetryInterval)
			gate.done(time.Now())
		}
		s.reconcileScheduled(ctx, updates, time.Now(), &gate,
			&nextRefresh, &nextLifecycle, &nextTelemetry, &nextActivity)
	}
}

func (s *Session) reconcileScheduled(
	ctx context.Context,
	updates chan PublishedSnapshot,
	now time.Time,
	gate *hydrationGate,
	nextRefresh, nextLifecycle, nextTelemetry, nextActivity *time.Time,
) {
	select {
	case <-s.configChanged:
		*nextRefresh = now
		*nextLifecycle = now
		*nextTelemetry = now
	default:
	}
	if !now.Before(*nextActivity) {
		emitLatest(updates, s.publishActivity(true, now))
		*nextActivity = now.Add(activityCycle)
	}
	if !now.Before(*nextRefresh) {
		published, _ := s.Refresh(ctx)
		emitLatest(updates, published)
		gate.done(time.Now())
		*nextRefresh = now.Add(s.RefreshInterval())
		*nextLifecycle = now.Add(s.ProbeInterval())
		*nextTelemetry = now.Add(deviceTelemetryInterval)
	} else {
		if !now.Before(*nextTelemetry) {
			emitLatest(updates, s.refreshDeviceTelemetry(ctx))
			*nextTelemetry = now.Add(deviceTelemetryInterval)
		}
		if !now.Before(*nextLifecycle) {
			emitLatest(updates, s.refreshLifecycle(ctx))
			*nextLifecycle = now.Add(s.ProbeInterval())
		}
	}
}

func (s *Session) initializeEvents(
	ctx context.Context,
	updates chan PublishedSnapshot,
) (int64, int) {
	events, err := s.client.Events(ctx, 0, 1, 0, eventTypes)
	if err != nil {
		emitLatest(updates, s.setFresh(false))
		if ctx.Err() != nil {
			return 0, -1
		}
		return 0, 1
	}
	if len(events) == 0 {
		return 0, 0
	}
	return events[len(events)-1].ID, 0
}

func (s *Session) starting() bool {
	s.stateMu.RLock()
	defer s.stateMu.RUnlock()
	return s.current.State.Connection.Phase == phaseStarting
}

func (s *Session) setFresh(fresh bool) PublishedSnapshot {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	if s.current.Revision != 0 && s.current.State.Connection.Fresh != fresh {
		s.current.State.Connection.Fresh = fresh
		s.current.Revision++
	}
	return clonePublished(s.current)
}

func eventDiscontinuity(cursor int64, events []syncthing.Event) bool {
	expected := cursor + 1
	for index, event := range events {
		if (cursor != 0 || index > 0) && event.ID != expected {
			return true
		}
		expected = event.ID + 1
	}
	return false
}

func retryDelay(attempt int) time.Duration {
	if attempt > 5 {
		attempt = 5
	}
	base := 250 * time.Millisecond * time.Duration(1<<attempt)
	jitter := time.Duration((attempt*97+53)%101) * time.Millisecond
	return base + jitter
}

func waitContext(ctx context.Context, duration time.Duration) bool {
	timer := time.NewTimer(duration)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-timer.C:
		return true
	}
}

func emitLatest(updates chan PublishedSnapshot, published PublishedSnapshot) {
	if published.Revision == 0 {
		return
	}
	select {
	case updates <- published:
		return
	default:
	}
	select {
	case <-updates:
	default:
	}
	select {
	case updates <- published:
	default:
	}
}
