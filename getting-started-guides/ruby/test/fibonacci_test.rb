# frozen_string_literal: true

require_relative 'test_helper'

class FibonacciTest < Minitest::Test
  def test_known_values
    { 1 => 1, 2 => 1, 3 => 2, 5 => 5, 10 => 55, 50 => 12_586_269_025,
      90 => 2_880_067_194_370_816_120 }.each do |n, expected|
      assert_equal expected, Fibonacci.calculate(n), "fibonacci(#{n})"
    end
  end

  [0, -5, 91].each do |n|
    define_method("test_raises_range_error_for_#{n.to_s.tr('-', 'neg')}") do
      error = assert_raises(Fibonacci::RangeError) { Fibonacci.calculate(n) }
      assert_equal 'n must be 1 <= n <= 90.', error.message
    end
  end
end
