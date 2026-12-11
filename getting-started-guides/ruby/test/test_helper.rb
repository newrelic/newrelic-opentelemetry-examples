# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  enable_coverage :branch
  minimum_coverage line: 90, branch: 90
  add_filter '/test/'
end

ENV['RACK_ENV'] = 'test'
ENV['OTEL_SERVICE_NAME'] ||= 'getting-started-ruby'
# Keep tests hermetic: never export to a real endpoint. In-memory exporters are attached below.
ENV['OTEL_TRACES_EXPORTER'] = 'none'
ENV['OTEL_METRICS_EXPORTER'] = 'none'
ENV['OTEL_LOGS_EXPORTER'] = 'none'

require 'minitest/autorun'
require 'rack/test'
# Must load before opentelemetry.rb so Sinatra instrumentation installs (config.ru uses Bundler.require).
require 'sinatra/base'

require_relative '../opentelemetry'
require_relative '../app'

module TelemetryHelper
  SPAN_EXPORTER = OpenTelemetry::SDK::Trace::Export::InMemorySpanExporter.new
  METRIC_READER = OpenTelemetry::SDK::Metrics::Export::InMemoryMetricPullExporter.new
  LOG_EXPORTER = OpenTelemetry::SDK::Logs::Export::InMemoryLogRecordExporter.new

  OpenTelemetry.tracer_provider.add_span_processor(
    OpenTelemetry::SDK::Trace::Export::SimpleSpanProcessor.new(SPAN_EXPORTER)
  )
  OpenTelemetry.meter_provider.add_metric_reader(METRIC_READER)
  OpenTelemetry.logger_provider.add_log_record_processor(
    OpenTelemetry::SDK::Logs::Export::SimpleLogRecordProcessor.new(LOG_EXPORTER)
  )

  def setup
    super
    SPAN_EXPORTER.reset
    LOG_EXPORTER.reset
  end

  def spans
    SPAN_EXPORTER.finished_spans
  end

  def fibonacci_span
    spans.find { |s| s.name == 'fibonacci' }
  end

  def logs
    LOG_EXPORTER.emitted_log_records
  end

  # Cumulative total of fibonacci.invocations for the given fibonacci.valid.n value (nil if unrecorded).
  def invocation_count(valid)
    METRIC_READER.pull
    snapshots = METRIC_READER.metric_snapshots.select { |m| m.name == 'fibonacci.invocations' }
    snapshots.last&.data_points&.find { |dp| dp.attributes['fibonacci.valid.n'] == valid }&.value.to_i
  end

  def invocation_metric
    METRIC_READER.pull
    METRIC_READER.metric_snapshots.find { |m| m.name == 'fibonacci.invocations' }
  end
end
