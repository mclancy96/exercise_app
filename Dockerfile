FROM ruby:3.3.6-slim

ENV RAILS_ENV=production \
    BUNDLE_JOBS=4 \
    BUNDLE_RETRY=3 \
    BUNDLE_WITHOUT="development:test"

WORKDIR /rails

RUN apt-get update -qq && apt-get install -y --no-install-recommends \
    build-essential \
    libyaml-dev \
    nodejs \
    npm \
    sqlite3 \
    && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
RUN bundle install && rm -rf ~/.bundle/cache /usr/local/bundle/cache

COPY . .

# Assets need *a* secret to compile; this throwaway value is used only for that one command and is never
# stored in the image. The running container gets its own key (see bin/docker-entrypoint).
RUN SECRET_KEY_BASE_DUMMY=1 bundle exec rails assets:precompile

# Run as an unprivileged user; /rails/storage is where the database and secret key live.
RUN useradd --create-home --uid 1000 rails && mkdir -p /rails/storage /rails/tmp /rails/log \
    && chown -R rails:rails /rails/storage /rails/tmp /rails/log
USER 1000:1000

EXPOSE 3000

ENTRYPOINT ["./bin/docker-entrypoint"]
CMD ["./bin/rails", "server", "-b", "0.0.0.0"]
