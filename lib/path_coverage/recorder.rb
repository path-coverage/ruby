require_relative 'call_trace'
require_relative 'condition'
require_relative 'current_test'
require_relative 'recorder_blocks'
require_relative 'recorder_cases'
require_relative 'recorder_chains'
require_relative 'recorder_writes'

module PathCoverage
  # Records the outcome of each instrumented operand.
  class Recorder
    include RecorderBlocks
    include RecorderCases
    include RecorderChains
    include RecorderWrites

    # One evaluation's way through its decision: the outcome of
    # each leaf, nil for one not yet, or never, reached; whether it
    # witnesses no path, as when a block method's block was never
    # called; and the index of a case pattern reached whose
    # outcome is not yet known, nil for none.
    Trail = Struct.new(:decision, :outcomes, :unwitnessed, :pending)

    # Starts with no outcomes, decision paths or reaches counted.
    # Every count is a Tally, by the test under way as it happens.
    def initialize
      @counts = Hash.new do |counts, key|
        counts[key] = { truthy: Tally.new, falsy: Tally.new }
      end
      @decision_paths = Hash.new do |decision_paths, decision|
        decision_paths[decision] = Tally.per_key
      end
      @reached = Tally.per_key
      @trails_key = :"path_coverage_trails_#{object_id}"
      @trace = CallTrace.new
    end

    # { name => Tally } of the runs of each statement reached so
    # far, by its name, eg "k.rb:2:2"; none never reached.
    attr_reader :reached

    # The ways each call of a covered method has taken so far.
    attr_reader :trace

    # Counts a run of the statement named name, a step of its
    # call's way.
    def reach(name)
      @reached[name].add(CurrentTest.id)
      @trace.reach(name)
      nil
    end

    # Notes a pass of the loop named name, a block called with
    # one more item.
    def pass(name)
      @trace.pass(name)
      nil
    end

    # Notes that the rescue fork named name completed, as a step
    # of the call under way. Returns value unchanged.
    def completed(name, value)
      @trace.decided(name, ['completed'])
      value
    end

    # Notes that the rescue numbered number of the rescue fork
    # named name ran, as a step of the call under way.
    def rescued(name, number)
      @trace.decided(name, ["rescue #{number}"])
      nil
    end

    # The stack of decision's evaluations under way in the current
    # thread (fiber), innermost last, so another thread's never
    # mix with its.
    def trails(decision)
      stacks = Thread.current[@trails_key] ||=
        Hash.new { |all, key| all[key] = [] }
      stacks[decision]
    end

    # { decision => { [outcome, ...] => evaluations } } for every
    # evaluation of a decision entered and left so far.
    attr_reader :decision_paths

    # Starts an evaluation of decision, which has size leaves, as
    # the trail its leaves' records fill in.
    def enter(decision, size)
      trail = Trail.new(decision, Array.new(size))
      trails(decision).push(trail)
      trail
    end

    # Ends trail's evaluation, counting its path, and returns
    # value, the decision's, unchanged. An evaluation of the same
    # decision still entered above trail, as one that raised
    # leaves, took trail's later outcomes, so trail's path is
    # not counted; the stack is cleared down to trail either
    # way. An unwitnessed trail's path is not counted either.
    # A counted path is a step of its call's way. A trail already
    # left, as a case is when its arm is taken, is left once only.
    def leave(trail, value)
      stack = trails(trail.decision)
      return value unless stack.include?(trail)

      clean = stack.last.equal?(trail)
      nil until stack.pop.equal?(trail)
      decided(trail) if clean && !trail.unwitnessed
      value
    end

    # Counts trail's path, its decision's, and steps its call's
    # way with it.
    def decided(trail)
      @decision_paths[trail.decision][trail.outcomes]
        .add(CurrentTest.id)
      @trace.decided(trail.decision, trail.outcomes)
    end

    # The truthy and falsy Tallies of every operand recorded so
    # far, keyed by [decision, index]; an operand that never ran
    # has no entry.
    attr_reader :counts

    # Counts one more outcome, :truthy or :falsy, of the operand
    # keyed key, [decision, index], under the test under way.
    def count(key, outcome)
      @counts[key][outcome].add(CurrentTest.id)
    end

    # Counts value's outcome and returns it unchanged, so the
    # condition around it behaves exactly as uninstrumented.
    def record(decision, index, value)
      outcome = value ? :truthy : :falsy
      count([decision, index], outcome)
      trail = trails(decision).last
      trail.outcomes[index] = outcome == :truthy if trail
      value
    end
  end
end
