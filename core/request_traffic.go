package core

import (
	"sync"
	"time"

	"github.com/metacubex/mihomo/tunnel/statistic"
)

// mihomo announces a connection only as it opens, and has no hook for its
// close; the request list learns the traffic that follows, and the close, from
// these reports.
const requestTrafficInterval = time.Second

// A full bulk queue drops a report; a closed request holds its connection only this many retries.
const requestTrafficCloseRetries = 5

type RequestTraffic struct {
	Id       string `json:"id"`
	Upload   int64  `json:"upload"`
	Download int64  `json:"download"`
	Closed   bool   `json:"closed,omitempty"`
}

type watchedRequest struct {
	tracker  statistic.Tracker
	upload   int64
	download int64
	// The tracker is announced before the manager stores it, so a request
	// missing from the manager on its first report may still be opening.
	fresh         bool
	closedReports int
}

type requestTrafficWatch struct {
	mu       sync.Mutex
	requests map[string]*watchedRequest
	running  bool
	gen      uint64
}

var currentRequestTraffic = requestTrafficWatch{
	requests: map[string]*watchedRequest{},
}

func (w *requestTrafficWatch) add(tracker statistic.Tracker) (start bool) {
	start, _ = w.addWithGeneration(tracker)
	return start
}

func (w *requestTrafficWatch) addWithGeneration(tracker statistic.Tracker) (start bool, gen uint64) {
	info := tracker.Info()
	w.mu.Lock()
	defer w.mu.Unlock()
	w.requests[tracker.ID()] = &watchedRequest{
		tracker:  tracker,
		upload:   info.UploadTotal.Load(),
		download: info.DownloadTotal.Load(),
		fresh:    true,
	}
	if !w.running {
		w.running = true
		w.gen++
		return true, w.gen
	}
	return false, w.gen
}

func (w *requestTrafficWatch) isCurrentGeneration(gen uint64) bool {
	w.mu.Lock()
	defer w.mu.Unlock()
	return w.running && w.gen == gen
}

func (w *requestTrafficWatch) collect(
	isOpen func(id string) bool,
	queue func([]RequestTraffic) (queued bool),
) (watching bool) {
	w.mu.Lock()
	defer w.mu.Unlock()
	return w.collectLocked(isOpen, queue)
}

func (w *requestTrafficWatch) collectIfGeneration(
	gen uint64,
	isOpen func(id string) bool,
	queue func([]RequestTraffic) (queued bool),
) (watching bool) {
	w.mu.Lock()
	defer w.mu.Unlock()
	if !w.running || w.gen != gen {
		return false
	}
	return w.collectLocked(isOpen, queue)
}

func (w *requestTrafficWatch) collectLocked(
	isOpen func(id string) bool,
	queue func([]RequestTraffic) (queued bool),
) (watching bool) {
	var changed []RequestTraffic
	for id, request := range w.requests {
		if request.closedReports > 0 || !request.fresh && !isOpen(id) {
			request.closedReports++
		}
		request.fresh = false
		info := request.tracker.Info()
		upload, download := info.UploadTotal.Load(), info.DownloadTotal.Load()
		closed := request.closedReports > 0
		if closed || upload != request.upload || download != request.download {
			changed = append(changed, RequestTraffic{Id: id, Upload: upload, Download: download, Closed: closed})
		}
	}
	queued := len(changed) == 0 || queue(changed)
	if queued {
		for _, traffic := range changed {
			request := w.requests[traffic.Id]
			request.upload, request.download = traffic.Upload, traffic.Download
		}
	}
	for id, request := range w.requests {
		if request.closedReports > 0 && (queued || request.closedReports > requestTrafficCloseRetries) {
			delete(w.requests, id)
		}
	}
	w.running = len(w.requests) > 0
	return w.running
}

func (w *requestTrafficWatch) clear() {
	w.mu.Lock()
	defer w.mu.Unlock()
	clear(w.requests)
	w.running = false
	w.gen++
}

func (w *requestTrafficWatch) clearIfGeneration(gen uint64) {
	w.mu.Lock()
	defer w.mu.Unlock()
	if !w.running || w.gen != gen {
		return
	}
	clear(w.requests)
	w.running = false
	w.gen++
}

func watchRequestTraffic(tracker statistic.Tracker) {
	if isTelemetryPaused() {
		return
	}
	if start, gen := currentRequestTraffic.addWithGeneration(tracker); start {
		go runRequestTrafficWatch(gen)
	}
}

func runRequestTrafficWatch(gen uint64) {
	ticker := time.NewTicker(requestTrafficInterval)
	defer ticker.Stop()
	for range ticker.C {
		if !currentRequestTraffic.isCurrentGeneration(gen) {
			return
		}
		if !hasEventListener() || isTelemetryPaused() {
			currentRequestTraffic.clearIfGeneration(gen)
			return
		}
		watching := currentRequestTraffic.collectIfGeneration(
			gen,
			func(id string) bool {
				return statistic.DefaultManager.Get(id) != nil
			},
			func(changed []RequestTraffic) bool {
				return sendMessage(RequestTrafficMessage, changed)
			},
		)
		if !watching {
			return
		}
	}
}
