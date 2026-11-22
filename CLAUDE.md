# path_coverage

- `make all` runs lint, the tests and self-coverage in Docker. It
  must end `coverage: ALLOWED`, with 100% everywhere.
- The gem writes no HTML. It writes `path_coverage.json` and
  `path_coverage.source.json` (`SourceReport`), each checked
  against its schema in `../schemas`.
- Test ids come from TidTest; its alphabet has no i I l o O.
  Grep a new id before using it.
- Release: bump version.rb and test/version_test.rb, commit
  "Release X.Y.Z", then build and push as the memory note
  path-coverage-gem-release says.
