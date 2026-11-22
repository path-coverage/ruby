require_relative 'test_helper'
require 'path_coverage/result'

class ResultTest < TidTest
  test 'DYTY10', %w(
  | the result lists every decision in the manifest
  | with the tallies of each of its operands,
  | empty for an operand or a whole decision that never ran
  ) do
    decisions = {
      'k.rb:2:2' => condition('&&', 16...23, 27...35),
      'k.rb:6:4' => condition('&&', 57...64, 68...77)
    }
    counts = {
      ['k.rb:2:2', 0] => { truthy: tally(2), falsy: tally(1) },
      ['k.rb:2:2', 1] => { truthy: tally(1), falsy: tally(1) }
    }
    expected = {
      'k.rb:2:2' => [
        { truthy: tally(2), falsy: tally(1) },
        { truthy: tally(1), falsy: tally(1) }
      ],
      'k.rb:6:4' => [
        { truthy: tally(0), falsy: tally(0) },
        { truthy: tally(0), falsy: tally(0) }
      ]
    }
    actual = PathCoverage::Result.new(decisions, counts).operands
    assert_equal expected, actual
  end

  test 'DYTY20', %w(
  | the tallies of a leaf that can have one outcome only
  | say which, so reporters demand that outcome alone
  ) do
    fixed = { 54...72 => :truthy }
    decisions = {
      'k.rb:2:11' => condition('||', 35...50, 54...72, fixed:)
    }
    counts = {
      ['k.rb:2:11', 0] => { truthy: tally(1), falsy: tally(1) },
      ['k.rb:2:11', 1] => { truthy: tally(1), falsy: tally(0) }
    }
    expected = {
      'k.rb:2:11' => [
        { truthy: tally(1), falsy: tally(1) },
        { truthy: tally(1), falsy: tally(0), only: :truthy }
      ]
    }
    actual = PathCoverage::Result.new(decisions, counts).operands
    assert_equal expected, actual
  end

  test 'DYTY40', %w(
  | the result lists every possible path of every decision, in
  | order, with the tally of the evaluations that took it, empty
  | for a path never taken and for every path of a decision never
  | run
  ) do
    decisions = {
      'k.rb:2:2' => condition('&&', 16...23, 27...35),
      'k.rb:6:4' => condition('||', 57...64, 68...77)
    }
    decision_paths = {
      'k.rb:2:2' => { [true, false] => tally(2),
                      [false, nil] => tally(1) }
    }
    expected = {
      'k.rb:2:2' => [
        { path: [true, true], tests: tally(0) },
        { path: [true, false], tests: tally(2) },
        { path: [false, nil], tests: tally(1) }
      ],
      'k.rb:6:4' => [
        { path: [true, nil], tests: tally(0) },
        { path: [false, true], tests: tally(0) },
        { path: [false, false], tests: tally(0) }
      ]
    }
    result = PathCoverage::Result.new(decisions, {}, decision_paths)
    assert_equal expected, result.paths
  end

  test 'DYTY50', %w(
  | Example: u.name&.size with name treated as present, run
  | once with name nil
  | That path is not one of the decision's possible paths.
  | So outside lists it, with the tally of the evaluations that
  | took it.
  | A decision whose every path taken is possible is not listed.
  ) do
    fixed = { 11...17 => :present }
    decisions = {
      'k.rb:1:11' => condition('&.', 11...17, fixed:),
      'k.rb:2:11' => condition('&.', 31...37)
    }
    decision_paths = {
      'k.rb:1:11' => { ['not nil'] => tally(3), ['nil'] => tally(1) },
      'k.rb:2:11' => { ['nil'] => tally(2) }
    }
    result = PathCoverage::Result.new(decisions, {}, decision_paths)
    expected = { 'k.rb:1:11' => { ['nil'] => tally(1) } }
    assert_equal expected, result.outside
  end

  test 'DYTY51', %w(
  | Example: u.name&.size and v.name&.size, name treated as
  | present, each run once with name nil
  | The treatment is wrong at both decisions, so outside lists
  | both, each with the tally of the evaluations that took its
  | nil path.
  ) do
    present = lambda do |range|
      condition('&.', range, fixed: { range => :present })
    end
    decisions = { 'k.rb:1:11' => present.call(11...17),
                  'k.rb:2:11' => present.call(31...37) }
    decision_paths = {
      'k.rb:1:11' => { ['not nil'] => tally(3), ['nil'] => tally(1) },
      'k.rb:2:11' => { ['nil'] => tally(2) }
    }
    result = PathCoverage::Result.new(decisions, {}, decision_paths)
    expected = {
      'k.rb:1:11' => { ['nil'] => tally(1) },
      'k.rb:2:11' => { ['nil'] => tally(2) }
    }
    assert_equal expected, result.outside
  end
end
