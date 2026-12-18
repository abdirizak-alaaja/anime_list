# syntax=docker/dockerfile:1

# ---- Stage 1: build the Flutter web bundle ----
FROM debian:bookworm-slim AS build

# Keep in sync with the Flutter version used locally (`flutter --version`).
ARG FLUTTER_VERSION=3.50.3

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN git config --global --add safe.directory /opt/flutter \
    && flutter config --no-analytics --enable-web \
    && flutter precache --web

WORKDIR /app

# Resolve dependencies first so this layer is cached until pubspec changes.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .

# Override to point at a self-hosted Jikan instance:
#   docker build --build-arg JIKAN_BASE_URL=https://api.tenrai.org/v1 .
ARG JIKAN_BASE_URL=https://api.tenrai.org/v1
RUN flutter build web --release --dart-define=JIKAN_BASE_URL=${JIKAN_BASE_URL}

# ---- Stage 2: serve the static bundle with nginx ----
FROM nginx:alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80
