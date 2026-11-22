module PathCoverage
  # The part of the rewriter that marks statements, as against
  # decisions: each statement's reach, each loop pass, each
  # method's entry, and each rescue fork's body completing or rescue
  # running. Each insert is ranked among those at the same offset by
  # Rewriter::LAYERS.
  module RewriterMarks
    # The inserts of marks, a hash. Each key is optional, and a
    # missing key marks nothing. reaches is { name => offset }:
    # each statement there gets a reach call before it, counting
    # its runs. passes is { name => offset }: each loop body there
    # gets a pass call first. entries is { name => offset }: each
    # method's entry is reached there, outermost, before any
    # statement's reach at the same place. completions is { rescue
    # fork's name => where }: each body completing is noted there.
    # rescues is { [fork's name, number] => offset }: each rescue
    # running is noted there. values is { fork's name => byte
    # range }: each rescue modifier's rescue running is noted
    # there.
    def self.inserts(marks)
      reach_inserts(marks.fetch(:reaches, {})) +
        pass_inserts(marks.fetch(:passes, {})) +
        reach_inserts(marks.fetch(:entries, {}), :entry) +
        completed_inserts(marks.fetch(:completions, {})) +
        rescued_inserts(marks.fetch(:rescues, {})) +
        ran_inserts(marks.fetch(:values, {}))
    end

    # The rank of an insert of size in layer, one of
    # Rewriter::LAYERS.
    def self.rank(size, layer)
      [size, Rewriter::LAYERS.index(layer)]
    end

    # Example: { "k.rb:3:18" => 25...26 } wraps bytes 25...26.
    # The inserts that wrap the rescue of each rescue modifier in
    # values, { fork's name => its byte range }, in a ran call. The
    # call keeps the rescue's value, and notes that its rescue 1
    # ran.
    def self.ran_inserts(values)
      values.flat_map do |name, range|
        order = rank(range.size, :completed)
        call = "PathCoverage.ran(#{name.inspect}, 1, ("
        [[range.begin, call, order], [range.end, '))', order, :close]]
      end
    end

    # Example: { ["k.rb:4:2", 1] => 52 } puts a rescued call at 52.
    # The inserts that put a rescued call after the header of each
    # rescue in rescues, { [fork's name, its number] => offset }.
    # The call is a statement of its own, the first its rescue
    # runs.
    def self.rescued_inserts(rescues)
      order = rank(Float::INFINITY, :reach)
      rescues.map do |(name, number), at|
        call = "; PathCoverage.rescued(#{name.inspect}, #{number})"
        [at, call, order]
      end
    end

    # Example: { "k.rb:4:2" => 30...43 } wraps bytes 30...43.
    # The inserts that note each body of completions completing.
    # completions is { rescue fork's name => where }. A byte range
    # is a last statement, wrapped in a completed call that keeps
    # its value, inside any reach before it. A byte offset is an
    # empty body. It gets a completed call of nil, a statement of
    # its own, inside any reach at the same place, because the
    # body's value is nil either way.
    def self.completed_inserts(completions)
      completions.flat_map do |name, at|
        call = "PathCoverage.completed(#{name.inspect}, "
        own = rank(Float::INFINITY, :completed)
        next [[at, "#{call}nil); ", own]] unless at.is_a?(Range)

        order = rank(at.size, :completed)
        [[at.begin, "#{call}(", order], [at.end, '))', order, :close]]
      end
    end

    # Example: { "k.rb:4:16" => 60 } puts a pass call at 60.
    # The inserts that put a pass call, a statement of its own,
    # first in each loop body in passes, { name => offset }. It
    # comes before the reach of a row at the same place, so the
    # row is a step of the pass.
    def self.pass_inserts(passes)
      order = rank(Float::INFINITY, :pass)
      passes.map do |name, at|
        [at, "PathCoverage.pass(#{name.inspect}); ", order]
      end
    end

    # Example: { "k.rb:2:2" => 18 } puts a reach call at 18.
    # The inserts that put a reach call, a statement of its
    # own, before each statement in reaches, outside all else
    # there, in layer. A statement reached by
    # its byte range, eg an endless def's body, is wrapped in
    # parentheses with its call, being one expression.
    def self.reach_inserts(reaches, layer = :reach)
      order = rank(Float::INFINITY, layer)
      reaches.flat_map do |name, at|
        call = "PathCoverage.reach(#{name.inspect}); "
        next [[at, call, order]] unless at.is_a?(Range)

        [[at.begin, "(#{call}", order], [at.end, ')', order, :close]]
      end
    end
  end
end
