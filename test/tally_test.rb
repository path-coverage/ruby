require_relative 'test_helper'
require 'path_coverage/tally'

class TallyTest < TidTest
  MANIFEST = 'ManifestTest#test_6asya7'.freeze
  KERNEL = 'KernelTest#test_6rTS40'.freeze
  NO_TEST = PathCoverage::Tally::NO_TEST

  test 'Tg3y10', %w(
  | A tally counts each happening under the test that made it
  | happen, and its total is the sum over its tests.
  ) do
    counted = PathCoverage::Tally.new
    [MANIFEST, KERNEL, MANIFEST].each { counted.add(_1) }
    expected = PathCoverage::Tally.new(MANIFEST => 2, KERNEL => 1)
    assert_equal expected, counted
    assert_equal 3, counted.total
  end

  test 'Tg3y11', %w(
  | Two tallies add test by test, a test in one only keeping its
  | own count, neither tally changed.
  ) do
    first = PathCoverage::Tally.new(MANIFEST => 2)
    second = PathCoverage::Tally.new(MANIFEST => 1, NO_TEST => 4)
    expected = PathCoverage::Tally.new(MANIFEST => 3, NO_TEST => 4)
    assert_equal expected, first + second
    assert_equal PathCoverage::Tally.new(MANIFEST => 2), first
  end

  test 'Tg3y12', %w(
  | A tally holds only tests that made something happen: a count
  | below 1 is refused, naming the test, as an empty entry would
  | claim a test took part that never did.
  ) do
    error = assert_raises(ArgumentError) do
      PathCoverage::Tally.new(MANIFEST => 0)
    end
    assert_equal "#{MANIFEST} counted 0", error.message
  end

  test 'Tg3y13', %w(
  | A test's key is the first 12 hex digits of the sha256 of its
  | id; what runs outside every test is the test (no test).
  ) do
    keys = [MANIFEST, NO_TEST].map { PathCoverage::Tally.key(_1) }
    assert_equal %w(c11772b4064c 9a8e6a205ed4), keys
  end

  test 'Tg3y14', %w(
  | A tally is listed in JSON by its tests' keys, and read back,
  | by the report's tests, as the same tally.
  ) do
    counted = PathCoverage::Tally.new(MANIFEST => 2, KERNEL => 1)
    tests = PathCoverage::Tally.named([MANIFEST, KERNEL])
    listed = PathCoverage::Tally.listed(counted)
    assert_equal({ 'c11772b4064c' => 2, '1ac3f02e4905' => 1 }, listed)
    assert_equal({ 'c11772b4064c' => MANIFEST,
                   '1ac3f02e4905' => KERNEL }, tests)
    assert_equal counted, PathCoverage::Tally.read(listed, tests)
  end

  test 'Tg3y15', %w(
  | Example: a report whose kata.rb:2:23 took [true, true] in
  | ManifestTest twice and outside every test once, its kata.rb:1:0
  | reached in KernelTest
  | A report is made JSON by listing each of its tallies by key,
  | wherever it is, and naming every key's test in its tests,
  | gathered from those same tallies, so no test is named that no
  | tally counts.
  ) do
    taken = PathCoverage::Tally.new(MANIFEST => 2, NO_TEST => 1)
    report = {
      'paths' => { 'kata.rb:2:23' => {
        'taken' => [{ 'path' => [true, true], 'tests' => taken }]
      } },
      'reached' => {
        'kata.rb:1:0' => PathCoverage::Tally.new(KERNEL => 1)
      },
      'kinds' => ['chain']
    }
    expected = {
      'paths' => { 'kata.rb:2:23' => {
        'taken' => [{ 'path' => [true, true],
                      'tests' => { 'c11772b4064c' => 2,
                                   '9a8e6a205ed4' => 1 } }]
      } },
      'reached' => { 'kata.rb:1:0' => { '1ac3f02e4905' => 1 } },
      'kinds' => ['chain'],
      'tests' => { '1ac3f02e4905' => KERNEL,
                   '9a8e6a205ed4' => NO_TEST,
                   'c11772b4064c' => MANIFEST }
    }
    assert_equal expected, PathCoverage::Tally.jsonable(report)
  end

  test 'Tg3y16', %w(
  | A tally shows as it is built, so a failing assertion names
  | each test and its count.
  ) do
    shown = PathCoverage::Tally.new(MANIFEST => 2).inspect
    assert_equal "Tally({\"#{MANIFEST}\" => 2})", shown
  end

  test 'Tg3y17', %w(
  | Reports' tests join into one { key => id }; a key naming two
  | ids is refused, naming both, as their counts would be added as
  | one test's.
  ) do
    first = { 'c11772b4064c' => MANIFEST }
    second = { 'c11772b4064c' => KERNEL, '9a8e6a205ed4' => NO_TEST }
    joined = PathCoverage::Tally.joined([first, first.dup])
    assert_equal first, joined
    error = assert_raises(ArgumentError) do
      PathCoverage::Tally.joined([first, second])
    end
    expected = "key c11772b4064c names both #{MANIFEST} and #{KERNEL}"
    assert_equal expected, error.message
  end

  test 'Tg3y18', %w(
  | A tally is no count: comparing one with a number fails loudly,
  | so a count left unconverted anywhere is found, not quietly
  | unequal.
  ) do
    assert_raises(NoMethodError) do
      PathCoverage::Tally.new(MANIFEST => 1) == 1
    end
  end
end
