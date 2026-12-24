# Build from the repository root:
#   docker build -f apps/server/Dockerfile -t ard-server:dev .

FROM dart:3.14.4 AS build
WORKDIR /src

# The real workspace contains Flutter apps, which a plain Dart image can't resolve. This
# one lists only what the server needs. pubspec.lock still pins the same versions.
RUN printf '%s\n' \
      'name: ard_server_image' \
      'publish_to: none' \
      'environment:' \
      '  sdk: ^3.14.0' \
      'workspace:' \
      '  - packages/protocol' \
      '  - apps/server' > pubspec.yaml
COPY pubspec.lock ./
COPY packages/protocol/pubspec.yaml packages/protocol/
COPY apps/server/pubspec.yaml apps/server/
RUN cp pubspec.lock /tmp/before.lock \
 && dart pub get \
 # Fail when a version differs from the lock file the tests ran with.
 && versions() { awk '/^  [a-z0-9_]+:$/ {name=$1} /^    version:/ {print name $2}' "$1" | sort; } \
 && versions pubspec.lock > /tmp/after && versions /tmp/before.lock > /tmp/before \
 && test -s /tmp/after && test -z "$(comm -23 /tmp/after /tmp/before)"

COPY packages/protocol/lib packages/protocol/lib
COPY apps/server/lib apps/server/lib
COPY apps/server/bin apps/server/bin
RUN dart compile exe apps/server/bin/server.dart -o /server

# /runtime/ holds only the system libraries that a compiled Dart program needs: no shell,
# no package manager.
FROM scratch
LABEL org.opencontainers.image.title="Abdy Remote Desktop server" \
      org.opencontainers.image.source="https://github.com/abdytekin/abdy-remote-desktop"
COPY --from=build /runtime/ /
COPY --from=build /server /app/server
USER 65532:65532
ENV PORT=8080
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
  CMD ["/app/server", "--healthcheck"]
ENTRYPOINT ["/app/server"]
