## moov/tarsnap

This directory holds a Dockerfile for a Tarsnap client image.

Build the image from the root of this repository:

```
$ cd images/tarsnap && make docker
```

The image has no entrypoint. If you run it without a command, it starts the default bash shell. Specify `tarsnap` to run the client. For example, show the Tarsnap version:

```
$ docker run --rm moov/tarsnap:v0.1.0 tarsnap --version
```

There is no published `moov/tarsnap` image on Docker Hub. Build the image locally from this Dockerfile. Do not pull `moov/tarsnap` from Docker Hub.

Renovate updates the Debian base image and the pinned package versions. The Tarsnap package version is read from the Trixie index at pkg.tarsnap.com. Keep this image in the usual dependency updates.
