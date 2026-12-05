# Security policy

## Supported versions

Only the latest release gets security fixes. Dowey updates itself, so the
fix reaches people as a normal update.

## Reporting a vulnerability

Please report it privately, not in a public issue: open the
[Security tab](https://github.com/aarontran321/dowey/security) of this
repository and choose **Report a vulnerability**.

Include what you found, the Dowey and macOS versions, and the steps to
reproduce it. You'll get a reply within a week. Once a fix is released, the
report can be made public, with credit to you if you want it.

## What counts

Dowey holds Accessibility and Input Monitoring access and replaces itself
when it updates, so these matter most:

- Anything that gets Dowey to install an update not signed by its developer.
- Anything that lets another process use Dowey's Accessibility or Input
  Monitoring access.
- Dowey recording, keeping or sending keystrokes or other personal data.
- Network requests other than the update check described in the
  [README](README.md#security-and-privacy).
