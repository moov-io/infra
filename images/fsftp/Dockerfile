FROM golang:1.27-alpine AS builder
RUN apk add -U git ca-certificates
WORKDIR /go/src/github.com/moov-io/fsftp/
ENV CGO_ENABLED=0
COPY go.mod go.sum ./
RUN go mod download
COPY main.go main.go
RUN go build -o /go/bin/fsftp main.go

FROM scratch
LABEL maintainer="Moov <oss@moov.io>"
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=builder /go/bin/fsftp /bin/fsftp
EXPOSE 2121
ENTRYPOINT ["/bin/fsftp"]
