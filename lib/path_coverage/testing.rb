require_relative 'current_test'

# The part of path coverage's API that names the test under way,
# so the JSON report tells which tests take which paths.
module PathCoverage
  # Counts everything measured from now on, in this thread and any
  # thread it starts, under test, a test's id, or Tally::NO_TEST as
  # a test ends: for a test framework with no hook here, eg in an
  # RSpec around hook; Minitest's is path_coverage/minitest.
  def self.testing(test)
    CurrentTest.testing(test)
  end
end
