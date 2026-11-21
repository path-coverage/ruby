require_relative 'loop_forks'
require_relative 'paths_tree'
require_relative 'paths_ways'
require_relative 'method_statements'
require_relative 'rescue_forks'
require_relative 'way_algebras'

module PathCoverage
  # The paths of each def's flow rows that its method can take:
  # those on some way through the flow, as PathsWays folds it,
  # and any taken that it rules out, which are counted, never
  # dropped, and reported. Paths combined count these, where paths
  # alone count each decision's paths on its own.
  # recorded is [paths, reached]: paths as Result#paths gives it,
  # and reached as Recorder#reached does, nil when not known.
  # scopes is a def's [loop forks, rescue forks, forking], as
  # scopes_of gives them, the scopes its flow is folded with.
  module PathsContext
    # Example: { "k.rb:1:0" => [2, 3] } for ship, its first row's
    # 2 paths both taken, its second's 1 path, of 2, that its
    # method can take, not taken.
    # Each def's flow total in source, at path, [taken, size], its
    # rows' taken as MethodStatements.taken gives them, a row not
    # known counting as not taken, and its size their paths as rows
    # gives them. forking says whether loops fork.
    def self.totals(source, path, recorded, decisions, forking)
      scopes = scopes_of(source, path, forking)
      flows = MethodStatements.of(source, path, decisions)
      flows.to_h do |key, rows|
        shown = rows(source, decisions, rows, recorded,
                     scopes.fetch(key))
        seen = shown.filter_map(&:last).sum
        size = MethodStatements.size(shown.map { _1.first.paths })
        [key, [seen, size]]
      end
    end

    # Example: { "k.rb:1:0" => [{}, { "k.rb:3:2" => [...] }, false] }
    # for a def at line 1 with no loop and one rescue fork.
    # { def decision => its scopes } for each def in source, at
    # path: its loops, as LoopForks gives them, its rescue forks,
    # as RescueForks gives them, and forking, whether loops fork.
    def self.scopes_of(source, path, forking)
      forks = LoopForks.of(source, path)
      RescueForks.of(source, path).to_h do |key, rescues|
        [key, [forks.fetch(key), rescues, forking]]
      end
    end

    # [row, taken] for each of rows, a flow's in source: row with
    # as its paths how many of them its method can take or took,
    # as of gives them, and taken as MethodStatements.taken gives
    # it.
    def self.rows(source, decisions, rows, recorded, scopes)
      context = of(source, decisions, rows, recorded, scopes)
      shown = rows.zip(context).map do |row, (can, took)|
        row.with(paths: (can | took).size)
      end
      shown.zip(MethodStatements.taken(rows, *recorded))
    end

    # Example: [[[1], [1]], [[0, 1], [0]]] for return 0 if a, then
    # a ?: of b, called once with a false and b true.
    # [the indices of its paths its method can take, those taken]
    # for each of rows, a flow's in source: those on some way
    # through the flow folded with scopes, as WayAlgebras::Labelled
    # folds them, so each rescue's rows are an alternative to the
    # others'; and those taken, a return's or a raise's one path
    # index 0.
    def self.of(source, decisions, rows, recorded, scopes)
      labelled = WayAlgebras::Labelled
      labels = PathsWays.flow(source, decisions, rows, labelled,
                              [true, *scopes])
      by_key = labels.group_by(&:first)
      rows.map do |row|
        can = by_key.fetch(PathsTree.key_of(row), []).map(&:last)
        [can, taken_paths(row, *recorded)]
      end
    end

    # The indices of the paths of row taken: of its decision's
    # paths, those with a count in paths; for a return or a raise,
    # its one path when reached counts it, none when not, or when
    # reached is nil, not known.
    def self.taken_paths(row, paths, reached)
      decision = row.decision
      return reached.to_h.key?(row.name) ? [0] : [] if decision.nil?

      counts = paths.fetch(decision).map { _1[:count] }
      counts.each_with_index.map { |n, at| at if n.positive? }.compact
    end

    # Example: [["k.rb:5:11", [true]]], a ?:'s true path taken past
    # return 0 if a, a's local having been set by other code.
    # [name, path] for each path taken in files, { full path =>
    # {source:, decisions:} }, under config, that its method rules
    # out, as of finds them, as ruled_in gives them.
    def self.ruled_out(files, config, paths, reached)
      files.flat_map do |full_path, parsed|
        source, decisions = parsed.values_at(:source, :decisions)
        path = config.relative(full_path)
        scopes = scopes_of(source, path, config.loops?)
        flows = MethodStatements.of(source, path, decisions)
        flows.flat_map do |key, rows|
          ruled_in(source, decisions, rows, [paths, reached],
                   scopes.fetch(key))
        end
      end
    end

    # [name, path] for each path of rows, a flow's in source, taken
    # though its method rules it out: a decision's name and the
    # path, as paths has it; a return's or a raise's and nil.
    def self.ruled_in(source, decisions, rows, recorded, scopes)
      context = of(source, decisions, rows, recorded, scopes)
      paths = recorded.first
      rows.zip(context).flat_map do |row, (can, took)|
        (took - can).map { [row.name, path_at(row, _1, paths)] }
      end
    end

    # The path at index among those of row's decision, as paths
    # has it; nil for a return or a raise, which has no decision.
    def self.path_at(row, index, paths)
      decision = row.decision
      decision ? paths.fetch(decision)[index][:path] : nil
    end
  end
end
