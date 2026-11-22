require_relative 'current_test'

module PathCoverage
  # The hooks that mark each Minitest test under way, so every count
  # is tallied under the test that made it: its setup, body and
  # teardown, and any thread they start. A test's id is its class
  # and name, eg KataTest#test_ok. Once it ends, Tally::NO_TEST is
  # under way again. Each test marks the thread it runs in, so
  # tests run in parallel threads count apart.
  module MinitestTests
    # Marks this test under way before its setup.
    def before_setup
      CurrentTest.testing("#{self.class.name}##{name}")
      super
    end

    # Marks no test under way after its teardown, even one that
    # raised.
    def after_teardown
      super
    ensure
      CurrentTest.testing(Tally::NO_TEST)
    end
  end
end
