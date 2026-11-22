require_relative 'tally'

module PathCoverage
  # Reads back the tallies of a JSON report, the inverse of
  # Tally.jsonable: each place the schema puts a tally, { key => n },
  # is read as a Tally by the report's tests, { key => test id }.
  # Each place is named, as an empty tally and an empty list both
  # read {}; a place a report leaves out stays out.
  module ReportTallies
    # The top-level keys of a report that hold tallies.
    PLACES = %w[decisions paths reached outside flows].freeze

    # The keys of a flow whose lists' items each have tests.
    TAKEN_LISTS = %w[taken covered].freeze

    # json, a JSON report as parsed, with every tally in it a Tally.
    def self.restored(json)
      tests = json.fetch('tests')
      read = ->(listed) { Tally.read(listed, tests) }
      PLACES.each_with_object(json.dup) do |place, restored|
        next unless json.key?(place)

        restored[place] = send(:"#{place}_of", json[place], read)
      end
    end

    # A report's decisions, each operand's truthy and falsy read.
    def self.decisions_of(decisions, read)
      decisions.transform_values do |leaves|
        leaves.map do |leaf|
          leaf.merge('truthy' => read.call(leaf['truthy']),
                     'falsy' => read.call(leaf['falsy']))
        end
      end
    end

    # A report's paths, each decision's taken paths' tests read.
    def self.paths_of(paths, read)
      paths.transform_values do |decision|
        decision.merge('taken' => taken(decision['taken'], read))
      end
    end

    # A report's reached, each statement's reaches read.
    def self.reached_of(reached, read)
      reached.transform_values { read.call(_1) }
    end

    # A report's outside, each decision's paths' tests read.
    def self.outside_of(outside, read)
      outside.transform_values { taken(_1, read) }
    end

    # A report's flows, each read as flow reads it.
    def self.flows_of(flows, read)
      flows.transform_values { flow(_1, read) }
    end

    # A flow with its calls read, null for a top flow; each item's
    # tests read in its taken and covered ways; and in each loop's
    # passes.
    def self.flow(flow, read)
      restored = flow.merge('calls' => flow['calls']&.then(&read))
      TAKEN_LISTS.each do |key|
        restored[key] = taken(flow[key], read) if flow.key?(key)
      end
      return restored unless flow.key?('passes')

      passes = flow['passes'].transform_values { taken(_1, read) }
      restored.merge('passes' => passes)
    end

    # list, each item with tests, a path or a way taken, its tests
    # read.
    def self.taken(list, read)
      list.map { _1.merge('tests' => read.call(_1['tests'])) }
    end
  end
end
