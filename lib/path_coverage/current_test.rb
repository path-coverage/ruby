require_relative 'tally'

module PathCoverage
  # The test whose run is under way, under which every count is
  # tallied. It is kept in Fiber storage, which each thread has its
  # own of and which every thread or fiber it starts inherits: so
  # tests run in parallel threads count apart, and work a test
  # starts counts under that test. Code run under no test, eg a
  # file's load, counts under Tally::NO_TEST.
  module CurrentTest
    # The Fiber storage key, named for this module, so a copy of
    # the gem under another name keeps a test of its own.
    KEY = :"#{name}"

    # The id of the test under way in this thread, or
    # Tally::NO_TEST when there is none.
    def self.id
      marked = Fiber[KEY]
      marked.nil? ? Tally::NO_TEST : marked
    end

    # Makes test, a test's id, or Tally::NO_TEST as a test ends, the
    # test under way in this thread and those it starts from now on.
    def self.testing(test)
      Fiber[KEY] = test
    end
  end
end
