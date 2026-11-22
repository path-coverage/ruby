require_relative 'paths_forks'
require_relative 'paths_regions'
require_relative 'paths_rescues'
require_relative 'manifest'
require_relative 'method_statements'
require_relative 'decision_paths'

module PathCoverage
  # How the rows of each flow nest: for each row, the decision it
  # runs inside, the arm of that decision it is in, and the paths of
  # that decision on which it runs, so a reader can tell which paths
  # reach a row, and count the paths through a flow as a whole.
  module PathsTree
    # The place of a row inside no other row's decision.
    TOP = { 'parent' => nil, 'in' => nil, 'on' => nil,
            'leaf' => nil, 'gives' => nil }.freeze

    # Example: def f(a); if a then 1 end; end gives the value
    # row 1 its parent, the if, in its then arm, on its path 0.
    # { def decision => { "line:column" => { 'parent' =>, 'in' =>,
    # 'on' =>, 'leaf' =>, 'gives' => } } } for each def in
    # source, a row keyed by where it is named. parent is the
    # "line:column" of the decision the row runs inside, in the name
    # of its arm, on the indices of that decision's possible paths,
    # as DecisionPaths.possible orders them, that run the row, leaf
    # the index of that decision's leaf holding it, and gives, for a
    # row whose decision is the whole of that leaf, the leaf's
    # outcome on each of the row's own possible paths, nil where
    # not known; each nil where it does not apply.
    def self.of(source, path, decisions = nil)
      decisions = Manifest.decisions(source, path) if decisions.nil?
      flows = MethodStatements.of(source, path, decisions)
      flows.transform_values { nested(source, decisions, _1) }
    end

    # { "line:column" => its place } for each of rows, a flow's,
    # each placed in the innermost region of another row's
    # decision holding all of its own decision's code, or, for a
    # row that is no decision, where it starts: a decision
    # starting where its child does, eg an || whose first operand
    # is an any?, holds that child, and is not held by it. Each of
    # forks, { loop's name => [its bytes, its body's] }, as
    # LoopForks gives them, is placed too. So is each of rescues,
    # { fork's name => [its rescues, its bytes, its body's, [each
    # rescue's body's]] }, as RescueForks gives them. scopes is
    # [forks, rescues].
    def self.nested(source, decisions, rows, scopes = [{}, {}])
      regions = row_regions(source, decisions, rows) +
                PathsForks.regions(*scopes)
      places = rows_placed(source, rows, [decisions, regions])
      PathsForks.placed(places, scopes, regions)
    end

    # { "line:column" => its place } for each of rows, a flow's,
    # among regions, as nested places them.
    def self.rows_placed(source, rows, (decisions, regions))
      starts = line_starts(source)
      rows.to_h do |row|
        at = starts[row.line - 1] + row.column
        decision = row.decision ? decisions.fetch(row.decision) : nil
        span = decision ? decision.extent : at...(at + 1)
        key = key_of(row)
        [key, placed(key, span, regions, decision)]
      end
    end

    # The regions of the decisions of rows, a flow's, decisions being
    # { decision => Condition }.
    def self.row_regions(source, decisions, rows)
      rows.select(&:decision).flat_map do |row|
        condition = decisions.fetch(row.decision)
        PathsRegions.of(source, key_of(row), condition)
      end
    end

    # The place of the row keyed key, its code the bytes span,
    # decision its Condition, nil for a row that is no decision:
    # in the decision owning the smallest region of another row
    # holding span, as place gives it; TOP for a row in no such
    # region.
    def self.placed(key, span, regions, decision)
      holding = holding(key, span, regions)
      inner = smallest(holding)
      return TOP if inner.nil?

      owner = inner.owner
      own = holding.group_by(&:owner).fetch(owner)
      place(owner, own).merge(leaf_place(own, decision))
    end

    # The leaf and gives of a row's place, own being the regions
    # of its parent holding it, decision its Condition: the index of
    # the innermost leaf holding it; and, when decision is the whole
    # of that leaf and the leaf's outcome is its truthiness,
    # decision's value on each of its possible paths, as its kind
    # gives them, the leaf's outcome there. A leaf whose outcome is
    # a match, or a presence, takes none, as a value does not give
    # it. Neither for a row that is no decision, a return or a
    # raise, which gives its parent nothing.
    def self.leaf_place(own, decision)
      return { 'leaf' => nil, 'gives' => nil } if decision.nil?

      leaf = smallest(own.reject(&:arm))
      whole = leaf&.tested && decision.extent == leaf.range
      gives = whole ? DecisionPaths.values(decision) : nil
      { 'leaf' => leaf&.leaf, 'gives' => gives }
    end

    # The regions of regions holding all of the bytes span, but
    # for those of the row keyed key itself.
    def self.holding(key, span, regions)
      held = regions.group_by do |region|
        region.owner != key && region.range.cover?(span)
      end
      held.fetch(true, [])
    end

    # A row's place in the decision of the row keyed owner, own being
    # the regions of that decision holding the row: the innermost arm
    # of them, nil for none, and the paths on which every one of
    # them runs, as the row runs only where all of them do.
    def self.place(owner, own)
      arm = smallest(own.select(&:arm))
      on = own.map(&:on).reduce(:&)
      { 'parent' => owner, 'in' => arm&.arm, 'on' => on }
    end

    # The region of regions with the fewest bytes; nil for none.
    def self.smallest(regions) = regions.min_by { _1.range.size }

    # The "line:column" key of row, from its name.
    def self.key_of(row) = key_at(row.name)

    # The "line:column" key of the row or loop named name.
    def self.key_at(name) = name.split(':').last(2).join(':')

    # The byte offset where each line of source starts, first
    # line first.
    def self.line_starts(source)
      source.each_line.reduce([0]) do |starts, line|
        starts << (starts.last + line.bytesize)
      end
    end
  end
end
