<!-- ============================================================================
     Day-by-Day Development Plan
     Agentic mStock Trading Platform - Detailed Development Roadmap
     ============================================================================
     PURPOSE:
       This document provides a comprehensive day-by-day development plan with
       checkboxes to track progress. It breaks down the entire project into
       manageable weekly and daily tasks with clear acceptance criteria.

     WHO IS THIS FOR:
       - Project managers tracking development progress
       - Developers understanding daily tasks and priorities
       - Stakeholders reviewing project timeline and milestones

     WHAT IT CONTAINS:
       - Weekly breakdown of development phases
       - Daily tasks with specific acceptance criteria
       - Status tracking (Completed, In Progress, Pending, Blocked)
       - Clear dependencies and sequencing
       - Integration checkpoints and milestones

     HOW TO USE:
       - Review weekly goals at the start of each week
       - Check off tasks as they are completed
       - Update status indicators (✅, ⏳, ⬜, 🔄)
       - Use acceptance criteria to validate task completion
       - Reference for sprint planning and progress reviews

     STATUS LEGEND:
       ✅ = Completed
       ⏳ = In Progress
       ⬜ = Pending
       🔄 = Blocked/Waiting
     ============================================================================ -->

# Day-by-Day Development Plan
## Agentic mStock Trading Platform

**Document Version:** 1.0
**Date:** 2025-01-27
**Author:** Prateek Agarwal
**Status:** Active Development Plan

---

## Overview

This document provides a detailed day-by-day development plan with checkboxes to track progress. Activities are organized by week and day, with clear acceptance criteria for each task.

**Legend:**
- ✅ = Completed
- ⏳ = In Progress
- ⬜ = Pending
- 🔄 = Blocked/Waiting

---

## Week 1 — Foundation & Connectivity (Days 1–7)

### Day 1 — Environment & Bootstrap

**Status:** ✅ Completed

**Tasks:**
- [x] Install Qt6 (Widgets/WebSockets), CMake, Python 3.11+, Docker
- [x] Extract starter repo; `docker compose up -d` → Postgres/Qdrant/pgAdmin
- [x] Create `.env` (API_KEY, ACCESS_TOKEN, ALGO_ID, rate limits)
- [x] Verify containers healthy
- [x] Verify pgAdmin connects
- [x] Validate `.env` configuration

**Acceptance Criteria:**
- ✅ Containers healthy
- ✅ pgAdmin connects
- ✅ `.env` validated

**Deliverables:**
- Working Docker Compose stack
- Configured environment variables
- All services accessible

---

## 🔥 Immediate Priority Tasks

### Task 1: Schema Definition & Docker Integration

**Status:** ⬜ Pending
**Priority:** High
**Estimated Time:** 1-2 days

**Tasks:**
- [ ] Design complete PostgreSQL schema:
  - [ ] `instruments` table (symbol, exchange, lot, sector, active)
  - [ ] `orders` table (id, algo_id, symbol, side, qty, type, price, status, timestamps)
  - [ ] `trades` table (id, order_id, symbol, fill_qty, fill_price, timestamp)
  - [ ] `audit_logs` table (id, algo_id, actor, action, payload JSONB, timestamp)
  - [ ] `users` table (id, username, email, encrypted_password, created_at)
  - [ ] `positions` table (id, user_id, symbol, quantity, avg_price, current_value)
  - [ ] `market_data` table (id, symbol, timestamp, open, high, low, close, volume)
  - [ ] `encryption_keys` table (id, key_id, key_type, encrypted_key, status, created_at, rotated_at, expires_at, metadata JSONB)
- [ ] Define foreign key relationships
- [ ] Add indexes for performance:
  - [ ] Index on `orders.symbol`
  - [ ] Index on `orders.algo_id`
  - [ ] Index on `orders.ts_created`
  - [ ] Index on `audit_logs.ts`
  - [ ] Index on `market_data.symbol, timestamp`
  - [ ] Index on `encryption_keys.key_id`
  - [ ] Index on `encryption_keys.status`
  - [ ] Index on `encryption_keys.expires_at`
- [ ] Create SQL schema file (`backend/db/schema.sql`)
- [ ] Create Alembic migration structure:
  - [ ] Initialize Alembic in project
  - [ ] Create initial migration
  - [ ] Test migration up/down
