require_relative 'condition'

module PathCoverage
  # The part of the manifest's visitor that builds a case decision,
  # named case: its arms are its whens, each holding a when
  # condition of its patterns, and its else. Every case is one,
  # with a subject or none, and with splats among its patterns or
  # none: each pattern is a leaf, a splat one leaf for all its
  # items, and Ruby itself matches or tests it. It relies on its
  # includer's extent_of, statement_arm and known_outcome.
  module ManifestCase
    # A case as a Condition, its extent its case keyword to the
    # end of its subject, or of the keyword when it has none, as
    # its arms are statements; its whole the case to its end.
    def case_condition(node)
      subject = node.predicate
      subject&.accept(self)
      whens = node.conditions.map { when_arm(_1, subject) }
      start = node.case_keyword_loc.start_offset
      head = subject ? subject.location : node.case_keyword_loc
      Condition.new(
        operator: 'case',
        operands: [*whens, *case_else(node.else_clause)],
        extent: start...head.end_offset, whole: extent_of(node)
      )
    end

    # One when as an arm, its body a when condition whose leaves
    # are its patterns' byte ranges: matched against subject, so
    # never fixed; or, in a case with no subject, a TRUTHY_WHEN,
    # tested for truth, so fixed as a leaf is. Its extent is its
    # patterns as written, parentheses and splats included.
    def when_arm(clause, subject)
      tested = subject.nil?
      written = clause.conditions
      patterns = written.map { pattern_leaf(_1, tested:) }
      first, last = written.values_at(0, -1).map { extent_of(_1) }
      body = Condition.new(
        operator: tested ? TRUTHY_WHEN : 'when', operands: patterns,
        extent: first.begin...last.end
      )
      statement_arm(:when, clause.statements).with(body:)
    end

    # The byte range of pattern as a leaf: a splat's expression,
    # whose items are its patterns, eg xs in *xs; else the pattern
    # inside any parentheses, so a decision that is the whole of it
    # is the whole of the leaf. Either is an expression the case
    # takes as written when a call that gives it back stands in
    # its place. It is noted as a leaf is, tested for truth in a
    # case with no subject; a splat never is, as it tests each of
    # its items, so is never fixed. Decisions inside the pattern
    # are decisions of their own, even in a case in another's leaf,
    # so a decision that is the whole of a pattern gives it its
    # outcome.
    def pattern_leaf(pattern, tested:)
      scoped { pattern.accept(self) }
      splat = pattern.type == :splat_node
      node = splat ? pattern.expression : grouped(pattern)
      range = extent_of(node)
      note_leaf(node, range, tested: tested && !splat)
      range
    end

    # A case's else arm, none when it has no else.
    def case_else(clause)
      clause ? [statement_arm(:else, clause.statements)] : []
    end
  end
end
