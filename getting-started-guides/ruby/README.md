# Getting Started Guide - Ruby

This is a simple application instrumented with [OpenTelemetry Ruby](https://github.com/open-telemetry/opentelemetry-ruby).
It demonstrates how to configure OpenTelemetry Ruby to send data to New Relic.

## Requirements

* [Ruby 3.4.5](https://www.ruby-lang.org/en)
* [A New Relic account](https://one.newrelic.com/)
* [A New Relic license key](https://docs.newrelic.com/docs/apis/intro-apis/new-relic-api-keys/#license-key)

## Running the application

1. Set the following environment variables to configure OpenTelemetry to send
   data to New Relic:

    ```shell
    export OTEL_SERVICE_NAME=getting-started-ruby
    export OTEL_RESOURCE_ATTRIBUTES=service.instance.id=123
    export OTEL_EXPORTER_OTLP_ENDPOINT=https://otlp.nr-data.net
    export OTEL_EXPORTER_OTLP_HEADERS=api-key=<your_license_key>
    export OTEL_ATTRIBUTE_VALUE_LENGTH_LIMIT=4095
    export OTEL_EXPORTER_OTLP_COMPRESSION=gzip
    export OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
    export OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE=DELTA
    ```

    * If your account is based in the EU, set the endpoint to: [https://otlp.eu01.nr-data.net](https://otlp.eu01.nr-data.net)

2. Run the following command to install dependencies:

    ```shell
    bundle install
    ```

3. Run the application with the following command and open
   [http://localhost:8080/fibonacci?n=1](http://localhost:8080/fibonacci?n=1)
   in your web browser to ensure it is working.

    ```shell
    bundle exec puma
    ```

4. Experiment with providing different values for `n` in the query string.
   Valid values are between 1 and 90. Values outside this range cause an error
   which will show up in New Relic.

## Running the tests

The tests use [Minitest](https://github.com/minitest/minitest) and
[Rack::Test](https://github.com/rack/rack-test), and verify the behavior
described in the
[demo app specification](../demo-app-specification.md): the `/fibonacci`
responses, and the spans, metrics, and logs the app emits. Telemetry is
captured with in-memory exporters, so no New Relic account or license key is
needed.

1. Install dependencies, including the development and test gems:

    ```shell
    bundle install
    ```

2. Run the tests:

    ```shell
    bundle exec rake test
    ```

    A [SimpleCov](https://github.com/simplecov-ruby/simplecov) coverage report
    is written to `coverage/index.html`. The run fails if line or branch
    coverage drops below 90%, as configured in `test/test_helper.rb`.

3. To run a single test file:

    ```shell
    bundle exec ruby -Itest test/app_test.rb
    ```

## Linting

Lint the code with [RuboCop](https://rubocop.org/), configured in
`.rubocop.yml`:

```shell
bundle exec rubocop
```

Add `-a` to automatically fix safe offenses.

The tests and RuboCop also run on every pull request in GitHub Actions
(`.github/workflows/ruby.yml`).