- [ ] Integrate schema with Docker setup:
  - [ ] Add init script to PostgreSQL container
  - [ ] Auto-run migrations on container start
  - [ ] Verify schema creation in Docker
- [ ] Add schema validation script
- [ ] Document schema relationships
- [ ] Test schema with sample data

**Acceptance Criteria:**
- ⬜ All tables created with correct schema
- ⬜ Foreign keys and indexes in place
- ⬜ Schema auto-creates in Docker container
- ⬜ Migrations work correctly (up/down)
- ⬜ Schema validated with test data
- ⬜ Documentation complete

**Deliverables:**
- Complete SQL schema file
- Alembic migration files
- Docker integration scripts
- Schema documentation
- Validation scripts

**Docker Integration Steps:**
1. Create `docker/postgres/init.sql` with schema
2. Update `docker-compose.yml` to mount init script
3. Add migration runner script
4. Test container startup with schema creation
5. Verify data persistence across container restarts

---

### Task 2: Credential Encryption Mechanism

**Status:** ⬜ Pending
**Priority:** High
**Estimated Time:** 1 day

**Tasks:**
- [ ] Design encryption architecture:
  - [ ] Choose encryption algorithm (AES-256-GCM recommended)
  - [ ] Design key management strategy
  - [ ] Plan key rotation mechanism
- [ ] Implement encryption service:
  - [ ] Create `backend/security/encryption.py`
  - [ ] Implement key generation function
  - [ ] Implement encrypt function
  - [ ] Implement decrypt function
  - [ ] Add key derivation (PBKDF2 or Argon2)
- [ ] Create `encryption_keys` table in database:
  - [ ] Define table schema (key_id, key_type, encrypted_key, status, timestamps, metadata)
  - [ ] Add indexes for performance (key_id, status, expires_at)
  - [ ] Create Alembic migration for encryption_keys table
  - [ ] Add table to schema documentation
- [ ] Integrate with credential storage:
  - [ ] Encrypt API_KEY before storage
  - [ ] Encrypt ACCESS_TOKEN before storage
  - [ ] Encrypt database passwords
  - [ ] Store encrypted credentials in `.env` or secure vault
  - [ ] Store encryption keys in `encryption_keys` table
- [ ] Implement key management:
  - [ ] Master key generation
  - [ ] Key storage in `encryption_keys` table:
    - [ ] Insert new key with status='active'
    - [ ] Encrypt key before storing in database
    - [ ] Store key metadata (algorithm, key size, creation date)
  - [ ] Key rotation mechanism:
    - [ ] Create new key version (increment key_id)
    - [ ] Insert new key into `encryption_keys` table
    - [ ] Update old key status to 'deprecated'
    - [ ] Re-encrypt data with new key (if needed)
    - [ ] Archive old keys (status='archived') after grace period
    - [ ] Handle key expiration (status='expired')
  - [ ] Key retrieval functions:
    - [ ] Get active key from database
    - [ ] Get key by key_id
    - [ ] List all keys with status
    - [ ] Handle key not found scenarios
  - [ ] Key backup strategy
  - [ ] Key expiration handling
  - [ ] Active key retrieval from database
- [ ] Add credential loading service:
  - [ ] Load active encryption key from database
  - [ ] Decrypt master key from Docker secrets
  - [ ] Load encrypted credentials at startup
  - [ ] Decrypt credentials in memory using active key
  - [ ] Never log decrypted credentials
  - [ ] Handle key rotation during runtime
- [ ] Integrate with Docker secrets:
  - [ ] Use Docker secrets for master key
  - [ ] Encrypt sensitive `.env` values
  - [ ] Update docker-compose.yml for secrets
- [ ] Add credential validation:
  - [ ] Verify encryption/decryption works
  - [ ] Test key rotation workflow
  - [ ] Test credential loading with active key
  - [ ] Test fallback to deprecated key (during rotation)
  - [ ] Test key expiration handling
  - [ ] Verify database key storage/retrieval
- [ ] Security testing:
  - [ ] Verify credentials not in logs
  - [ ] Test encryption strength
  - [ ] Verify key management security
