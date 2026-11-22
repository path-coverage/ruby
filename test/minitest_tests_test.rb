require_relative 'test_helper'
require 'path_coverage/minitest_tests'

class MinitestTestsTest < TidTest
  test 'Mt5q10', %w(
  | Example: KataTest#test_ok, a Minitest test marked by
  | MinitestTests, starting a thread
  | Its setup, body and teardown, and the thread it starts, run
  | under its id, its class and name; once it ends, (no test) is
  | under way again.
  ) do
    kata = Class.new(Minitest::Test) do
      include PathCoverage::MinitestTests

      attr_reader :seen

      def self.name = 'KataTest'

      def setup = (@seen = [PathCoverage::CurrentTest.id])

      def test_ok
        @seen << Thread.new { PathCoverage::CurrentTest.id }.value
      end

      def teardown = (@seen << PathCoverage::CurrentTest.id)
    end
    seen, after = Thread.new do
      test = kata.new(:test_ok)
      test.run
      [test.seen, PathCoverage::CurrentTest.id]
    end.value
    assert_equal ['KataTest#test_ok'] * 3, seen
    assert_equal PathCoverage::Tally::NO_TEST, after
  end
end
