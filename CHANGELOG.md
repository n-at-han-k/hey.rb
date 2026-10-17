# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-10-17

### Added

- Initial release: a file-by-file Ruby port of [rakyll/hey](https://github.com/rakyll/hey),
  built on async-http. Goroutines and channels become `Async` tasks and
  `Async::LimitedQueue`; `net/http` becomes `Async::HTTP::Client`; Go's
  `text/template` output becomes ERB.
- Every flag the Go original accepts: `-n`, `-c`, `-q`, `-z`, `-o`, `-m`, `-H`,
  `-t`, `-A`, `-d`, `-D`, `-T`, `-U`, `-a`, `-x`, `-h2`, `-host`, `-cpus`,
  `-disable-compression`, `-disable-keepalive` and `-disable-redirects`, parsed
  with Go's `flag` semantics.
- Summary and CSV output byte-identical to the Go original's, including its
  `%%` and swapped fastest/slowest quirks, and its `-a` bug. See the README.
- Per-phase request timings (DNS, connection, request write, response wait,
  response read) recovered by instrumenting the endpoint and request body,
  since async-http has no equivalent of `net/http`'s trace hooks. Bodyless
  requests report a request-write time of zero.
- `-cpus` is accepted and ignored, because async runs on a single thread per
  process. `-x` tunnels via HTTP CONNECT, so a proxied run's DNS and connection
  timings are not meaningful.

[Unreleased]: https://github.com/n-at-han-k/hey.rb/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/n-at-han-k/hey.rb/releases/tag/v1.0.0
