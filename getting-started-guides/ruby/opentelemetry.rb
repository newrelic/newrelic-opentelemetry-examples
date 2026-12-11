# frozen_string_literal: true

require 'opentelemetry/sdk'
require 'opentelemetry-metrics-sdk'
require 'opentelemetry-logs-sdk'
require 'opentelemetry/exporter/otlp'
require 'opentelemetry/exporter/otlp_metrics'
require 'opentelemetry/exporter/otlp_logs'
require 'opentelemetry/instrumentation/all'

# See README for configuration performed using standard OTEL_* environment variables.
OpenTelemetry::SDK.configure do |c|
  c.use 'OpenTelemetry::Instrumentation::Sinatra'
  c.use 'OpenTelemetry::Instrumentation::Rack'
  c.use 'OpenTelemetry::Instrumentation::Net::HTTP'
  c.use 'OpenTelemetry::Instrumentation::Logger'
end

APP_TRACER = OpenTelemetry.tracer_provider.tracer('AppTracer')
APP_METER = OpenTelemetry.meter_provider.meter('AppMeter')
APP_LOGGER = OpenTelemetry.logger_provider.logger(name: 'AppLogger')

INVOCATIONS_COUNTER = APP_METER.create_counter(
  'fibonacci.invocations',
  description: 'Measures the number of times the fibonacci method is invoked.'
)
