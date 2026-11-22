require_relative 'test_helper'
require 'path_coverage/merge'

class MergeTest < TidTest
  test 'Mg8q10', %w(
  | the operands of several runs merge by adding each
  | operand's true and false tallies, keeping a fixed
  | leaf's only, so a gap one run left another can close
  ) do
    first = {
      'source/kata.rb:3:23' => [
        { truthy: tally(2), falsy: tally(0) },
        { truthy: tally(1), falsy: tally(1) }
      ],
      'source/clock.rb:2:11' => [
        { truthy: tally(0), falsy: tally(1) },
        { truthy: tally(1), falsy: tally(0), only: :truthy }
      ]
    }
    second = {
      'source/kata.rb:3:23' => [
        { truthy: tally(0), falsy: tally(3) },
        { truthy: tally(0), falsy: tally(0) }
      ],
      'source/clock.rb:2:11' => [
        { truthy: tally(4), falsy: tally(0) },
        { truthy: tally(0), falsy: tally(0), only: :truthy }
      ]
    }
    expected = {
      'source/kata.rb:3:23' => [
        { truthy: tally(2), falsy: tally(3) },
        { truthy: tally(1), falsy: tally(1) }
      ],
      'source/clock.rb:2:11' => [
        { truthy: tally(4), falsy: tally(1) },
        { truthy: tally(1), falsy: tally(0), only: :truthy }
      ]
    }
    actual = PathCoverage::Merge.operands([first, second])
    assert_equal expected, actual
  end

  test 'Mg8q20', %w(
  | Example: one run took kata.rb's [true, true] twice in
  | KataTest#test_ok, another its [true, false] once in
  | KataTest#test_new and its [true, true] once outside every test
  | The decision paths of several runs merge by adding each path's
  | tallies, test by test, so a path one run never took another
  | can, and each path still tells which tests took it.
  ) do
    ok = 'KataTest#test_ok'
    new = 'KataTest#test_new'
    no_test = PathCoverage::Tally::NO_TEST
    by = ->(tests) { PathCoverage::Tally.new(tests) }
    first = {
      'source/kata.rb:3:23' => [
        { path: [true, true], tests: by.call(ok => 2) },
        { path: [true, false], tests: tally(0) },
        { path: [false, nil], tests: tally(0) }
      ]
    }
    second = {
      'source/kata.rb:3:23' => [
        { path: [true, true], tests: by.call(no_test => 1) },
        { path: [true, false], tests: by.call(new => 1) },
        { path: [false, nil], tests: tally(0) }
      ]
    }
    expected = {
      'source/kata.rb:3:23' => [
        { path: [true, true], tests: by.call(ok => 2, no_test => 1) },
        { path: [true, false], tests: by.call(new => 1) },
        { path: [false, nil], tests: tally(0) }
      ]
    }
    actual = PathCoverage::Merge.paths([first, second])
    assert_equal expected, actual
  end

  test 'Mg8q21', %w(
  | the decision paths of runs that list a decision's paths
  | differently, eg one with select's impossible paths cut, do
  | not merge, as
  | adding tallies by position would credit one path's to
  | another
  ) do
    first = {
      'source/kata.rb:4:9' => [
        { path: ['0 items'], tests: tally(1) },
        { path: ['1 item'], tests: tally(0) },
        { path: ['2+ items'], tests: tally(3) }
      ]
    }
    second = {
      'source/kata.rb:4:9' => [
        { path: ['0 items'], tests: tally(2) },
        { path: ['2+ items'], tests: tally(0) }
      ]
    }
    error = assert_raises(ArgumentError) do
      PathCoverage::Merge.paths([first, second])
    end
    assert_equal 'runs differ at source/kata.rb:4:9', error.message
  end
end