- [ ] Documentation:
  - [ ] Document encryption process
  - [ ] Document key management
  - [ ] Create security guidelines

**Acceptance Criteria:**
- ⬜ All credentials encrypted at rest
- ⬜ Encryption/decryption working correctly
- ⬜ Key management secure
- ⬜ Docker secrets integration complete
- ⬜ No credentials in logs or plain text
- ⬜ Key rotation mechanism tested

**Deliverables:**
- Encryption service module
- Key management system
- `encryption_keys` database table
- Key rotation workflow
- Docker secrets integration
- Credential loading service
- Security documentation
- Test suite

**Database Schema for Encryption Keys:**

```sql
CREATE TABLE encryption_keys (
  id BIGSERIAL PRIMARY KEY,
  key_id TEXT UNIQUE NOT NULL,           -- Unique identifier (e.g., 'master_key_v1')
  key_type TEXT NOT NULL,                -- 'master', 'credential', 'data'
  encrypted_key TEXT NOT NULL,           -- Encrypted key (encrypted with master key)
  status TEXT NOT NULL DEFAULT 'active', -- 'active', 'deprecated', 'archived', 'expired'
  created_at TIMESTAMPTZ DEFAULT now(),
  rotated_at TIMESTAMPTZ,                -- When this key was rotated from
  expires_at TIMESTAMPTZ,                 -- Optional expiration date
  metadata JSONB,                         -- Additional metadata (algorithm, key size, etc.)
  CONSTRAINT valid_status CHECK (status IN ('active', 'deprecated', 'archived', 'expired'))
);

CREATE INDEX idx_encryption_keys_key_id ON encryption_keys(key_id);
CREATE INDEX idx_encryption_keys_status ON encryption_keys(status);
CREATE INDEX idx_encryption_keys_expires_at ON encryption_keys(expires_at);
```

**Key Rotation Workflow:**
1. Generate new key version (e.g., `master_key_v2`)
2. Encrypt new key with master key
3. Insert into `encryption_keys` table with status='active'
4. Mark previous key as status='deprecated'
5. Update application to use new key
6. After grace period, mark old key as 'archived'
7. Optionally re-encrypt data with new key

**Implementation Details:**
```python
# Example structure
backend/security/
  ├── encryption.py      # Encryption/decryption functions
  ├── key_manager.py     # Key generation, rotation, and DB operations
  ├── key_rotation.py    # Key rotation workflow
  └── credential_loader.py  # Load and decrypt credentials
```

**Security Best Practices:**
- Use AES-256-GCM for encryption
- Store master key in Docker secrets only
- Rotate keys periodically
- Never commit encrypted keys to Git
- Use environment-specific keys
- Log encryption operations (not values)

---

### Day 2 — Backend WS (Type-B)

**Status:** ⬜ Pending

**Tasks:**
- [ ] Connect `wss://ws.mstock.trade?API_KEY=...&ACCESS_TOKEN=...`
- [ ] Send `LOGIN:<jwt>` immediately after connection
- [ ] Wait for LOGIN acknowledgment
- [ ] Subscribe Snap Quote (mode = 3)
- [ ] Implement binary parser for 379-byte packets
- [ ] Parse header (packet_count, packet_size)
- [ ] Parse quote packet (mode, exchange, token, seq, ts_exchange, LTP, volumes, depth)
- [ ] Convert to Tick dicts (LTP, depth)
- [ ] Add unit tests for offsets/endian
- [ ] Add regression tests with canned frames

**Acceptance Criteria:**
- ⬜ WS connected successfully
- ⬜ LOGIN acknowledgment received
- ⬜ Parsed ticks for chosen tokens
- ⬜ Binary parser handles all packet types correctly

**Deliverables:**
- WebSocket client module
- Binary parser implementation
- Test suite for parser

---

### Day 3 — Backend → GUI Bridge

**Status:** ⬜ Pending

**Tasks:**
- [ ] Expose `/ws/gui` WebSocket endpoint from backend
- [ ] Build Qt6 WebSocket client to consume ticks
- [ ] Implement message serialization/deserialization
- [ ] Render LTP in Qt window
- [ ] Add connection status indicator
- [ ] Implement reconnection logic
- [ ] Add error handling for connection failures

