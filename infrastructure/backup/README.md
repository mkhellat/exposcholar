# Backup and Disaster Recovery

This directory contains Kubernetes CronJobs for automated backups and shell
scripts for disaster recovery procedures. ExpoScholar implements comprehensive
backup strategies for all critical components: PostgreSQL database, Redis cache,
and application data (media files).

## Overview

ExpoScholar uses a multi-layered backup approach:

- **Automated daily backups**: All components are backed up daily during
  low-traffic hours (2-4 AM UTC) using Kubernetes CronJobs.

- **Off-site storage**: All backups are stored in AWS S3, separate from
  production infrastructure, ensuring protection against regional failures.

- **Compression**: All backups are compressed using gzip to reduce storage
  costs and transfer time.

- **Retention policies**: Backups are automatically deleted after the retention
  period (30 days for PostgreSQL and application data, 7 days for Redis) to
  manage storage costs.

- **Weekly validation**: A disaster recovery test CronJob runs weekly to verify
  backup integrity and restore procedures.

## File Inventory

- `backup-cronjob.yaml`: Kubernetes CronJob definitions for automated backups
  and disaster recovery testing. Contains four CronJobs:
  - `postgresql-backup`: Daily PostgreSQL database backups (2:00 AM)
  - `redis-backup`: Daily Redis data backups (3:00 AM)
  - `application-backup`: Daily application data backups (4:00 AM)
  - `disaster-recovery-test`: Weekly backup validation (Sundays at midnight)

- `restore-scripts/restore-postgresql.sh`: Shell script for restoring
  PostgreSQL databases from backup files.

- `restore-scripts/restore-redis.sh`: Shell script for restoring Redis data
  from backup files.

## Backup Components

### PostgreSQL Backups

**Schedule**: Daily at 2:00 AM UTC (`0 2 * * *`)

**Process**:
1. CronJob starts at scheduled time
2. Connects to PostgreSQL using credentials from Kubernetes secrets
3. Runs `pg_dump` to create a SQL dump of the entire database
4. Compresses the dump file using gzip
5. Uploads the compressed backup to AWS S3 (`s3://exposcholar-backups/postgresql/`)
6. Cleans up local temporary files
7. Deletes backups older than 30 days from S3

**Backup file format**: `exposcholar-backup-YYYYMMDD-HHMMSS.sql.gz`

**Example**: `exposcholar-backup-20240115-020000.sql.gz`

**Resource limits**: 256Mi memory request, 512Mi limit; 100m CPU request, 200m
CPU limit.

**Storage location**: `s3://exposcholar-backups/postgresql/`

**Retention**: 30 days

### Redis Backups

**Schedule**: Daily at 3:00 AM UTC (`0 3 * * *`)

**Process**:
1. CronJob starts at scheduled time
2. Connects to Redis using service endpoint
3. Executes `BGSAVE` to create a background snapshot
4. Waits for backup to complete
5. Copies RDB file using `redis-cli --rdb`
6. Compresses the backup file using gzip
7. Uploads to AWS S3 (`s3://exposcholar-backups/redis/`)
8. Cleans up local temporary files
9. Deletes backups older than 30 days from S3

**Backup file format**: `redis-backup-YYYYMMDD-HHMMSS.rdb.gz`

**Example**: `redis-backup-20240115-030000.rdb.gz`

**Resource limits**: 128Mi memory request, 256Mi limit; 50m CPU request, 100m
CPU limit.

**Storage location**: `s3://exposcholar-backups/redis/`

**Retention**: 30 days (note: Redis backups are optional as data can be
regenerated, but included for completeness)

### Application Data Backups

**Schedule**: Daily at 4:00 AM UTC (`0 4 * * *`)

**Process**:
1. CronJob starts at scheduled time
2. Creates a tar archive of the application data directory (`/app`)
3. Compresses the archive using gzip
4. Uploads to AWS S3 (`s3://exposcholar-backups/application/`)
5. Cleans up local temporary files
6. Deletes backups older than 30 days from S3

