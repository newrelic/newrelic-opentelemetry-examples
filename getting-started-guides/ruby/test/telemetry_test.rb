# frozen_string_literal: true

require_relative 'test_helper'

# Spec section 5: traces, metrics and logs emitted by the application.
class TelemetryTest < Minitest::Test
  include Rack::Test::Methods
  include TelemetryHelper

  def app
    App
  end

  # --- Traces ---

  def test_root_span_is_emitted_by_instrumentation_with_fibonacci_child
    get '/fibonacci', n: 5

    root = spans.find { |s| s.name == 'GET /fibonacci' }
    refute_nil root, 'expected a root span from Sinatra/Rack instrumentation'
    assert_equal :server, root.kind
    assert_equal OpenTelemetry::Trace::INVALID_SPAN_ID, root.parent_span_id
    assert_equal root.span_id, fibonacci_span.parent_span_id
    assert_equal root.trace_id, fibonacci_span.trace_id
  end

  def test_fibonacci_span_for_valid_input
    get '/fibonacci', n: 10

    span = fibonacci_span
    assert_equal :internal, span.kind
    assert_equal 10, span.attributes['fibonacci.n']
    assert_equal 55, span.attributes['fibonacci.result']
    refute_equal OpenTelemetry::Trace::Status::ERROR, span.status.code
    assert_empty span.events.to_a
  end

  def test_fibonacci_span_for_invalid_input
    get '/fibonacci', n: 91

    span = fibonacci_span
    assert_equal :internal, span.kind
    assert_equal OpenTelemetry::Trace::Status::ERROR, span.status.code
    assert_equal 'n must be 1 <= n <= 90.', span.status.description

    event = span.events.find { |e| e.name == 'exception' }
    refute_nil event, 'expected an exception event'
    assert_equal 'n must be 1 <= n <= 90.', event.attributes['exception.message']
  end

  # --- Metrics ---

  def test_invocations_counter_definition
    get '/fibonacci', n: 5

    metric = invocation_metric
    refute_nil metric
    assert_equal 'fibonacci.invocations', metric.name
    assert_equal 'Measures the number of times the fibonacci method is invoked.', metric.description
  end

  def test_invocations_counter_records_valid_n
    valid_before = invocation_count(true)
    invalid_before = invocation_count(false)

    get '/fibonacci', n: 5

    assert_equal valid_before + 1, invocation_count(true)
    assert_equal invalid_before, invocation_count(false)
  end

  def test_invocations_counter_records_invalid_n
    valid_before = invocation_count(true)
    invalid_before = invocation_count(false)

    get '/fibonacci', n: 0

    assert_equal invalid_before + 1, invocation_count(false)
    assert_equal valid_before, invocation_count(true)
  end

  # --- Logs ---

  def test_log_for_valid_input
    get '/fibonacci', n: 6

    assert_equal ['Compute fibonacci(6) = 8'], logs.map(&:body)
  end

  def test_log_for_invalid_input
    get '/fibonacci', n: 100

    assert_equal ['Failed to compute fibonacci(100)'], logs.map(&:body)
  end
end
