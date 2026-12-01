# imbot-assets

Prebuilt third-party programs that the Imbot desktop app downloads on demand. Each release pins one program; the app
checks the sha256 of every file before using it.

## espeak-ng 1.52.0 (macOS, universal)

The Darija voice turns Arabic script into phonemes with [espeak-ng](https://github.com/espeak-ng/espeak-ng) before the
voice model speaks them. Imbot runs espeak-ng as a separate program; it is not linked into the app.

- `espeak-ng-1.52.0-macos-universal.tar.gz`: one static binary (arm64 + x86_64, macOS 11+, no audio output) and its
  compiled `espeak-ng-data`, built unmodified from the upstream 1.52.0 source by `scripts/build-espeak-ng.sh`.
- `espeak-ng-1.52.0-source.tar.gz`: the exact source the binary was built from.

espeak-ng is licensed under the GNU General Public License v3 or later. The licence (`COPYING`) and the source location
(`SOURCE.txt`) are inside the archive, and the complete corresponding source is attached to the same release.

To rebuild and check the checksum yourself:

```sh
SOURCE_TARBALL=espeak-ng-1.52.0-source.tar.gz scripts/build-espeak-ng.sh out/
```
