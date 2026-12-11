# frozen_string_literal: true

module Fibonacci
  MIN = 1
  MAX = 90

  class RangeError < StandardError
    MESSAGE = 'n must be 1 <= n <= 90.'

    def initialize(msg = MESSAGE)
      super
    end
  end

  def self.calculate(n)
    valid = n.between?(MIN, MAX)
    result = nil

    APP_TRACER.in_span('fibonacci', kind: :internal) do |span|
      INVOCATIONS_COUNTER.add(1, attributes: { 'fibonacci.valid.n' => valid })

      if valid
        result = compute(n)

        span.add_attributes({
                              'fibonacci.n' => n,
                              'fibonacci.result' => result
                            })

        APP_LOGGER.on_emit(
          body: "Compute fibonacci(#{n}) = #{result}",
          severity_text: 'INFO',
          severity_number: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_INFO
        )
      else
        # Record the error on the span explicitly and raise after it ends:
        # an exception escaping in_span would overwrite this status description.
        error = RangeError.new
        span.record_exception(error)
        span.status = OpenTelemetry::Trace::Status.error(error.message)

        APP_LOGGER.on_emit(
          body: "Failed to compute fibonacci(#{n})",
          severity_text: 'ERROR',
          severity_number: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_ERROR
        )
      end
    end

    raise RangeError unless valid

    result
  end

  def self.compute(n)
    first_num = 0
    second_num = 1

    n.times do
      first_num, second_num = second_num, first_num + second_num
    end

    first_num
  end
  private_class_method :compute
end
