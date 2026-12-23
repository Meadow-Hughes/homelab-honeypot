# homelab-honeypot

This is an internet-facing SSH and Telnet honeypot built to observe the traffic that reaches an exposed server on the internet. The project covers VPS provisioning and hardening, configuring Cowrie to appear and behave more like a plausible Linux system, collecting malware-download data and analysing the activity seen by the honeypot.

## What it does

- Runs [Cowrie](https://github.com/cowrie/cowrie) in Docker on an Oracle Cloud Always Free VPS.
- Exposes SSH on port 22 and Telnet on port 23, while keeping VPS administration on a seperate 2222 SSH port.
- Uses a customised hostname, system information, SSH banner, login behaviour and filesystem contents to present a more consistent fake Linux system.
- Records connection attempts, login attempts, commands and download activity in JSON logs.
- Captures files downloaded through the honeypot for offline identification and analysis.
- Uses a Bash script and jq to summarise activity in the Cowrie logs.

The honeypot is deliberately hosted outside my home network. It does not require port forwarding through my home router, and its traffic and collected malware samples remain separate from my other home-lab services (https://github.com/Meadow-Hughes/homelab-network-security), stored on the VPS.


## Why build it?

I wanted to see for myself the kind of traffic that internet-facing servers attract.
The project also provides practical experience with Linux administration, firewall rules, Docker, log analysis and malware handling.

## Setup

See [docs/setup.md] for the build process, including:
- provisioning the VPS.
- Securing the underlying host before exposing the honeypot.
- Installing and configuring Cowrie with Docker.
- Customising the fake system's identity, login behaviour and filesystem.
- Setting up persistant logs and malware-downloads.


## Findings

The honeypot's activity is documented in [docs/findings-log.md]. Entries are dated so that changes in traffic or attacker behaviour can be followed over time.


## Log analysis

The [scripts/cowrie-analyze.sh] script currently summarises the session counts, source IPS, protocols, login attempts, succussful credentials, session durations, commands and download events.

My own test-connection IP is read from a local file and redacted from the report output. That file is kept out of version control.


## Current status

The honeypot is live and collecting traffic. The first recorded 24-hour period contained 136 sessions, followed by a much busier 7,316 sessions the following day. Later activity included post-login commands and captured files associated with Mirai-family and related IoT malware.

These results are observations from this honeypot over the recorded period only.
