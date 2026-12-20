# Security Policy

## Supported versions

Only the latest release (the version in [`VERSION`](./VERSION)) and the `master` branch receive fixes.
This repository holds Ollama Modelfiles, prompts and helper scripts; it contains no server and no
credentials. The ChipSutra application has its own
[security policy](https://github.com/sriharshaduppalli/ChipSutra/security/policy).

## Reporting a vulnerability

Please **do not** open a public issue for an exploitable problem.

- Use GitHub's private reporting: **Security > Report a vulnerability** on this repository, or
- email **verification@chipsutra.ai**.

Include what you found, how to reproduce it, and which file or script is affected. We aim to
acknowledge a report within **5 business days**.

## What counts as a vulnerability here

- A script that runs unexpected commands, downloads from an unexpected place, or writes outside the repo.
- A committed secret, token or personal path.
- A prompt or Modelfile change that makes a model leak data it was given.

Model quality problems (wrong SystemVerilog, weak answers) are normal bugs: open a regular issue.

## Do not post

Proprietary RTL, customer data, or logs that contain credentials. A minimal module that reproduces
the problem is enough.
