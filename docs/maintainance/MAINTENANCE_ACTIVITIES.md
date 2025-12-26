# Maintenance Activities Checklist
## Agentic mStock Trading Platform - Regular Maintenance Tasks

<!-- ============================================================================
PURPOSE:
  This file contains a checklist of regular maintenance activities that
  should be performed to keep the trading platform secure, up-to-date,
  and running smoothly.

USAGE:
  Review this list periodically (weekly/monthly) and perform the necessary
  maintenance tasks. Check off items as they are completed.

MAINTENANCE CATEGORIES:
  1. Security Updates: Password changes, encryption key rotation
  2. Infrastructure Updates: Docker updates, database schema changes
  3. Data Management: Vector DB updates, cleanup scripts
  4. Development Workflow: Driver script updates, daily validation

FREQUENCY:
  - Daily: Run driver.bat to validate setup
  - Weekly: Review and update driver scripts
  - Monthly: Security updates (passwords, encryption keys)
  - As needed: Docker updates, schema changes, vector DB maintenance

REFERENCE DOCUMENTATION:
  - EOD Processing: See `docs/maintainance/EOD_BATCH_PROCESSING.md` for detailed EOD maintenance
  - Driver Scripts: See `README.md` for driver script usage
  - Docker Setup: See `docs/Setup/MASTER_SETUP_GUIDE.md` for Docker maintenance
============================================================================ -->

---

## Security Updates

- [ ] **Database Password Change**
  - Update PostgreSQL password in `secrets/postgres_password.txt`
  - Update `.env` file if using plain text (not recommended)
  - Restart Docker containers after password change

- [ ] **PostgreSQL Password Change**
  - Same as above - ensure consistency

- [ ] **Encryption Key Generation**
  - Generate new encryption keys for sensitive data
  - Store securely in `secrets/` directory
  - Update application configuration

- [ ] **Encryption Key Rotation**
  - Rotate encryption keys periodically
  - Ensure backward compatibility during transition
  - Update all services using the keys

---

## Infrastructure Updates

- [ ] **Docker Updates**
  - Update Docker Desktop to latest version
  - Update base images in `docker/Dockerfile`
  - Rebuild containers: `docker compose build`
  - Test all services after update

- [ ] **Database Schema Updates**
  - Review and update schema definitions
  - Run migrations if using Alembic
  - Backup database before schema changes
  - Test schema changes in development first

---

## Data Management

- [ ] **Vector DB Updates (HOT/WARM/COLD)**
  - Update FAISS hot index (intraday data)
  - Sync hot → warm tier (Qdrant)
  - Archive old data to cold tier
  - Clean up expired vectors
  - See `docs/maintainance/EOD_BATCH_PROCESSING.md` for detailed EOD processing

- [ ] **EOD Indicator Updates**
  - Run end-of-day indicator calculations for all stocks
  - Update vector embeddings
  - Refresh FAISS index
  - See `docs/maintainance/EOD_BATCH_PROCESSING.md` for detailed procedures

---

## Development Workflow

- [ ] **Driver Script Updates**
  - Review `scripts/driver.bat` / `scripts/driver.ps1` / `scripts/driver.sh`
  - Keep scripts updated with latest dependencies
  - Test driver script after changes
  - See `README.md` for driver script documentation

- [ ] **Daily Validation**
  - Run `.\scripts\driver.bat` daily to validate setup
  - Check all services are running
  - Verify requirements are in sync
  - See `docs/REQUIREMENTS_SYNC_GUIDE.md` for requirements validation

---

## Code Cleanup

- [ ] **NBPS/WS Removal Script**
  - Run cleanup script before new build/release
  - Run before EOD closing
  - Run before committing to Git
  - Remove temporary files and logs

---

## Reference Documentation

For detailed maintenance procedures, see:

- **EOD Processing**: `docs/maintainance/EOD_BATCH_PROCESSING.md` - Complete EOD batch processing guide
- **Driver Scripts**: `README.md` - Driver script usage and updates
- **Docker Setup**: `docs/Setup/MASTER_SETUP_GUIDE.md` - Docker maintenance procedures
- **Requirements Sync**: `docs/Setup/REQUIREMENTS_SYNC_GUIDE.md` - Requirements validation

---

## Maintenance Schedule

### Daily
- [ ] Run `.\scripts\driver.bat` to validate setup
- [ ] Check service health
- [ ] Review logs for errors

### Weekly
- [ ] Review and update driver scripts
- [ ] Check for dependency updates
- [ ] Review security logs

### Monthly
- [ ] Security updates (passwords, encryption keys)
- [ ] Docker updates
- [ ] Database maintenance
- [ ] Vector DB cleanup

### As Needed
- [ ] Docker updates
- [ ] Schema changes
- [ ] Vector DB maintenance
- [ ] EOD processing updates

---

**Last Updated:** 2025-01-27
**Next Review:** Weekly

