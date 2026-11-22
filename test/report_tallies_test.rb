require_relative 'test_helper'
require 'path_coverage/report_tallies'

class ReportTalliesTest < TidTest
  OK = 'FeeTest#test_ok'.freeze

  test 'Rt4y10', %w(
  | Example: a JSON report whose fee flow was called twice in
  | FeeTest#test_ok, taking and covering one way, its block passing
  | once, beside a top flow, which no call runs
  | Each tally of the report, wherever the schema puts one, is read
  | back as a Tally by the report's tests: a method flow's calls,
  | taken, covered and passes. A top flow has no calls, taken,
  | covered or passes, so has none read, its calls null.
  ) do
    key = PathCoverage::Tally.key(OK)
    way = [{ 'at' => '2:26', 'path' => [true] }]
    fee = {
      'name' => 'fee', 'calls' => { key => 2 },
      'taken' => [{ 'way' => way, 'tests' => { key => 2 } }],
      'covered' => [{ 'way' => way, 'tests' => { key => 2 } }],
      'passes' => {
        '3:9' => [{ 'way' => [], 'tests' => { key => 1 } }]
      }
    }
    top = { 'name' => 'file', 'calls' => nil, 'rows' => [] }
    json = { 'flows' => { 'fee.rb:2:0' => fee, 'fee.rb:1:0' => top },
             'tests' => { key => OK } }
    flows = PathCoverage::ReportTallies.restored(json)['flows']
    two = tally(2, test: OK)
    expected_fee = fee.merge(
      'calls' => two,
      'taken' => [{ 'way' => way, 'tests' => two }],
      'covered' => [{ 'way' => way, 'tests' => two }],
      'passes' => { '3:9' => [{ 'way' => [],
                                'tests' => tally(1, test: OK) }] }
    )
    expected = { 'fee.rb:2:0' => expected_fee, 'fee.rb:1:0' => top }
    assert_equal expected, flows
  end
end