**Backup file format**: `application-backup-YYYYMMDD-HHMMSS.tar.gz`

**Example**: `application-backup-20240115-040000.tar.gz`

**Resource limits**: 128Mi memory request, 256Mi limit; 50m CPU request, 100m
CPU limit.

**Storage location**: `s3://exposcholar-backups/application/`

**Retention**: 30 days

**Note**: This backs up user-uploaded media files (images, videos) stored in
the `media/` directory. Application code is version-controlled in Git and does
not need backup.

### Disaster Recovery Testing

**Schedule**: Weekly on Sundays at midnight UTC (`0 0 * * 0`)

**Process**:
1. CronJob starts at scheduled time
2. Tests PostgreSQL backup: Downloads latest backup from S3 and verifies it
   can be extracted
3. Tests Redis backup: Downloads latest backup from S3 and verifies it can be
   extracted
4. Tests application backup: Downloads latest backup from S3 and verifies it
   can be extracted
5. Reports test results (PASSED or FAILED)

**Purpose**: Validates that backups are being created successfully and that
backup files are not corrupted. This ensures restore procedures will work when
needed.

**Resource limits**: 128Mi memory request, 256Mi limit; 50m CPU request, 100m
CPU limit.

## Deployment

### Prerequisites

1. **Kubernetes cluster** with `kubectl` access
2. **AWS credentials** stored in Kubernetes Secret named `aws-secret` with keys:
   - `access-key-id`: AWS access key ID
   - `secret-access-key`: AWS secret access key
3. **PostgreSQL credentials** stored in Kubernetes Secret named
   `postgresql-secret` with key `password`
4. **S3 bucket** named `exposcholar-backups` (or update `BACKUP_BUCKET`
   environment variable in CronJobs)
5. **AWS CLI** available in backup container images (included in base images)

### Apply Backup CronJobs

```bash
kubectl apply -f infrastructure/backup/backup-cronjob.yaml
```

This creates all four CronJobs in the `exposcholar` namespace.

### Verify CronJob Status

```bash
# List all backup CronJobs
kubectl get cronjob -n exposcholar | grep backup

# Check specific CronJob
kubectl get cronjob postgresql-backup -n exposcholar

# View CronJob details
kubectl describe cronjob postgresql-backup -n exposcholar
```

### Monitor Backup Execution

```bash
# List recent backup jobs
kubectl get jobs -n exposcholar | grep backup

# View job logs
kubectl logs job/postgresql-backup-<timestamp> -n exposcholar

# Check job status
kubectl describe job postgresql-backup-<timestamp> -n exposcholar
```

### List Available Backups

```bash
# PostgreSQL backups
aws s3 ls s3://exposcholar-backups/postgresql/

# Redis backups
aws s3 ls s3://exposcholar-backups/redis/

# Application backups
aws s3 ls s3://exposcholar-backups/application/
```

## Restore Procedures

### Restore PostgreSQL Database

**Prerequisites**:
- Access to the target PostgreSQL instance
- Backup file downloaded from S3 or available locally
- Sufficient disk space for uncompressed backup
- Database credentials

**Using the restore script**:

```bash
# Download backup from S3 (if not already local)
aws s3 cp s3://exposcholar-backups/postgresql/exposcholar-backup-20240115-020000.sql.gz \
  /tmp/backup.sql.gz

# Run restore script
./infrastructure/backup/restore-scripts/restore-postgresql.sh \
  /tmp/backup.sql.gz exposcholar

# Or with environment variables
export POSTGRES_HOST=postgresql-service.exposcholar.svc.cluster.local
export POSTGRES_USER=exposcholar
export POSTGRES_PASSWORD=your-password
./infrastructure/backup/restore-scripts/restore-postgresql.sh \
  /tmp/backup.sql.gz
```

**Manual restore process**:

