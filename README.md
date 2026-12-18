# linux-scripts

Small shell scripts for maintaining and monitoring a Linux machine, including one for dual-boot systems with NTFS data partitions.

## Scripts

| Script | Description |
| --- | --- |
| `fix-data-mount.sh` | Clears the NTFS dirty flag (`ntfsfix -d`) and remounts `/mnt/data1` and `/mnt/data2` read-write. Edit the `VOLUMES` array to match your mount points and devices. |
| `monitor/sysinfo.sh` | System overview: host, CPU, memory, disks, and read-only mounts. |
| `monitor/healthcheck.sh` | Threshold-based health check. Exit code is `0` for OK, `1` for warnings and `2` for critical. `-q` prints only problems. |
| `monitor/diskhealth.sh` | SMART/NVMe drive health and NTFS dirty-flag check. Needs root and `smartmontools`. |
| `monitor/watch.sh` | Live dashboard that reruns `healthcheck.sh` every N seconds (default 5). |

## Usage

```sh
./monitor/sysinfo.sh
./monitor/healthcheck.sh -q
./monitor/watch.sh 10
sudo ./monitor/diskhealth.sh
sudo ./fix-data-mount.sh
```

### Healthcheck thresholds

Override the defaults with environment variables:

```sh
DISK_WARN=80 TEMP_CRIT=90 ./monitor/healthcheck.sh
```

Available: `DISK_WARN` (85), `DISK_CRIT` (95), `MEM_WARN` (90), `SWAP_WARN` (50), `LOAD_FACTOR` (1.5), `TEMP_WARN` (80), `TEMP_CRIT` (95).

## Requirements

- bash
- `smartmontools` (`diskhealth.sh`)
- `ntfs-3g` / `ntfsprogs` (`fix-data-mount.sh`, NTFS checks)
- `watch` from procps (`watch.sh`)

## Notes

`ntfsfix` does not repair corrupted MFT records. If a volume stays read-only, boot Windows, disable Fast Startup (`powercfg /h off`), run `chkdsk /f`, then shut down fully.
