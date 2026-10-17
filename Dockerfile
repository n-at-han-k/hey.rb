FROM ruby:3.4-slim AS build

# Create appuser.
# See https://stackoverflow.com/a/55757473/12429735
ENV USER=appuser
ENV UID=10001
RUN adduser \
    --disabled-password \
    --gecos "" \
    --home "/nonexistent" \
    --shell "/sbin/nologin" \
    --no-create-home \
    --uid "${UID}" \
    "${USER}"

RUN apt-get update && apt-get install -y ca-certificates build-essential \
    && rm -rf /var/lib/apt/lists/*

# Build
WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle config set --local without development \
    && bundle config set --local path /app/vendor/bundle \
    && bundle install
COPY exe ./exe
COPY lib ./lib

###############################################################################
# final stage
#
# Go copies a static binary into scratch. Ruby needs its interpreter and gems,
# so the slim image is the smallest base available.
FROM ruby:3.4-slim
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /etc/passwd /etc/passwd
COPY --from=build /etc/group /etc/group

ARG APPLICATION="hey"
ARG DESCRIPTION="HTTP load generator, ApacheBench (ab) replacement, formerly known as rakyll/boom"
ARG PACKAGE="rakyll/hey"

LABEL org.opencontainers.image.ref.name="${PACKAGE}" \
    org.opencontainers.image.authors="Jaana Dogan <@rakyll>" \
    org.opencontainers.image.documentation="https://github.com/${PACKAGE}/README.md" \
    org.opencontainers.image.description="${DESCRIPTION}" \
    org.opencontainers.image.licenses="Apache 2.0" \
    org.opencontainers.image.source="https://github.com/${PACKAGE}"

WORKDIR /app
COPY --from=build /app /app
ENV BUNDLE_PATH=/app/vendor/bundle BUNDLE_WITHOUT=development
USER appuser:appuser
ENTRYPOINT ["bundle", "exec", "/app/exe/hey"]
