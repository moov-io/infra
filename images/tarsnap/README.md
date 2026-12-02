## moov/tarsnap

This directory holds a Dockerfile for a Tarsnap client image.

Build the image from this repository:

```
$ make docker
```

There is no published `moov/tarsnap` image on Docker Hub. Build the image locally from this Dockerfile. Do not pull `moov/tarsnap` from Docker Hub.

Renovate updates the Debian base image and the pinned package versions. The Tarsnap package version is read from the Trixie index at pkg.tarsnap.com. Keep this image in the usual dependency updates.