**Acceptance Criteria:**
- ⬜ Live LTP updates in Qt window
- ⬜ No crashes for ≥30 minutes continuous operation
- ⬜ Connection status visible in GUI
- ⬜ Automatic reconnection on disconnect

**Deliverables:**
- Backend WebSocket endpoint
- Qt6 WebSocket client
- Real-time LTP display

---

### Day 4 — REST Orders + Rate-gate

**Status:** ⬜ Pending

**Tasks:**
- [ ] Implement Type-A REST client
- [ ] Add authentication headers (`Authorization: token API_KEY:ACCESS_TOKEN`)
- [ ] Add `X-Mirae-Version: 1` header
- [ ] Implement rate gates (~30 req/sec, 250/min, 1000/hour)
- [ ] Add exponential backoff on rate limit errors
- [ ] Place paper order via sim route
- [ ] Persist audit log to PostgreSQL
- [ ] Add order status tracking
- [ ] Test rate limit handling

**Acceptance Criteria:**
- ⬜ Order placed successfully
- ⬜ Audit log created in database
- ⬜ Rate limits never exceeded
- ⬜ Graceful handling of rate limit errors

**Deliverables:**
- Type-A REST client module
- Rate limiting implementation
- Order placement service
- Audit logging

---

### Day 5 — DB Schemas & Migrations

**Status:** ⬜ Pending

> **Note:** Schema definition and Docker integration should be completed in **Immediate Priority Task 1** before starting Day 5.

**Tasks:**
- [ ] Review and validate schema from Priority Task 1
- [ ] Create additional migrations if needed
- [ ] Load instrument master (CSV → Postgres)
- [ ] Verify foreign key constraints
- [ ] Verify indexes are working correctly
- [ ] Test migrations (up/down)
- [ ] Add data validation rules
- [ ] Create seed data scripts

**Acceptance Criteria:**
- ⬜ Migrations run cleanly
- ⬜ Data visible in pgAdmin
- ⬜ All tables created with correct schema
- ⬜ Foreign keys and indexes in place

**Deliverables:**
- Database schema definitions
- Alembic migration files
- Instrument master data loaded

---

### Day 6 — GUI Widgets

**Status:** ⬜ Pending

**Tasks:**
- [ ] Add DOM ladder widget (Top-5 depth display)
- [ ] Add Blotter widget (orders/trades table)
- [ ] Add Status bar (WS status, token TTL)
- [ ] Implement delta rendering at 30–60 fps
- [ ] Repaint only changed rows (optimization)
- [ ] Add color coding for buy/sell
- [ ] Add sorting/filtering for Blotter
- [ ] Add real-time updates via WebSocket
- [ ] Performance testing (2k ticks/sec)

**Acceptance Criteria:**
- ⬜ GUI responsive
- ⬜ No UI stalls at 2k ticks/sec
- ⬜ All widgets display correctly
- ⬜ Delta rendering working efficiently

**Deliverables:**
- DOM ladder widget
- Blotter widget
- Status bar
- Optimized rendering pipeline

---

### Day 7 — Token Lifecycle

**Status:** ⬜ Pending

**Tasks:**
- [ ] Build daily token refresh daemon
- [ ] Schedule pre-midnight token renewal
- [ ] Implement smooth WS/REST rotation
- [ ] Respect BOD/EOD windows in scheduling
- [ ] Re-login WebSocket after token refresh
- [ ] Resubscribe batches after re-login
- [ ] Update REST header token
- [ ] Add audit trace for token rotations
- [ ] Handle token expiration gracefully
- [ ] Test token rotation scenarios

**Acceptance Criteria:**
- ⬜ Token rotates with ≤3s WS gap
- ⬜ Audit trace recorded
- ⬜ No data loss during rotation
- ⬜ BOD/EOD windows respected

**Deliverables:**
- Token refresh daemon
- Rotation logic
- Audit logging
- Error handling

---

## Week 2 — Risk & Execution (Days 8–14)

### Day 8–9 — OMS & Risk

**Status:** ⬜ Pending

**Tasks:**
- [ ] Implement pre-trade checks:
  - [ ] Exposure caps (total portfolio exposure)
  - [ ] Per-symbol limits
  - [ ] Cool-downs (time between trades)
  - [ ] Position limits
