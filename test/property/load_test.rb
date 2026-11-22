require_relative '../test_helper'
require_relative 'method_grammar'
require 'path_coverage/paths_ways'
require 'path_coverage/way_algebras'
require 'path_coverage/decision_paths'
require 'path_coverage/kernel'
require 'path_coverage/manifest'
require 'path_coverage/method_statements'
require 'path_coverage/method_ways'
require 'path_coverage/rewriter'
require 'prism'

class PropertyLoadTest < TidTest
  # Its test starts path_coverage, which swaps the one global load
  # hook.
  serial!

  SEEDS = (1..40)

  test 'Pq3L10', %w(
  | Every method MethodGrammar generates from SEEDS loads under
  | path coverage and, on every combination of its parameters,
  | returns or raises exactly as it does when Ruby loads it plainly.
  ) do |t|
    sources = SEEDS.to_h { [_1, MethodGrammar.new(_1).source] }
    sources.each { |seed, source| t.write(source, "s#{seed}.rb") }
    t.start
    plain = sources.transform_values { outcomes(plainly(_1)) }
    covered = sources.to_h do |seed, _|
      [seed, outcomes(t.load("s#{seed}.rb")::Snippet)]
    end
    assert_equal plain, covered
  end

  test 'Pq3L11', %w(
  | For every method MethodGrammar generates from SEEDS, and for
  | that method broken by dropping its last end, path coverage's
  | rewrite parses exactly when the source does: it never breaks
  | valid code, nor makes broken code valid.
  ) do
    sources = SEEDS.flat_map do |seed|
      source = MethodGrammar.new(seed).source
      [source, source.sub(/end\s*\z/, '')]
    end
    expected = sources.map { parses?(_1) }
    actual = sources.map { parses?(rewrite_of(_1)) }
    assert_equal expected, actual
  end

  test 'Pq3L12', %w(
  | Every method MethodGrammar generates with reuse from SEEDS,
  | its leaves often repeating a parameter, has as its possible
  | ways, as PathsWays lists them, exactly the ways its calls take
  | over every combination of its parameters, each way the path
  | it takes at every row it reaches. No way taken is missing,
  | so none is ever ruled out wrongly; and no way listed is
  | never taken, so none that no input can take is counted.
  ) do |t|
    sources = SEEDS.to_h do |seed|
      [seed, MethodGrammar.new(seed, reuse: true).source]
    end
    sources.each { |seed, source| t.write(source, "r#{seed}.rb") }
    t.start
    taken = sources.to_h do |seed, source|
      [seed, taken_ways(t, "r#{seed}.rb", source)]
    end
    listed = sources.to_h do |seed, source|
      [seed, listed_ways(source, "r#{seed}.rb")]
    end
    none = SEEDS.to_h { [_1, []] }
    missing = SEEDS.to_h { [_1, taken[_1] - listed[_1]] }
    impossible = SEEDS.to_h { [_1, listed[_1] - taken[_1]] }
    assert_equal none, missing
    assert_equal none, impossible
  end

  test 'Pq3L22', %w(
  | Every method MethodGrammar generates held and with reuse from
  | SEEDS, its first statement a while, until, for, paren or
  | interpolation whose statements start with an if or unless,
  | has as its possible ways exactly the ways its calls take
  | over every combination of its parameters: statements
  | starting where their first decision does are never taken
  | for that decision.
  ) do |t|
    sources = SEEDS.to_h do |seed|
      grammar = MethodGrammar.new(seed, reuse: true, first: :held)
      [seed, grammar.source]
    end
    sources.each { |seed, source| t.write(source, "h#{seed}.rb") }
    t.start
    taken = sources.to_h do |seed, source|
      [seed, taken_ways(t, "h#{seed}.rb", source)]
    end
    listed = sources.to_h do |seed, source|
      [seed, listed_ways(source, "h#{seed}.rb")]
    end
    assert_equal taken, listed
  end

  test 'Pq3L13', %w(
  | Every method MethodGrammar generates rescued from SEEDS, its
  | raises caught by its own rescue, loads under path coverage
  | and, on every combination of its parameters, returns or raises
  | exactly as it does when Ruby loads it plainly.
  ) do |t|
    sources = SEEDS.to_h do |seed|
      [seed, MethodGrammar.new(seed, rescued: true).source]
    end
    sources.each { |seed, source| t.write(source, "q#{seed}.rb") }
    t.start
    plain = sources.transform_values { outcomes(plainly(_1)) }
    covered = sources.to_h do |seed, _|
      [seed, outcomes(t.load("q#{seed}.rb")::Snippet)]
    end
    assert_equal plain, covered
  end

  test 'Pq3L14', %w(
  | For every method MethodGrammar generates rescued from SEEDS,
  | and for that method broken by dropping its last end, path
  | coverage's whole rewrite, its reaches, entries and rescue
  | marks too, parses exactly when the source does.
  ) do
    sources = SEEDS.flat_map do |seed|
      source = MethodGrammar.new(seed, rescued: true).source
      [source, source.sub(/end\s*\z/, '')]
    end
    expected = sources.map { parses?(_1) }
    actual = sources.map { parses?(whole_rewrite_of(_1)) }
    assert_equal expected, actual
  end

  test 'Pq3L15', %w(
  | Every way a call witnesses, over every combination of the
  | parameters of every method MethodGrammar generates rescued
  | from SEEDS, as its call trace records it, is one MethodWays
  | lists, so no call takes a way the flow does not count. Only
  | the raises written in the method can raise, so many listed
  | rescue ways are never taken; none is asserted taken.
  ) do |t|
    sources = SEEDS.to_h do |seed|
      [seed, MethodGrammar.new(seed, rescued: true).source]
    end
    sources.each { |seed, source| t.write(source, "w#{seed}.rb") }
    t.start
    missing = sources.to_h do |seed, source|
      name = "w#{seed}.rb"
      taken = witnessed_ways(t, name)
      [seed, (taken - listed_set(source, name)).to_a]
    end
    assert_equal SEEDS.to_h { [_1, []] }, missing
  end

  test 'Pq3L16', %w(
  | Every method MethodGrammar generates looped from SEEDS, whose
  | loop's passes can end with next or break, loads under path
  | coverage and, on every combination of its parameters, returns
  | or raises exactly as it does when Ruby loads it plainly.
  ) do |t|
    sources = looped_sources
    sources.each { |seed, source| t.write(source, "n#{seed}.rb") }
    t.start
    plain = sources.transform_values { outcomes(plainly(_1)) }
    covered = sources.to_h do |seed, _|
      [seed, outcomes(t.load("n#{seed}.rb")::Snippet)]
    end
    assert_equal plain, covered
  end

  test 'Pq3L17', %w(
  | For every method MethodGrammar generates looped from SEEDS,
  | and for that method broken by dropping its last end, path
  | coverage's whole rewrite parses exactly when the source does.
  ) do
    sources = looped_sources.values.flat_map do |source|
      [source, source.sub(/end\s*\z/, '')]
    end
    expected = sources.map { parses?(_1) }
    actual = sources.map { parses?(whole_rewrite_of(_1)) }
    assert_equal expected, actual
  end

  test 'Pq3L18', %w(
  | For every method MethodGrammar generates looped from SEEDS,
  | the ways its calls witness over every combination of its
  | parameters are exactly the ways MethodWays lists. No way
  | taken is missing, and no way listed is never taken, so a
  | next or a break ends its pass where the flow says it does.
  ) do |t|
    sources = looped_sources
    sources.each { |seed, source| t.write(source, "m#{seed}.rb") }
    t.start
    mismatched = sources.to_h do |seed, source|
      name = "m#{seed}.rb"
      taken = witnessed_ways(t, name)
      listed = listed_set(source, name)
      [seed, [(taken - listed).to_a, (listed - taken).to_a]]
    end
    assert_equal SEEDS.to_h { [_1, [[], []]] }, mismatched
  end

  test 'Pq3L19', %w(
  | Every method MethodGrammar generates nested from SEEDS, which
  | starts with a begin and its rescue, a rescue modifier, or a
  | begin whose rescue retries, loads under path coverage and, on
  | every combination of its parameters, returns or raises exactly
  | as it does when Ruby loads it plainly.
  ) do |t|
    sources = nested_sources
    sources.each { |seed, source| t.write(source, "b#{seed}.rb") }
    t.start
    plain = sources.transform_values { outcomes(plainly(_1)) }
    covered = sources.to_h do |seed, _|
      [seed, outcomes(t.load("b#{seed}.rb")::Snippet)]
    end
    assert_equal plain, covered
  end

  test 'Pq3L20', %w(
  | For every method MethodGrammar generates nested from SEEDS,
  | and for that method broken by dropping its last end, path
  | coverage's whole rewrite parses exactly when the source does.
  ) do
    sources = nested_sources.values.flat_map do |source|
      [source, source.sub(/end\s*\z/, '')]
    end
    expected = sources.map { parses?(_1) }
    actual = sources.map { parses?(whole_rewrite_of(_1)) }
    assert_equal expected, actual
  end

  test 'Pq3L21', %w(
  | Every way a call witnesses, over every combination of the
  | parameters of every method MethodGrammar generates nested from
  | SEEDS, is one MethodWays lists. Only the raises written in the
  | method can raise, so many listed rescue ways are never taken;
  | none is asserted taken.
  ) do |t|
    sources = nested_sources
    sources.each { |seed, source| t.write(source, "c#{seed}.rb") }
    t.start
    missing = sources.to_h do |seed, source|
      name = "c#{seed}.rb"
      taken = witnessed_ways(t, name)
      [seed, (taken - listed_set(source, name)).to_a]
    end
    assert_equal SEEDS.to_h { [_1, []] }, missing
  end

  private

  # { seed => source } of the method MethodGrammar generates nested
  # from each of SEEDS.
  def nested_sources
    SEEDS.to_h { [_1, MethodGrammar.new(_1, first: :nested).source] }
  end

  # { seed => source } of the method MethodGrammar generates looped
  # from each of SEEDS.
  def looped_sources
    SEEDS.to_h { [_1, MethodGrammar.new(_1, first: :loop).source] }
  end

  # The ways Snippet's run, in the file name loaded under fixture's
  # run, witnesses over every combination of its parameters, as its
  # call trace records them and MethodWays.witnessed inlines them.
  def witnessed_ways(fixture, name)
    snippet = fixture.load(name)::Snippet
    arity = snippet.method(:run).arity
    [true, false].repeated_permutation(arity).each do |args|
      call(snippet, args)
    end
    ways = PathCoverage.recorder.trace.ways.fetch("#{name}:4:2", {})
    ways.keys.to_set { PathCoverage::MethodWays.witnessed(_1) }
        .reduce(Set[], :|)
  end

  # The ways MethodWays lists for Snippet's run in source, the
  # file name, each ordered as a call's would be.
  def listed_set(source, name)
    listed = PathCoverage::MethodWays.of(source, name)
    listed.fetch("#{name}:4:2").to_set do |way|
      PathCoverage::MethodWays.ordered(way)
    end
  end

  # Path coverage's whole rewrite of source, as the kernel makes
  # it when source loads: its decisions, reaches, entries and
  # rescue marks.
  def whole_rewrite_of(source)
    decisions = PathCoverage::Manifest.decisions(source, 'k.rb')
    args = [source, 'k.rb', decisions]
    loops = PathCoverage::MethodLoops.of(*args)
    rescues = PathCoverage::RescueForks.found(source, 'k.rb')
    PathCoverage.rewritten(args, [loops, rescues])
  end

  # The ways PathsWays lists through the one flow of source, the
  # file name, each way's labels in order, and the ways in order.
  def listed_ways(source, name)
    listed = PathCoverage::WayAlgebras::Listed
    ways = PathCoverage::PathsWays.of(source, name, listed)
    ways.values.first.map(&:sort).uniq.sort
  end

  # The distinct ways the Snippet of the file name, source,
  # loaded under fixture's run, takes over every combination of
  # its parameters, each as listed_ways gives them.
  def taken_ways(fixture, name, source)
    snippet = fixture.load(name)::Snippet
    decisions = PathCoverage::Manifest.decisions(source, name)
    rows = PathCoverage::MethodStatements.of(source, name,
                                             decisions)
    rows = rows.values.first
    arity = snippet.method(:run).arity
    ways = [true, false].repeated_permutation(arity).map do |args|
      way_on(snippet, args, rows, decisions)
    end
    ways.uniq.sort
  end

  # The way snippet's run takes on args: the label of each path of
  # a row of rows that the call counted, as recorded_labels gives
  # them, in order.
  def way_on(snippet, args, rows, decisions)
    before = recorded_labels(rows, decisions)
    call(snippet, args)
    after = recorded_labels(rows, decisions)
    (after - before).map(&:first).sort
  end

  # [[row key, path index], count] for each path of a decision
  # row of rows recorded so far, the index among its decision's
  # possible paths, in decisions, and [[row key, 0], runs] for
  # each other row, a return or a raise, reached.
  def recorded_labels(rows, decisions)
    names = rows.map(&:name)
    reached = PathCoverage.recorder.reached.slice(*names)
    path_labels(names, decisions) +
      reached.map { |name, n| [[key(name), 0], n] }
  end

  # [[row key, path index], count] for each path recorded so far
  # of the decision of each of names, rows' names, the index
  # among its decision's possible paths, in decisions.
  def path_labels(names, decisions)
    paths = PathCoverage.recorder.decision_paths.slice(*names)
    paths.flat_map do |name, counts|
      possible = decision_paths(decisions.fetch(name))
      counts.map { |path, n| [[key(name), possible.index(path)], n] }
    end
  end

  # The possible paths of condition.
  def decision_paths(condition)
    PathCoverage::DecisionPaths.possible(condition)
  end

  # The line:column key of a row's name.
  def key(name)
    name.split(':').last(2).join(':')
  end

  # Calls snippet's run with args, a Stop it raises being a way
  # of leaving like any other.
  def call(snippet, args)
    snippet.run(*args)
  rescue snippet::Stop
    nil
  end

  # The Snippet module source defines, loaded plainly, with no
  # path coverage.
  def plainly(source)
    wrapper = Module.new
    wrapper.module_eval(source)
    wrapper::Snippet
  end

  # What snippet's run gives on each combination of its
  # parameters, in order: its value, or :raised for a Stop.
  def outcomes(snippet)
    arity = snippet.method(:run).arity
    [true, false].repeated_permutation(arity).map do |args|
      snippet.run(*args)
    rescue snippet::Stop
      :raised
    end
  end

  # Path coverage's rewrite of source.
  def rewrite_of(source)
    decisions = PathCoverage::Manifest.decisions(source, 'k.rb')
    PathCoverage::Rewriter.rewrite(source, decisions)
  end

  # True when code parses with no errors.
  def parses?(code)
    Prism.parse(code).errors.empty?
  end
end