```bash
# Decompress backup
gunzip backup.sql.gz

# Drop existing database (WARNING: This deletes all current data)
psql -h $POSTGRES_HOST -U $POSTGRES_USER -d postgres -c "DROP DATABASE exposcholar;"

# Create new database
psql -h $POSTGRES_HOST -U $POSTGRES_USER -d postgres -c "CREATE DATABASE exposcholar;"

# Restore from backup
psql -h $POSTGRES_HOST -U $POSTGRES_USER -d exposcholar < backup.sql
```

### Restore Redis Data

**Prerequisites**:
- Access to the target Redis instance
- Backup file downloaded from S3 or available locally
- Redis service temporarily stopped (for clean restore)

**Using the restore script**:

```bash
# Download backup from S3
aws s3 cp s3://exposcholar-backups/redis/redis-backup-20240115-030000.rdb.gz \
  /tmp/backup.rdb.gz

# Run restore script
./infrastructure/backup/restore-scripts/restore-redis.sh \
  /tmp/backup.rdb.gz
```

**Manual restore process**:

```bash
# Decompress backup
gunzip backup.rdb.gz

# Stop Redis service (in Kubernetes)
kubectl scale deployment redis -n exposcholar --replicas=0

# Copy backup file to Redis data directory
kubectl cp backup.rdb exposcholar/redis-pod:/data/dump.rdb

# Restart Redis service
kubectl scale deployment redis -n exposcholar --replicas=1
```

### Restore Application Data

**Prerequisites**:
- Access to the target application data directory
- Backup file downloaded from S3 or available locally
- Sufficient disk space for uncompressed backup

**Restore process**:

```bash
# Download backup from S3
aws s3 cp s3://exposcholar-backups/application/application-backup-20240115-040000.tar.gz \
  /tmp/backup.tar.gz

# Extract to temporary location
mkdir -p /tmp/restore
tar -xzf /tmp/backup.tar.gz -C /tmp/restore

# Copy media files to application directory
# (Adjust paths based on your deployment)
kubectl cp /tmp/restore/media exposcholar/server-pod:/app/media

# Or if using persistent volumes
# Mount the volume and copy files directly
```

## Configuration

### Customize Backup Schedule

Edit `backup-cronjob.yaml` and modify the `schedule` field in the CronJob spec:

```yaml
spec:
  schedule: "0 2 * * *"  # Change to desired schedule (cron format)
```

Cron format: `minute hour day-of-month month day-of-week`

Examples:
- `0 2 * * *`: Daily at 2:00 AM
- `0 */6 * * *`: Every 6 hours
- `0 2 * * 1`: Every Monday at 2:00 AM

### Change Retention Period

Modify the retention logic in the backup scripts within `backup-cronjob.yaml`:

```bash
# Change from 30 days to 60 days
olderThan=$(date -d"60 days ago" +%s)
```

### Update S3 Bucket Name

Modify the `BACKUP_BUCKET` environment variable in each CronJob:

```yaml
env:
- name: BACKUP_BUCKET
  value: "your-backup-bucket-name"
```

### Configure AWS Region

Update the `AWS_DEFAULT_REGION` environment variable:

```yaml
env:
- name: AWS_DEFAULT_REGION
  value: "us-east-1"  # Change to your preferred region
```

## Monitoring and Alerting

### Check Backup Success

```bash
# View recent backup job status
kubectl get jobs -n exposcholar --sort-by=.metadata.creationTimestamp | tail -5

# Check for failed jobs
kubectl get jobs -n exposcholar | grep -i failed

# View job logs for errors
kubectl logs job/postgresql-backup-<timestamp> -n exposcholar | grep -i error
```

### Set Up Alerts

Configure Prometheus alerts to monitor backup job failures:

```yaml
- alert: BackupJobFailed
  expr: kube_job_status_failed{job_name=~".*backup.*"} > 0
  for: 5m
  labels:
    severity: warning
  annotations:
    summary: "Backup job failed"
    description: "Backup job {{ $labels.job_name }} has failed"
```

### Verify Backup Integrity

The disaster recovery test CronJob automatically validates backups weekly. To
run a manual test:

