# Building MEGAcmd under Alpine Linux

This is a proof of concept for building the MEGAcmd tool on Alpine Linux.
While APK packages exist for older versions, newer versions use **VCPKG** as their build system and cannot be built the same way.

The files are provided as-is. Use them at your own risk.

Archives for **arm64** and **amd64** are automatically built.
The license for these archives is available at `usr/share/licenses/megacmd/` for `tar.gz` and `apk` releases.
This includes the licensing terms of the original MEGA software.

## MEGAcmd Sync Issue
If used fron within a container, certain versions of MEGAcmd (tested from 2.1.1 to 2.7.1) contain a bug that can unexpectedly move your cloud files to the Rubbish bin. This may occur if `mega-sync` is executed immediately after adding a new sync pair while its state is still *Pending*. Recommendation: Avoid calling `mega-sync` immediately after creating a sync and wait a couple of seconds. See details: [https://github.com/meganz/MEGAcmd/issues/1121](https://github.com/meganz/MEGAcmd/issues/1121). Steps to reproduce under Alpine und Ubuntu can be found [here](./test/Testing.md).



## Development

* Build image and start container:
  ```bash
  docker compose up --build -d
  ```
* Start shell in container:
  ```bash
  docker exec -it megacmd-alpine /bin/bash
  ```
* Build MEGAcmd locally. Run this command inside the container:
  ```bash
  bash /scripts/build.sh
  ```
  The build installs MEGAcmd into `/tmp/mega_install` inside the container. The repository is mounted at `/workspace`.
* Start a GitHub release build. Update `build.env`, including `RELEASE_TAG` and `RELEASE_NAME`, then run:
  ```bash
  bash scripts/release.sh --dry-run  # Preview the README changes and release tag
  bash scripts/release.sh            # Commit the changes and push the release tag
  ```



## Usage

* Download and use installation packages `tag.gz`:
  ```bash
  apk add --no-cache fuse gcompat util-linux zstd && \
    VERSION=v2.7.1b1 && \
    BASE_URL=https://github.com/heidrich76/megacmd-alpine/releases/download/$VERSION && \
    wget "$BASE_URL/megacmd_alpine_${VERSION}_$(uname -m).tar.gz" -O /tmp/megacmd.tar.gz && \
    tar -xzf /tmp/megacmd.tar.gz -C / && rm /tmp/megacmd.tar.gz
  ```
* Download and use installation packages `apk`:
  ```bash
  VERSION=v2.7.1b1 && \
    BASE_URL=https://github.com/heidrich76/megacmd-alpine/releases/download/$VERSION && \
    wget "$BASE_URL/megacmd_alpine_${VERSION}_$(uname -m).apk" -O /tmp/megacmd.apk && \
    apk add --no-cache --allow-untrusted /tmp/megacmd.apk
  ```
* Some basic usage:
  * Login: Run `mega-cmd`, type `login <username>`, enter password, and the `exit`
  * In order to use `mega-sync`, machine needs a unique identifier: `uuidgen > /etc/machine-id`
  * Synchronizing folders: Run `mega-sync <local folder> <MEGA folder>`
  * Mount MEGA folder: Run `mega-fuse-add <mount point> <MEGA folder>`
  * Serve MEGA folder via WebDAV: `mega-webdav <MEGA folder> --public` (allows access from outside localhost)
  * [Complete MEGAcmd user guide](https://github.com/meganz/MEGAcmd/blob/master/UserGuide.md)



## Links

* [MEGAcmd source code and build instructions](https://github.com/meganz/MEGAcmd)
* [Existing APK package for older versions](https://pkgs.alpinelinux.org/package/v3.21/community/armhf/megacmd)
* Inspiration from existing Docker containers for older MEGAcmd versions:
  * [GitLab: megacmd-alpine Dockerfile](https://gitlab.com/danielquinn/megacmd-alpine/-/blob/master/Dockerfile?ref_type=heads)
  * [Docker Hub: roinj/megacmd-alpine](https://hub.docker.com/r/roinj/megacmd-alpine)



## Additions to the Original Build Chain

* Created new Dockerfile and build scripts based on Alpine Linux.
* Patched the `freeimage` port overlay and added it to MEGAcmd’s port overlays.
* Patched `/MEGAcmd/src/updater/MegaUpdater.cpp` by adding missing headers required for Alpine.
* Patched `/MEGAcmd/sdk/src/posix/net.cpp` to resolve an issue with a more recent OpenSSL version.
