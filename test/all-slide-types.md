---
marp: true
theme: minimal-dark
paginate: false
---

<!-- _class: title -->

<div class="breadcrumb">Engineering / Platform / Overview</div>
<div class="slide-label">Introduction</div>

# Building _Resilient_ Systems

A practical guide to designing services that survive real-world failures

<div class="tags">
  <span class="tag">distributed systems</span>
  <span class="tag accent">resilience</span>
  <span class="tag">production</span>
</div>

<div class="attribution">Jane Doe — Platform Engineering — 2025</div>

<!-- notes: Open with the audience problem -->

---

<!-- _class: content -->

<div class="slide-label">Key Concepts</div>

## Why _Resilience_ Matters

- Services fail in unpredictable ways under load
- Cascading failures can bring down entire clusters
- Retry storms amplify partial outages
- Graceful degradation preserves core user journeys

<div class="source">Source: Google SRE Handbook, Chapter 7</div>

---

<!-- _class: stat -->

<div class="slide-label">Impact</div>

# <span class="big-number">42</span>

Percentage of outages caused by cascading failures in distributed systems

<div class="source">Source: Failure Modes in Distributed Systems, ACM 2024</div>

<!-- notes: Clarify that 42 is illustrative -->

---

<!-- _class: quote -->

> The best way to _predict_ the future is to design systems that can handle any future.

<div class="attribution">Werner Vogels, CTO of Amazon Web Services</div>

---

<!-- _class: comparison -->

## Retry Strategies

<div class="compare">
  <div class="compare-col">
    <h3>Immediate Retry</h3>
    <ul>
      <li>Simple to implement</li>
      <li>Can cause retry storms</li>
      <li>No backpressure signal</li>
    </ul>
  </div>
  <div class="compare-vs">VS</div>
  <div class="compare-col preferred">
    <h3>Exponential Backoff</h3>
    <ul>
      <li>Reduces thundering herd</li>
      <li>Adds jitter for distribution</li>
      <li>Respects server capacity</li>
    </ul>
  </div>
</div>

---

<!-- _class: architecture -->

## Request Flow

<div class="arch-flow">
  <div class="arch-box">
    <h3>Client</h3>
    <p>Browser / Mobile</p>
  </div>
  <div class="arch-arrow">&rarr;</div>
  <div class="arch-box highlight">
    <h3>API Gateway</h3>
    <p>Rate limiting + auth</p>
  </div>
  <div class="arch-arrow">&rarr;</div>
  <div class="arch-box">
    <h3>Backend</h3>
    <p>Business logic</p>
  </div>
</div>

---

<!-- _class: diagram -->

## Service Dependencies

```mermaid
graph LR
    A[Client] --> B[Gateway] --> C[Service]
```

---

<!-- _class: image -->

## System Dashboard

<div class="media-container">
  <p>[Dashboard screenshot placeholder]</p>
  <div class="media-caption">Production monitoring dashboard showing request latency percentiles</div>
</div>

---

<!-- _class: code -->

## Circuit Breaker

<div class="file-label">circuit_breaker.go</div>

```go
package breaker

import (
	"sync"
	"time"
)

type CircuitBreaker struct {
	mu       sync.Mutex
	failures int
	limit    int
	reset    time.Duration
	openedAt time.Time
}

func New(limit int, reset time.Duration) *CircuitBreaker {
	return &CircuitBreaker{limit: limit, reset: reset}
}

func (cb *CircuitBreaker) Allow() bool {
	cb.mu.Lock()
	defer cb.mu.Unlock()
	if cb.failures >= cb.limit {
		if time.Since(cb.openedAt) > cb.reset {
			cb.failures = 0
			return true
		}
		return false
	}
	return true
}
```

---

<!-- _class: thankyou -->

# Thank _You_

Questions, feedback, or war stories welcome

<div class="attribution">Jane Doe — jane@example.com — @janedoe</div>
