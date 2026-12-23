# OpenTelemetry browser monitoring with a Collector gateway

This example demonstrates how to send OpenTelemetry data from a web application
to New Relic without exposing your license key in the browser.

The New Relic OTLP endpoint requires a license key, which is a private key.
Anyone can read code that runs in a browser, so the web application sends its
telemetry to a gateway you operate instead. The gateway's Collector adds the
license key and forwards the data to New Relic.

```
Browser (OpenTelemetry Browser SDK)  →  gateway (NGINX)  →  Collector  →  New Relic OTLP endpoint
            no key                       rate limits         adds key
```

See [OpenTelemetry browser monitoring](https://docs.newrelic.com/docs/opentelemetry/get-started/browser-monitoring/opentelemetry-browser-intro/)
for more information.

> [!NOTE]
> OpenTelemetry browser instrumentation is
> [experimental](https://opentelemetry.io/docs/languages/js/getting-started/browser/).
> This example uses the
> [OpenTelemetry Browser SDK and instrumentations](https://github.com/open-telemetry/opentelemetry-browser),
> which may include breaking changes in new releases.

## Requirements

* [Docker](https://docs.docker.com/get-docker/) with Docker Compose
* [A New Relic account](https://one.newrelic.com/)
* [A New Relic license key](https://docs.newrelic.com/docs/apis/intro-apis/new-relic-api-keys/#license-key)

## Run

1. Set the following environment variables:

   * `NEW_RELIC_API_KEY=<your_license_key>`
     * Replace `<your_license_key>` with your [Account License Key](https://one.newrelic.com/launcher/api-keys-ui.launcher).
   * Optional: `NEW_RELIC_OTLP_ENDPOINT=<otlp_endpoint>`
     * Defaults to `https://otlp.nr-data.net`. Set it if your account uses a
       different region. See
       [OTLP endpoint configuration](https://docs.newrelic.com/docs/opentelemetry/best-practices/opentelemetry-otlp/#configure-endpoint-port-protocol).
       Use an HTTPS endpoint without the `:4317` gRPC port, because the
       Collector exports with OTLP/HTTP.

2. Start the example:

   ```shell
   docker compose up --build
   ```

3. Open [http://localhost:8080](http://localhost:8080) and click the buttons to
   generate a fetch request, an error, and a console warning. Loading the page
   also records navigation timing and web vitals.

4. Stop the example with `Ctrl+C`, then remove the containers:

   ```shell
   docker compose down
   ```

## View your data in New Relic

The data appears under the service name `browser-example`.

* Spans for fetch requests are stored as `Span` data.
* Browser events such as navigation timing, web vitals, user actions, errors,
  and console messages are stored as `Log` data. The event name is in the
  `event.name` attribute.

Run these queries in the [query builder](https://one.newrelic.com/data-exploration):

```sql
FROM Span SELECT * WHERE service.name = 'browser-example' SINCE 30 minutes ago
```

```sql
FROM Log SELECT count(*) WHERE service.name = 'browser-example' FACET event.name SINCE 30 minutes ago
```

## How it works

### Web application

[`app/src/otel.js`](./app/src/otel.js) starts the
[OpenTelemetry Browser SDK](https://github.com/open-telemetry/opentelemetry-browser/tree/main/packages/sdk)
before the rest of the page loads. It enables these instrumentations:

* Document load and fetch: create a span for the page load and for each `fetch` request.
* Navigation timing, web vitals, user actions, errors, and console: emit
  browser events as OpenTelemetry log records.

It also adds a `session.id` to all spans and log records, and detects browser
resource attributes such as the user agent.

The SDK exports OTLP/HTTP to the gateway at `http://localhost:4318`. It doesn't
set an `api-key` header. The gateway URL is set at build time with the
`VITE_OTLP_GATEWAY_URL` build argument in
[`docker-compose.yaml`](./docker-compose.yaml).

### Gateway

The [gateway](./gateway/nginx.conf) is an NGINX reverse proxy, and it's the only
component browsers can reach. Your end users' browsers need to reach the
gateway, so in production it's on the public internet. Treat everything it
receives as untrusted. The gateway:

* Accepts only requests to `/v1/traces` and `/v1/logs`, including the CORS
  preflight requests browsers send first, and returns `404` for everything
  else.
* Limits each client IP address to 10 requests per second, with a burst of 20.
* Rejects request bodies over 1 MB.

In production, also terminate TLS at the gateway.

### Collector

The [Collector](./otel-config.yaml) isn't published to the host. Only the
gateway can reach it. It's configured with the following components.

#### Receivers

* The [OTLP receiver](https://github.com/open-telemetry/opentelemetry-collector/tree/main/receiver/otlpreceiver).
  This receiver accepts OTLP/HTTP on port `4318`. Its `cors` setting allows
  requests from the web application's origin, `http://localhost:8080`. Replace
  it with your web application's origins.

#### Processors

* The [Memory limiter processor](https://github.com/open-telemetry/opentelemetry-collector/tree/main/processor/memorylimiterprocessor).
  This processor protects the Collector from running out of memory.
* The [Filter processor](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/processor/filterprocessor).
  This processor drops spans and log records whose `service.name` isn't
  `browser-example`. Because the gateway is public, anyone can send data to it,
  and this keeps unexpected data out of your account.
* The [Transform processor](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/processor/transformprocessor).
  This processor truncates attributes to New Relic's
  [attribute length limits](https://docs.newrelic.com/docs/opentelemetry/best-practices/opentelemetry-otlp/#attribute-limits).
* The [Batch processor](https://github.com/open-telemetry/opentelemetry-collector/tree/main/processor/batchprocessor).
  This processor batches data before export.

#### Exporters

* The [OTLP HTTP exporter](https://github.com/open-telemetry/opentelemetry-collector/tree/main/exporter/otlphttpexporter).
  This exporter sends data to New Relic and adds your license key in the
  `api-key` header.
* The [Debug exporter](https://github.com/open-telemetry/opentelemetry-collector/tree/main/exporter/debugexporter).
  This exporter logs a summary of the data the Collector processes. It can be
  useful for troubleshooting.
