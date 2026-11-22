require 'digest'

module PathCoverage
  # How often something happened, by test: every count of what a
  # run did is a Tally, { test id => n }, so a report can tell which
  # tests take which paths. Its total is the sum over its tests,
  # never stored beside it. A Tally is no Integer, so a count left
  # unconverted anywhere fails loudly rather than miscounting. The
  # JSON report lists a tally by its tests' keys, each the first 12
  # hex digits of the sha256 of the test's id, and names each key's
  # test once, in its tests.
  class Tally
    # The id of what runs outside every test, eg a file's load.
    NO_TEST = '(no test)'.freeze

    # How many hex digits of a test id's sha256 its key keeps.
    KEY_DIGITS = 12

    # The tally of by_test, { test id => n }; ArgumentError naming
    # a test whose n is below 1.
    def initialize(by_test = {})
      @by_test = by_test.dup
      @by_test.each do |test, count|
        raise ArgumentError, "#{test} counted #{count}" if count < 1
      end
    end

    # { test id => n } of the tests that made it happen.
    attr_reader :by_test

    # Counts one more happening, made by test.
    def add(test)
      @by_test[test] = @by_test.fetch(test, 0) + 1
    end

    # How often it happened, over every test.
    def total
      @by_test.values.sum
    end

    # True when no test made it happen.
    def empty?
      @by_test.empty?
    end

    # The tally of self's happenings and other's, test by test.
    def +(other)
      Tally.new(@by_test.merge(other.by_test) { |_, a, b| a + b })
    end

    # True when other, a Tally, counts the same tests, each the same
    # number of times. A bare count is no Tally, so comparing one
    # fails loudly rather than coming out quietly unequal.
    def ==(other)
      @by_test == other.by_test
    end

    # Tally({ test id => n }), as it is built.
    def inspect
      "Tally(#{@by_test.inspect})"
    end

    # { key => Tally } that starts each key's Tally empty the first
    # time the key is read, as a run counts on every event.
    def self.per_key
      Hash.new { |tallies, key| tallies[key] = Tally.new }
    end

    # The key the JSON report lists test's counts under.
    def self.key(test)
      Digest::SHA256.hexdigest(test)[0, KEY_DIGITS]
    end

    # { key => test id } of tests, as the JSON report's tests lists
    # them; ArgumentError when two share a key, as joined refuses.
    def self.named(tests)
      joined(tests.map { { key(_1) => _1 } })
    end

    # { key => test id } of maps, each a report's tests, joined;
    # ArgumentError naming a key and both ids when maps give it
    # two, as their counts would be added as one test's.
    def self.joined(maps)
      maps.each_with_object({}) do |each, found|
        each.each do |at, test|
          known = found.fetch(at) { found[at] = test }
          next if known == test

          raise ArgumentError,
                "key #{at} names both #{known} and #{test}"
        end
      end
    end

    # report, of Hashes, Arrays and values, with every Tally in it
    # listed, and 'tests' naming the key of each test those tallies
    # count, in id order: the one place a report's tests come from,
    # so its tests and its tallies always agree.
    def self.jsonable(report)
      ids = []
      body = listed_in(report, ids)
      body.merge('tests' => named(ids.uniq.sort))
    end

    # value with every Tally in it listed, each Tally's tests added
    # to ids.
    def self.listed_in(value, ids)
      case value
      when Tally
        ids.concat(value.by_test.keys)
        listed(value)
      when Hash then value.transform_values { listed_in(_1, ids) }
      when Array then value.map { listed_in(_1, ids) }
      else value
      end
    end

    # { key => n } of counted, a Tally, as the JSON report lists it.
    def self.listed(counted)
      counted.by_test.transform_keys { key(_1) }
    end

    # The Tally of listed, { key => n } as listed gives it, tests
    # being the report's { key => test id }.
    def self.read(listed, tests)
      Tally.new(listed.transform_keys { tests.fetch(_1) })
    end
  end
end
