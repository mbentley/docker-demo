# syntax=docker/dockerfile:1
# build stage: resolve deps and compile
FROM golang:1.27-alpine AS build

WORKDIR /build

# download pinned deps first so this layer is cached until go.mod/go.sum change
COPY go.mod go.sum ./
RUN go mod download && go mod verify

# copy source and compile
COPY *.go ./
RUN go build -o /go/bin/app .


# runtime stage: minimal alpine image
FROM mbentley/alpine:latest
LABEL maintainer="Matt Bentley <mbentley@mbentley.net>"

# --link layers don't depend on the layers below them, so they stay cached (and the push can skip them) when the base
#   image changes

# copy binary from build stage
COPY --link --from=build /go/bin/app /app/app

# copy static files, templates, and entrypoint script from build context
COPY --link static /app/static
COPY --link templates /app/templates
COPY --link entrypoint.sh /entrypoint.sh

WORKDIR /app
ENTRYPOINT ["/entrypoint.sh"]
CMD ["/app/app"]