# frozen_string_literal: true

require_relative 'test_helper'

# Spec section 2: endpoint behavior and JSON responses.
class AppTest < Minitest::Test
  include Rack::Test::Methods
  include TelemetryHelper

  def app
    App
  end

  def json
    JSON.parse(last_response.body)
  end

  def test_valid_input_returns_result
    get '/fibonacci', n: 5

    assert_predicate last_response, :ok?
    assert_equal({ 'n' => 5, 'result' => 5 }, json)
    assert_equal 'application/json', last_response.content_type.split(';').first
  end

  def test_exact_response_body_for_valid_input
    get '/fibonacci?n=5'

    assert_equal '{"n":5,"result":5}', last_response.body
  end

  def test_exact_response_body_for_invalid_input
    get '/fibonacci?n=0'

    assert_equal '{"message":"n must be 1 <= n <= 90."}', last_response.body
  end

  def test_boundary_values_are_valid
    get '/fibonacci', n: 1

    assert_equal({ 'n' => 1, 'result' => 1 }, json)

    get '/fibonacci', n: 90

    assert_equal({ 'n' => 90, 'result' => 2_880_067_194_370_816_120 }, json)
  end

  [0, 91, -1, 1000].each do |n|
    define_method("test_out_of_range_n_#{n.to_s.tr('-', 'neg')}_is_rejected") do
      get '/fibonacci', n: n

      assert_equal 400, last_response.status
      assert_equal({ 'message' => 'n must be 1 <= n <= 90.' }, json)
    end
  end

  def test_missing_or_non_numeric_n_is_rejected
    get '/fibonacci'

    assert_equal 400, last_response.status

    get '/fibonacci', n: 'abc'

    assert_equal 400, last_response.status
    assert_equal({ 'message' => 'n must be 1 <= n <= 90.' }, json)
  end

  def test_root_redirects_to_fibonacci
    get '/'

    assert_predicate last_response, :redirect?
    assert_match %r{/fibonacci\z}, last_response.location
  end

  def test_puma_binds_port
    assert_includes File.read(File.expand_path('../config/puma.rb', __dir__)), ':8080'
  end
end
