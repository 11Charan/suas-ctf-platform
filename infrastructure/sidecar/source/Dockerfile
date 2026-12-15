
FROM golang:1.27-alpine AS golang-builder

RUN apk add --no-cache m4 make

RUN addgroup -S sidecar && adduser -S sidecar -G sidecar

WORKDIR /src/app
COPY --chown=sidecar:sidecar . .

RUN make rules/rules.json
RUN go mod download
RUN go build -o sidecar .

FROM scratch

COPY --from=golang-builder /src/app/sidecar /sidecar
COPY --from=golang-builder /etc/passwd /etc/passwd
COPY --from=golang-builder /src/app/rules/rules.json /rules/rules.json

USER sidecar

EXPOSE 8080

CMD ["/sidecar"]