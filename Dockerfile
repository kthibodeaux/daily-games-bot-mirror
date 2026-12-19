FROM ruby:4.0-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends tzdata \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY bot.rb .

# Mount config at runtime: -v /path/to/config.yaml:/app/config.yaml:ro

ENTRYPOINT ["ruby", "bot.rb"]