- [ ] Implement freeze-qty slicing (split large orders)
- [ ] Enforce ALGO_ID on every order (SEBI compliance)
- [ ] Add risk validation service
- [ ] Create risk rules configuration (YAML/JSON)
- [ ] Add risk dashboard in GUI
- [ ] Test risk limits enforcement
- [ ] Add audit logging for risk checks

**Acceptance Criteria:**
- ⬜ Limits/slicing verified
- ⬜ Audit shows ALGO_ID on all orders
- ⬜ Risk checks prevent invalid orders
- ⬜ Freeze-qty slicing works correctly

**Deliverables:**
- OMS module
- Risk management service
- Risk rules configuration
- Risk dashboard

---

### Day 10 — Order Updates Stream

**Status:** ⬜ Pending

**Tasks:**
- [ ] Subscribe m.Stock WS order status channel
- [ ] Parse order status messages
- [ ] Normalize statuses (PENDING, FILLED, PARTIAL, CANCELLED, REJECTED)
- [ ] Update Blotter in realtime
- [ ] Add status change notifications
- [ ] Handle order state transitions
- [ ] Update database with order status
- [ ] Add visual indicators for order status

**Acceptance Criteria:**
- ⬜ Order status updates appear in GUI in real-time
- ⬜ All status types handled correctly
- ⬜ Database updated with latest status
- ⬜ No missed status updates

**Deliverables:**
- Order status subscription
- Status normalization logic
- Real-time Blotter updates

---

### Day 11–12 — Feature Engineering

**Status:** ⬜ Pending

**Tasks:**
- [ ] Compute microstructure features:
  - [ ] Order book imbalance
  - [ ] Bid-ask spread
  - [ ] Volatility bursts
  - [ ] Liquidity buckets
  - [ ] Volume deltas
  - [ ] Price momentum
- [ ] Add in-proc ring buffer for feature cache
- [ ] Implement feature computation pipeline
- [ ] Optimize feature calculation (<10ms per tick)
- [ ] Add feature validation
- [ ] Create feature visualization (optional)
- [ ] Performance profiling

**Acceptance Criteria:**
- ⬜ Features computed in <10ms per tick
- ⬜ All feature types calculated correctly
- ⬜ Feature cache working efficiently
- ⬜ No memory leaks

**Deliverables:**
- Feature engineering pipeline
- Microstructure feature calculations
- Feature cache implementation

---

### Day 13–14 — Signals v1

**Status:** ⬜ Pending

**Tasks:**
- [ ] Integrate intraday models (LightGBM/XGBoost)
- [ ] Add signal thresholds configuration
- [ ] Implement TTL (time-to-live) for signals
- [ ] Add confidence scoring
- [ ] Route signals to OMS when risk permits
- [ ] Implement kill-switch triggers:
  - [ ] Low confidence threshold
  - [ ] Health degradation detection
  - [ ] Manual kill-switch
- [ ] Add signal visualization in GUI
- [ ] Test signal→risk→order chain
- [ ] Add signal audit logging

**Acceptance Criteria:**
- ⬜ Signal→risk→order chain visible in audit
- ⬜ Kill-switch toggles correctly
- ⬜ Signals respect risk limits
- ⬜ Confidence scoring accurate

**Deliverables:**
- Signal generation service
- Model integration
- Kill-switch implementation
- Signal dashboard

---

## Week 3 — Vectors & Agentic Workflow (Days 15–21)

### Day 15–16 — Qdrant

**Status:** ⬜ Pending

**Tasks:**
- [ ] Create Qdrant collections:
  - [ ] `news_docs` (size=768, cosine, quantization)
  - [ ] `regime_windows` (size=256, dot)
  - [ ] `signal_outcomes` (optional, for backtesting)
- [ ] Configure HNSW parameters (m=32, ef_construct=128)
- [ ] Set up quantization (int8 scalar)
- [ ] Implement embedding ingestion pipeline
- [ ] Use payload filters (symbol/date/source)
- [ ] Test vector queries
- [ ] Implement export/import functionality
- [ ] Add collection management UI

**Acceptance Criteria:**
- ⬜ Vector queries <100ms
- ⬜ Filters work correctly
- ⬜ Export/import works
- ⬜ Collections configured properly

