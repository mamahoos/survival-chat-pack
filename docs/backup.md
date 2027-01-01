# Backup and restore

Two pieces of state:

| What | Where | How |
|---|---|---|
| Database | `infra-postgres` volume | `infra-postgres/scripts/backup.sh synapse` (`pg_dump -Fc`) |
| Media + signing key + secret files | volume `survival_synapse_data` | `./scripts/backup.sh` → `backups/media_*.tgz` |

`./scripts/backup.sh` runs both.

## Restore

```bash
# dump file lives in infra-postgres/backups/daily/
./scripts/restore.sh synapse_YYYYMMDD_HHMMSS.dump backups/media_YYYYMMDD_HHMMSS.tgz
```

Restore uses `pg_restore --clean --if-exists` (destructive to objects in the target DB). The database must already exist (`./scripts/bootstrap-db.sh`).

Synapse is stopped while media is unpacked, then started again. Volumes are not deleted.
