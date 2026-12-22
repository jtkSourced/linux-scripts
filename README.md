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

## Git and GitHub commands

Use `git` to commit and push, and `gh` for GitHub itself (login, repositories, pull requests).

Log in once:

```sh
gh auth login
gh auth setup-git
gh auth status
```

Commit and push:

```sh
git status
git diff
git add <files>
git commit -m "Describe the change"
git push
```

Create a private GitHub repository from this folder and push (only if it has no remote yet; commit first):

```sh
gh repo create linux-scripts --private --source=. --push
```

Open a pull request and merge it:

```sh
git switch -c my-change
git add <files>
git commit -m "Describe the change"
git push -u origin my-change
gh pr create --fill
gh pr merge --squash --delete-branch   # merges into main
```

Open the repository in a browser:

```sh
gh repo view --web
```

## Requirements

- bash
- `smartmontools` (`diskhealth.sh`)
- `ntfs-3g` / `ntfsprogs` (`fix-data-mount.sh`, NTFS checks)
- `watch` from procps (`watch.sh`)

## Notes

`ntfsfix` does not repair corrupted MFT records. If a volume stays read-only, boot Windows, disable Fast Startup (`powercfg /h off`), run `chkdsk /f`, then shut down fully.