**Deliverables:**
- Qdrant collections setup
- Embedding ingestion pipeline
- Query service
- Export/import tools

---

### Day 17–18 — FAISS Hot Index

**Status:** ⬜ Pending

**Tasks:**
- [ ] Build FAISS in-memory index (IVFPQ/HNSW)
- [ ] Configure for active universe
- [ ] Implement index refresh mechanism (hourly or on universe change)
- [ ] Add vector insertion logic
- [ ] Implement top-k search
- [ ] Add index persistence (save/load)
- [ ] Create sync mechanism with Qdrant
- [ ] Add metrics for hit ratio
- [ ] Performance testing

**Acceptance Criteria:**
- ⬜ Top-k <5ms
- ⬜ Refresh <3s
- ⬜ Metrics show strong hit ratio
- ⬜ Index syncs correctly with Qdrant

**Deliverables:**
- FAISS hot index implementation
- Refresh scheduler
- Sync mechanism
- Performance metrics

---

### Day 19–20 — Agentic Chain

**Status:** ⬜ Pending

**Tasks:**
- [ ] Implement router component:
  - [ ] Decide horizon (intraday vs swing)
  - [ ] Pick feature sets
  - [ ] Create filter template
- [ ] Implement worker component:
  - [ ] Query FAISS for intraday neighbors
  - [ ] Query Qdrant for historical neighbors with filters
  - [ ] Fuse results
  - [ ] Compute consensus similarity
  - [ ] Optionally call LLM (direct API) for context
- [ ] Implement evaluator component:
  - [ ] Validate thresholds (similarity, volatility, spread)
  - [ ] Risk checks (exposure, cooldown)
  - [ ] Emit signal + confidence
- [ ] Keep intraday loops shallow (<100ms p95)
- [ ] Test end-to-end workflow
- [ ] Add consensus scoring

**Acceptance Criteria:**
- ⬜ End-to-end latency p95 <100ms
- ⬜ Consensus improves precision on backtests
- ⬜ All components working together
- ⬜ Latency targets met

**Deliverables:**
- Router implementation
- Worker implementation
- Evaluator implementation
- Agentic workflow service

---

### Day 21 — Compliance Guard

**Status:** ⬜ Pending

**Tasks:**
- [ ] Complete SEBI guard:
  - [ ] ALGO_ID enforced on all orders
  - [ ] Static IP documented/configured at broker
  - [ ] Audit trail complete
- [ ] Implement audit exports (CSV/JSON)
- [ ] Build Compliance Dashboard:
  - [ ] Last 100 orders display
  - [ ] Full trace for each order
  - [ ] Algo ID verification
  - [ ] Static IP status
- [ ] Add compliance reporting
- [ ] Test audit export functionality

**Acceptance Criteria:**
- ⬜ All SEBI requirements met
- ⬜ Dashboard functional
- ⬜ Audit exports work correctly
- ⬜ Compliance checks pass

**Deliverables:**
- SEBI compliance module
- Compliance Dashboard
- Audit export functionality

---

## Week 4 — Hardening, Horizons & Docs (Days 22–28)

### Day 22–23 — Horizons

**Status:** ⬜ Pending

**Tasks:**
- [ ] Add short horizon module (intraday)
- [ ] Add medium horizon module (swing)
- [ ] Add long horizon module (position)
- [ ] Implement nightly batch scheduler (22:00 IST)
- [ ] Recompute regimes & embeddings in batch
- [ ] Ensure intraday flows unaffected
- [ ] Add horizon-specific feature sets
- [ ] Test horizon switching
- [ ] Add horizon configuration

**Acceptance Criteria:**
- ⬜ Schedulers run correctly
- ⬜ Intraday flows unaffected
- ⬜ All horizons working
- ⬜ Batch processing completes successfully

**Deliverables:**
- Horizon modules
- Batch scheduler
- Configuration system

---

### Day 24–25 — Stress & Rate Limits

**Status:** ⬜ Pending

**Tasks:**
- [ ] Implement WS subscription batcher
- [ ] Batch tokens to respect quote/data ceilings
- [ ] Add REST burst handling:
  - [ ] Client-side throttles
  - [ ] Exponential backoff
