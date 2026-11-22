require_relative 'test_helper'
require 'path_coverage/current_test'

class CurrentTestTest < TidTest
  NO_TEST = PathCoverage::Tally::NO_TEST

  # The value of the block, run in a thread of its own, so the test
  # it marks under way leaves no other test's thread marked.
  def apart(&) = Thread.new(&).value

  test 'Cu7t10', %w(
  | Code no test was ever marked under way for, eg a file loading
  | before any test, counts under (no test).
  ) do
    unmarked = Fiber.new(storage: {}) { PathCoverage::CurrentTest.id }
    assert_equal NO_TEST, unmarked.resume
  end

  test 'Cu7t11', %w(
  | Example: KataTest#test_ok and KataTest#test_new run in threads
  | of their own, as parallel tests do, each starting a thread
  | Each thread counts under its own test, and a thread a test
  | starts counts under that test.
  ) do
    current = PathCoverage::CurrentTest
    tests = %w(KataTest#test_ok KataTest#test_new)
    seen = tests.map do |test|
      Thread.new do
        current.testing(test)
        [current.id, Thread.new { current.id }.value]
      end
    end
    assert_equal tests.map { [_1, _1] }, seen.map(&:value)
  end

  test 'Cu7t12', %w(
  | A test ending marks (no test) under way again.
  ) do
    current = PathCoverage::CurrentTest
    ended = apart do
      current.testing('KataTest#test_ok')
      current.testing(NO_TEST)
      current.id
    end
    assert_equal NO_TEST, ended
  end
end