```bash
# Trigger disaster recovery test manually
kubectl create job --from=cronjob/disaster-recovery-test \
  disaster-recovery-test-manual -n exposcholar

# Check test results
kubectl logs job/disaster-recovery-test-manual -n exposcholar
```

## Troubleshooting

### Backup Jobs Not Running

**Symptoms**: CronJobs exist but no jobs are being created.

**Solutions**:
- Verify CronJob is enabled: `kubectl get cronjob -n exposcholar`
- Check CronJob schedule is valid: Review cron syntax
- Verify Kubernetes controller manager is running
- Check for resource constraints preventing job creation

### Backup Upload Failures

**Symptoms**: Jobs run but fail during S3 upload.

**Solutions**:
- Verify AWS credentials in Secret: `kubectl get secret aws-secret -n exposcholar`
- Check S3 bucket permissions: Ensure IAM policy allows `s3:PutObject`
- Verify network connectivity: Test S3 access from cluster
- Review job logs for specific error messages

### Backup Files Not Found in S3

**Symptoms**: Jobs complete successfully but files are missing in S3.

**Solutions**:
- Verify correct S3 bucket name in environment variables
- Check S3 bucket region matches `AWS_DEFAULT_REGION`
- Review S3 bucket lifecycle policies that might delete files
- Verify backup file naming matches expected pattern

### Restore Script Failures

**Symptoms**: Restore script exits with errors.

**Solutions**:
- Verify backup file is not corrupted: Test decompression manually
- Check database/Redis connectivity and credentials
- Ensure sufficient disk space for uncompressed backup
- Review script logs for specific error messages
- Verify backup file format matches expected format

### High Backup Storage Costs

**Symptoms**: S3 storage costs are higher than expected.

**Solutions**:
- Review retention policies: Reduce retention period if appropriate
- Verify old backups are being deleted: Check S3 bucket contents
- Consider S3 storage class: Move old backups to Glacier for cost savings
- Review backup frequency: Reduce frequency if daily backups are excessive

## Best Practices

### Backup Strategy

1. **Test restores regularly**: The disaster recovery test CronJob runs weekly,
   but also perform full restore tests quarterly in a non-production
   environment.

2. **Monitor backup success**: Set up alerts for failed backup jobs and review
   backup logs regularly.

3. **Document restore procedures**: Maintain detailed runbooks for restore
   operations, including estimated time and required resources.

4. **Version backup procedures**: Keep backup and restore scripts in version
   control and document changes.

5. **Encrypt backups**: Consider enabling S3 server-side encryption for backup
   files containing sensitive data.

### Security Considerations

1. **Protect AWS credentials**: Store AWS access keys in Kubernetes Secrets,
   never in code or configuration files.

2. **Use IAM roles**: When possible, use IAM roles for service accounts instead
   of access keys.

3. **Limit S3 permissions**: Grant only the minimum required S3 permissions
   (PutObject, GetObject, ListBucket, DeleteObject) to backup service accounts.

4. **Encrypt backups**: Enable S3 server-side encryption (SSE-S3 or SSE-KMS)
   for backup files.

5. **Audit backup access**: Enable S3 access logging and CloudTrail to monitor
   who accesses backup files.

### Performance Optimization

1. **Schedule during low traffic**: Backups run during low-traffic hours (2-4
   AM) to minimize impact on production workloads.

2. **Use compression**: All backups are compressed with gzip to reduce storage
   and transfer costs.

3. **Parallel backups**: Different components are backed up at different times
   to avoid resource contention.

4. **Monitor backup duration**: Track backup job execution time and adjust
   resource limits if backups take too long.

## Additional Resources

- **Kubernetes CronJobs**: https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/
- **PostgreSQL Backup**: https://www.postgresql.org/docs/current/backup.html
- **Redis Persistence**: https://redis.io/docs/management/persistence/
- **AWS S3 Documentation**: https://docs.aws.amazon.com/s3/
- **Disaster Recovery Planning**: https://kubernetes.io/docs/tasks/administer-cluster/disaster-recovery/

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.

