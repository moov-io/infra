## moov/fsftp

**NOTE**: This Docker image is **not** designed for production use. Please use a production grade FTP server!

`moov/fsftp` is a Docker image for running an FTP server with a filesystem backend. We bundle this in an image because the same test library is used in some of our applications. It is based on [goftp/server](https://github.com/goftp/server/tree/master/exampleftpd)'s example FTP server.

```
$ docker run --rm moov/fsftp:v0.2.2 -help
Usage of /bin/fsftp:
  -host string
    	TCP address to listen on (default "localhost")
  -pass string
    	Password for login (default "123456")
  -passive-ports string
    	Passive TCP port range to listen on (example: 30000-30009)
  -port int
    	TCP port to listen on (default 2121)
  -root string
    	Directory to serve files
  -user string
    	Username for login (default "admin")
```

To serve a local directory, set `-host 0.0.0.0` so the server accepts connections from outside the container:

```
$ mkdir -p /tmp/ftpdata
$ docker run --rm -p 2121:2121 -p 30000-30009:30000-30009 -v /tmp/ftpdata:/data moov/fsftp:v0.2.2 -host 0.0.0.0 -root /data -passive-ports 30000-30009
```

Use the passive ports as shown above. Publishing only port 2121 can cause commands in passive mode, such as `LIST`, to fail with a connection error. The server response to `PASV` contains the IP address of the container. On Docker Desktop for macOS, use a client that supports `EPSV`, such as curl: `curl --list-only ftp://admin:123456@127.0.0.1:2121/`.

The default username is `admin` and the default password is `123456`.

### Build the image locally

The published Docker Hub images can be older than this repository: `moov/fsftp:v0.2.2` was published in 2023 and `moov/fsftp:latest` was published in 2019. Build the image locally to use the current source code. `make release` pushes only the version tag and does not update `latest`.

Run these commands from the root of this repository:

```
$ cd images/fsftp
$ docker build -t fsftp-local .
$ mkdir -p /tmp/ftpdata
$ docker run --rm -p 2121:2121 -p 30000-30009:30000-30009 -v /tmp/ftpdata:/data fsftp-local -host 0.0.0.0 -root /data -passive-ports 30000-30009
```

You can also run `make docker` in `images/fsftp`. This builds the image and tags it locally as `moov/fsftp:v0.2.2` and `moov/fsftp:latest`. A subsequent `docker run` with either name uses the local image.