- [ ] Test idempotency
- [ ] Add rate limit monitoring
- [ ] Implement circuit breaker pattern
- [ ] Stress testing (high load scenarios)
- [ ] Performance optimization

**Acceptance Criteria:**
- ⬜ No WS disconnects on batch
- ⬜ REST budgets never exceeded
- ⬜ Idempotency verified
- ⬜ System handles stress gracefully

**Deliverables:**
- Subscription batcher
- Rate limit handlers
- Stress test suite

---

### Day 26 — Fail-safes

**Status:** ⬜ Pending

**Tasks:**
- [ ] Implement health checks:
  - [ ] WebSocket health
  - [ ] REST API health
  - [ ] Database health
  - [ ] Qdrant health
  - [ ] FAISS health
- [ ] Create state machine for LIVE↔PAPER transitions
- [ ] Add alerts in GUI
- [ ] Implement automatic failover
- [ ] Add health monitoring dashboard
- [ ] Test fail-safe scenarios

**Acceptance Criteria:**
- ⬜ Health checks functional
- ⬜ Transitions smooth
- ⬜ Alerts visible in GUI
- ⬜ Failover works correctly

**Deliverables:**
- Health check service
- State machine
- Alert system
- Monitoring dashboard

---

### Day 27 — Docs & Runbooks

**Status:** ⬜ Pending

**Tasks:**
- [ ] Write Unified Authentication doc:
  - [ ] One ACCESS_TOKEN for REST & WS
  - [ ] TOTP vs SMS account-wide setting
- [ ] Create SEBI checklist:
  - [ ] Algo ID requirements
  - [ ] Static IP configuration
  - [ ] Audit requirements
  - [ ] Rate-limit compliance
- [ ] Write Operator Runbook:
  - [ ] Start/stop procedures
  - [ ] Token rotation steps
  - [ ] BOD/EOD window handling
  - [ ] Troubleshooting guide
- [ ] Update API documentation
- [ ] Create user guide

**Acceptance Criteria:**
- ⬜ Documentation complete
- ⬜ All procedures tested
- ⬜ Runbooks verified
- ⬜ Documentation accessible

**Deliverables:**
- Unified Authentication doc
- SEBI checklist
- Operator Runbook
- API documentation
- User guide

---

### Day 28 — Release

**Status:** ⬜ Pending

**Tasks:**
- [ ] End-to-end demo:
  - [ ] Ticks → signals → orders → blotter → compliance export
- [ ] Tag v1.0.0 in Git
- [ ] Backup artifacts:
  - [ ] Postgres dumps
  - [ ] Qdrant exports
  - [ ] Parquet snapshots
- [ ] Create release notes
- [ ] Update changelog
- [ ] Final testing
- [ ] Performance validation

**Acceptance Criteria:**
- ⬜ Full system demo successful
- ⬜ Artifacts backed up
- ⬜ Release tagged
- ⬜ All tests passing

**Deliverables:**
- v1.0.0 release
- Backup artifacts
- Release notes
- Changelog

---

## Progress Summary

### Immediate Priority Tasks

- ⬜ **Task 1: Schema Definition & Docker Integration** - Pending
- ⬜ **Task 2: Credential Encryption Mechanism** - Pending

### Overall Progress

**Week 1:** 1/7 days completed (14%)
**Week 2:** 0/7 days completed (0%)
**Week 3:** 0/7 days completed (0%)
**Week 4:** 0/7 days completed (0%)

**Total:** 1/28 days completed (4%)
**Priority Tasks:** 0/2 completed (0%)

### Phase Status

- ✅ **Phase 1: Core Infrastructure** - Completed
- ⏳ **Phase 2: Broker Integration** - In Progress
- ⬜ **Phase 3: Vector Search & Context** - Pending
- ⬜ **Phase 4: Qt6 GUI Development** - Pending
- ⬜ **Phase 5: ML & Agentic Features** - Pending
- ⬜ **Phase 6: Production Readiness** - Pending
- ⬜ **Phase 7: Advanced Features** - Pending

---

## Notes

- Update checkboxes as tasks are completed
- Add blockers/issues in the notes section for each day
- Review acceptance criteria before marking tasks complete
- Update progress summary weekly

---

**Last Updated:** 2025-01-27
**Next Review:** Weekly

