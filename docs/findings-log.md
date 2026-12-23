# Findings Log

Dated notes on activity observed by the honeypot. These entries record what appeared in the logs and what I could establish from the the available evidence at the time. My own test-connection IP is redacted from the notes. Raw command output and supporting evidence is kept in `raw-logs/`

## 2026-12-19 - First 24 hours

The first 24 hours produced 136 sessions. Most of the activity looked like automated scanning and credential guessing rather than anything targeted. The most frequently tried usernames were `root`, `admin` and `default`, which are very common choices in automated SSH and IoT-device scans.

Some connections tried usernames or passwords containing non-readable characters, including values such as \xdf\xda\xd3\xd7\xd0 and lghkel\x09. This is consistent with automated tools that send unusual or malformed credential strings, with similar patterns appearing in Mirai-family IoT scanning.

A small number of login attempts succeeded using credentials deliberately allowed by my Cowrie configuration:
- root:toor
- root:password
- root:password123
- admin:password

These successful logins were expected because the credentials had been added to the honeypot's curated login database.

There was no clear evidence of targeted or manually operated activity during this period as the traffic was consistent with general internet scanning.

**Update** Some commands recorded on this first day, including `whoami`, `uname -a`, `hostname`, `ifconfig`, `cat /etc/passwd`, `cat /etc/os-release` and `ssh -V`, were my own tests of the honeypot's settings, they were not commands entered by external attackers.


## 2026-12-20 - Second day: first real post-login activity

The second 24-hour period was significantly busier, with 7,316 sessions compared with 136 on the first day. One source IP with the address 62.99.5.57 accounted for more than half of the total sessions.

This large increase in traffic is not necessarily evidence that the honeypot was being specifically targeted. It is consistent with an exposed SSH service being picked up by automated scanning and botnet activity.

The most interesting change was the appearance of commands after successful login attempts, with one command sequence looking like an automated Linux or IoT malware installation routine.

## Attempted payload placement and execution

The activity attempted to write a file named `0` to several locations, including:
- `/tmp/0`
- `/var/0`
- `/dev/shm/0`
- `/etc/0`
- `/root/0`
It then attempted to change the file's permissions, execute it and remove it.

## Use of BusyBox

The commands made repeated use of /bin/busybox. BusyBox combines many common Linux utilities into a single executable and is widely used on embedded systems and IoT devices, such as routers or smart TVs. Its presence is consistent with malware designed to work across a range of relatively small Linux-based devices.

**Repeated logins from one source**
The IP 103.153.68.126 repeatedly logged in using the credentials root:admin, approximately every four minutes throughout the day. The regular timing suggests automated repeat activity.

## Download capture preperation

I added a host-mounted directory for Cowrie downloads so that files retrieved through the honeypot could be retained as samples for later analysis. The intention was to preserve the samples even if the Docker container was recreated. The capture directory was configured with a 10 MB per-file limit. No downloaded samples had been captured as of the time this entry was written.


## 2026-12-22 - Malware capture analysis

The download directory initially had a permissions mismatch. The host directory was not writable by the user running Cowrie inside the container. I corrected the ownership and permissions and restarted the container. After that change, files began appearing in the capture directory.

The download logs recorded several thousand download events, with repeated downloads of the same files. The original notes contain two different figures for the number of unique files: 90 unique hashes in the findings, and 58 captured files in the raw analysis. For now I am keeping them as seperate figures until I figure out why they are different.

# File identification

I used `file` to identify the captured files and sha256sum to generate hashes, nothing in the download directory was actually executed.

The raw analysis recorded:
- 51 ELF 32-bit executables.
- 3 POSIX shell scripts.
- A small number of files that could not be identified cleanly, including a very short file, an unrecognised data file and files with ELF-header reading problems.
- 1 file that could not be read because of local permissions issue.

The ELF executables included ARM and MIPS variants, with both big-endian and little-endian MIPS files. This range is consistent with malware compiled for different embedded and IoT device architectures.

## Shell scripts

Three captured shell scripts were examined and they all followed a similar sequence:
1. Remove files left over from earlier activity.
2. Download architecture-specific binaries from 103.153.68.126.
3. Change the downloaded files' permissions to make them executable.
4. Attempt to run each downloaded binary with telnet as an argument.

The scripts used different download utilities such as: BusyBox wget, BusyBox ftpget and curl.

## VirusTotal lookups

I generated SHA-256 hashes and queried VirusTotal's API using those hashes. The lookups were read-only and I did not upload any of the captured files.

The raw analysis records 58 files in this collection, of which 57 could be checked. Approximately half of the analysed samples received Mirai-related or similar IoT malware labels from multiple vendors. Labels included miraidown, miraidownloader, gafgyt and mpslbot. Other samples received more generic and broad classifications.

These results support an association with Mirai-family and related IoT malware. However, antivirus vendor labels are not definitive proof of a sample's family or behaviour. Seven of the 57 checked samples had zero or very few detections, and Several files also had unusual or incomplete file-identification results. One file remained unreadable because of a permissions issue on the VPS and could not be hashed or checked.


## Current interpretation

The command logs and captured scripts provide evidence of automated IoT-style malware activity. The scripts attempt to retrieve and launch architecture-specific binary files, and the VirusTotal results associate a number of the captured samples as being Mirai-family and related malware.

The source 103.153.68.126 appears in both the repeated login activity and the download URLs in the captured scripts. This links the observed activity to the same address, although its precise role in the malware infrastructure has not been established yet.
