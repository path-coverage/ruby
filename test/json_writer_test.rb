require_relative 'test_helper'
require 'path_coverage/json_writer'
require 'path_coverage/result'
require 'json'

class JsonWriterTest < TidTest
  test 'wdt913', %w(
  | the JSON names, under "measured_by", each tool that parsed or
  | measured the run and its version: Ruby, Prism and
  | path_coverage, as a change to any of them can list a file's
  | decisions or paths differently, so their runs are never merged
  ) do |t|
    decisions = { 'k.rb:2:2' => condition('&&', 16...23, 27...35) }
    counted = { truthy: tally(1), falsy: tally(1) }
    counts = { ['k.rb:2:2', 0] => counted }
    operands = PathCoverage::Result.new(decisions, counts).operands
    path = "#{t.dir}/path_coverage.json"
    PathCoverage::JsonWriter.write(operands, path)
    expected = {
      'ruby' => RUBY_VERSION, 'prism' => Prism::VERSION,
      'path_coverage' => PathCoverage::VERSION
    }
    assert_equal expected, JSON.parse(File.read(path))['measured_by']
  end

  test 'wdt910', %w(
  | the result is written as raw JSON under "decisions",
  | the base every other reporter reads, with the names of
  | the kinds of decision measured under "kinds", so runs that
  | measured different kinds are never merged, and its
  | schema's URL under "$schema"; each tally by its tests' keys,
  | and each key's test under "tests"
  ) do |t|
    decisions = { 'k.rb:2:2' => condition('&&', 16...23, 27...35) }
    counted = { truthy: tally(1), falsy: tally(1) }
    counts = { ['k.rb:2:2', 0] => counted }
    operands = PathCoverage::Result.new(decisions, counts).operands
    path = "#{t.dir}/path_coverage.json"
    PathCoverage::JsonWriter.write(operands, path)
    expected = {
      '$schema' => 'https://path-coverage.github.io/schemas/v3/' \
                   'path_coverage.schema.json',
      'decisions' => {
        'k.rb:2:2' => [
          { 'truthy' => listed(1), 'falsy' => listed(1) },
          { 'truthy' => listed(0), 'falsy' => listed(0) }
        ]
      },
      'kinds' => %w(block case chain choice contains safe write),
      'measured_by' => PathCoverage::MeasuredBy.versions,
      'tests' => named_tests
    }
    actual = JSON.parse(File.read(path))
    assert_equal expected, actual
  end

  test 'wdt911', %w(
  | Example: a run with ignore '&&='
  | The operators ignored are written under "ignored", so its
  | report is never merged with one that measured &&= writes.
  ) do |t|
    decisions = { 'k.rb:2:2' => condition('&&', 16...23, 27...35) }
    counted = { truthy: tally(1), falsy: tally(1) }
    counts = { ['k.rb:2:2', 0] => counted }
    operands = PathCoverage::Result.new(decisions, counts).operands
    path = "#{t.dir}/path_coverage.json"
    fingerprint = { 'ignored' => ['&&='] }
    PathCoverage::JsonWriter.write(operands, path, fingerprint:)
    actual = JSON.parse(File.read(path))
    assert_equal ['&&='], actual['ignored']
  end

  test 'wdt912', %w(
  | Example: a run measuring methods, its write reached twice,
  | then one that reached nothing
  | Each statement's reaches are written under "reached".
  | One that reached nothing still writes it, empty, so a
  | render knows its statements were never reached.
  ) do |t|
    decisions = { 'k.rb:2:2' => condition('&&', 16...23, 27...35) }
    operands = PathCoverage::Result.new(decisions, {}).operands
    runs = [{ 'k.rb:3:4' => tally(2) }, {}]
    written = runs.map.with_index do |reached, i|
      path = "#{t.dir}/#{i}.json"
      PathCoverage::JsonWriter.write(operands, path, reached:)
      JSON.parse(File.read(path))['reached']
    end
    assert_equal [{ 'k.rb:3:4' => listed(2) }, {}], written
  end

  test 'wdt914', %w(
  | Example: k.rb's && truthy twice in KataTest#test_ok and once
  | in KataTest#test_new, falsy once outside every test
  | Each tally is written by its tests' keys, and "tests" names
  | each key's test, in id order, so a reader can tell which tests
  | took which outcome; a test no tally counts is not named.
  ) do |t|
    ok = 'KataTest#test_ok'
    new = 'KataTest#test_new'
    no_test = PathCoverage::Tally::NO_TEST
    decisions = { 'k.rb:2:2' => condition('&&', 16...23, 27...35) }
    truthy = PathCoverage::Tally.new(ok => 2, new => 1)
    falsy = PathCoverage::Tally.new(no_test => 1)
    counts = { ['k.rb:2:2', 0] => { truthy:, falsy: } }
    operands = PathCoverage::Result.new(decisions, counts).operands
    path = "#{t.dir}/path_coverage.json"
    PathCoverage::JsonWriter.write(operands, path)
    json = JSON.parse(File.read(path))
    keys = [ok, new, no_test].map { PathCoverage::Tally.key(_1) }
    leaf = { 'truthy' => { keys[0] => 2, keys[1] => 1 },
             'falsy' => { keys[2] => 1 } }
    assert_equal leaf, json['decisions']['k.rb:2:2'][0]
    tests = [new, ok, no_test].sort.to_h do |test|
      [PathCoverage::Tally.key(test), test]
    end
    assert_equal tests.to_a, json['tests'].to_a
  end
end
