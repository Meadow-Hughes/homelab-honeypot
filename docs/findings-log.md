# Findings Log

Dated notes of activity I observed from the Cowrie honeypot. These entries record what appeared in the logs and what I could establish at the time. Raw command output, including supporting evidence, is kept in `raw-logs/`.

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

The download directory initially had a permissions mismatch, I corrected the ownership and permissions and restarted the container. After that change, files began appearing in the capture directory.The download logs recorded several thousand download events, with repeated downloads of the same files. The original notes contain two different figures for the number of unique files: 90 unique hashes in the findings, and 58 captured files in the raw analysis. For now I am keeping them as seperate figures until I figure out why they are different.

## File identification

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

## 2026-12-24 - Seven-day analysis and final observations
Over the seven-day period, I observed a total of 21,922 sessions from 971 unique source IP addresses. This provided a much broader picture of the traffic reaching the honeypot than the initial 24-hour and 48-hour traffic observations.

## Overall traffic 
The session breakdown:
- 15,075 SSH sessions (69% of traffic)
- 6,847 Telnet sessions (31% of traffic)
- 21,922 sessions in total.
- 971 unique source IP addresses.

SSH accounted for a large majority of connections, although Telnet also represented a large amount of activity. Both services received repeated automated login attempts.

The most active source was 62.99.5.57, with a total of 4,018 sessions. The second most active was 103.153.68.126, with 3,977 sessions. These two addresses accounted for a significant amount of the recorded activity.

## Login attempts and credentials
The most frequently attempted usernames were:
- root        | 10,851 attempts
- admin       | 2,946 attempts
- user        | 240 attempts
- claude      | 217 attempts
- ubuntu      | 162 attempts
- enable\x00  | 145 attempts

The most frequently attempted passwords included:
- admin     | 3,469 attempts
- 123456    | 1,074 attempts
- password  | 450 attempts
- 1234      | 256 attempts
- 12345678  | 207 attempts
- 12345     | 203 attempts

The results show that common administrative usernames and weak passwords are the most frequently used credentials, although the appearance of `claude` and `enable\x00` shows that attempts aren't only limited to a small list of standard credentials.

## Repeated successful logins from 103.153.68.126

The source IP 103.153.68.126 was responsible for 3,590 successful Cowrie login events using these three credential combinations:
- root:admin      | 1,842 successful logins
- admin:admin     | 1,459 successful logins
- admin:password  | 289 successful logins

The repeated use of these credentials indicates evidence of there being a sustained, automated, login-attempt process against the honeypot.

All ten of the longest recorded sessions were associated with `103.153.68.126`. Six of them were approximately 1,000 seconds long, while the other four were approximately 610 seconds in total. The repeated duration patterns are notable, although the logs do not indicate why the sessions ended at those specific lengths of time.

## Post-login command activity

The command logs from 103.153.68.126 included:
- Attempts to inspect `/proc` and process-related information.
- Commands attempting to identify and terminate processes.
- Repeated attempts to write a file named `0`, to different filesystem locations.
- Attempts to change file permissions, execute the file and then remove it.

The attempted file locations included: /tmp, /var, /var/tmp, /var/run, /dev, /dev/shm, /etc, /mnt, /usr and /boot. I observed the number of attempts declining as the activity moved through different location paths - despite that, this behaviour resembles an activity routine trying multiple locations for payload placement.

## Download activity over the observation period

The overall download analysis recorded:
- 9,672 download events.
- 213 unique file hashes captured.

The captured samples included architecture-specific ELF binaries and shell scripts, with earlier non-executed analysis identifying ARM and MIPS variants. The shell scripts retrieved architecture-specific binaries from 103.153.68.23 using BusyBox, `wget`, BusyBox `ftpget` and `curl`. These scripts were used in an attempt to make the downloaded files executable and launch on the system. 

## Overall interpretation
The seven-day results show that the honeypot received sustained automated activity across both SSH and Telnet. Most of the observed behaviour involved standard credential guessing, but some sources progressed further with repeated successful logins and post-login command activity.

Over the seven-day period, 103.153.68.126 was the most notable source. It generated 3,977 sessions, accounted for 3,590 successful logins, produced the ten longest session durations, and also associated with commands attempting to inspect system processes and place files in multiple locations. The captured shell scripts also referenced this address when retrieving architecture-specific binaries. The captured files and VirusTotal classifications support an association with Mirai-family and related IoT malware.

## Observation period complleted
This concludes the planned seven-day observation period and I consider this honeypot project complete. Further analysis will only be added if new activity of interest is produced, that is worth investigating.



