# homelab-honeypot

An internet-facing SSH and Telnet honeypot built to observe the traffic that reaches an exposed server on the internet. The project covers VPS provisioning and hardening, configuring Cowrie to present as a plausible Linux system, collecting downloaded malware files and analysing the activity recorded by the honeypot.

## What it does

- Runs [Cowrie](https://github.com/cowrie/cowrie) in Docker on an Oracle Cloud Always Free VPS.
- Exposes SSH on port 22 and Telnet on port 23, with VPS administration on port 2222.
- Uses a customised hostname, system information, SSH banner, login behaviour and filesystem contents to present as a more consistent fake Linux system.
- Records connection attempts, login attempts, commands and download activity in JSON logs.
- Captures files downloaded through the honeypot for offline identification and analysis.
- Uses a Bash script and jq to summarise activity in the Cowrie logs.

The honeypot is deliberately hosted outside my home network. It does not require port forwarding through my home router, and its traffic and collected samples remain separate from my other home-lab services (https://github.com/Meadow-Hughes/homelab-network-security).


## Observation results

During the seven-day observation period, the honeypot recorded:

- 21,922 sessions.
- 971 unique source IP addresses.
- 15,075 SSH sessions.
- 6,847 Telnet sessions.
- 9,672 download events.
- 213 unique captured file hashes.

See [docs/findings-log.md] for the investigationa and analysis

## Why build it?

I wanted to see for myself the kind of traffic that internet-facing servers attract.
The project also provides practical experience with Linux administration, firewall rules, Docker, log analysis and handling suspicious files.

## Setup

See [docs/setup.md] for the build process, including:
- provisioning the VPS.
- Securing the underlying host before exposing the honeypot.
- Installing and configuring Cowrie with Docker.
- Customising the fake system's identity, login behaviour and filesystem.
- Setting up persistant logs and malware-downloads capture.


## Findings

The honeypot's activity is documented in [docs/findings-log.md]. Entries are dated so that changes in traffic or observed behaviour can be followed over time.


## Log analysis

The [scripts/cowrie-analyze.sh] script summarises the session counts, source IPS, protocols, login attempts, successful credentials, session durations, commands and download events.

My own test-connection IP is read from a local file and redacted from the report output, and that file is kept out of version control.


## Current status

The planned seven-day observation and analysis period is complete. The honeypot remains active, with further investigation planned if new activity produces findings worth documenting, or if I find something interesting.
