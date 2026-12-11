# syntax=docker/dockerfile:1

FROM ruby:3.4.5 as base

WORKDIR /usr/src/app

COPY . .

# Test and lint gems are only needed outside the runtime image.
ENV BUNDLE_WITHOUT="development:test"

RUN bundle install

EXPOSE 8080

CMD bundle exec puma
