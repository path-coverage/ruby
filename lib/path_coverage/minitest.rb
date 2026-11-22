require 'minitest'
require_relative 'minitest_tests'

# Required in a test helper, eg require 'path_coverage/minitest',
# so every Minitest test is marked under way as it runs, and the
# JSON report tells which tests take which paths.
Minitest::Test.include(PathCoverage::MinitestTests)
