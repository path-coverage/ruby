module PathCoverage
  # The part of the recorder that notes a case's patterns. Ruby
  # itself matches each pattern against the subject, or tests it
  # for truth in a case with no subject, in the code's own frame;
  # so no pattern's outcome is seen when it is matched. Instead
  # tried notes each pattern reached, which tells the pattern
  # reached before it did not match; took, first in a when arm,
  # tells the pattern last reached matched; missed, after the last
  # pattern, tells it did not; and settled, around the whole case,
  # tells a pattern still pending matched, its when arm having no
  # statements. A case that is a decision of its own is decided in
  # took and missed, before an arm that may leave runs; one nested
  # in another decision's leaf only notes, for that decision to
  # decide. It relies on its includer's trails, record and leave.
  module RecorderCases
    # Notes the index-th leaf of decision reached, a pattern whose
    # outcome is pending, the pattern pending before it not having
    # matched; returns pattern unchanged. decision is always under
    # way: a case is entered before its subject, and a case in a
    # leaf runs inside its decision's evaluation.
    def tried(decision, index, pattern)
      trail = trails(decision).last
      pending(trail, false)
      trail.pending = index
      pattern
    end

    # Notes that the pattern pending in decision, a case of its own,
    # matched, and decides it, as its arm is about to run.
    def took(decision)
      trail = trails(decision).last
      pending(trail, true)
      leave(trail, nil)
    end

    # Notes that the pattern pending in decision, a case of its own,
    # did not match, and decides it; returns no patterns.
    def missed(decision)
      trail = trails(decision).last
      pending(trail, false)
      leave(trail, nil)
      []
    end

    # Notes that the pattern pending in decision, around a case in
    # its leaf, matched.
    def took_within(decision)
      pending(trails(decision).last, true)
      nil
    end

    # Notes that the pattern pending in decision, around a case in
    # its leaf, did not match; returns no patterns.
    def missed_within(decision)
      pending(trails(decision).last, false)
      []
    end

    # Notes that a pattern still pending in decision when its case
    # ends matched, as only a when arm with no statements leaves it
    # so; returns value, the case's, unchanged.
    def settled(decision, value)
      pending(trails(decision).last, true)
      value
    end

    # Notes outcome as that of the pattern pending on trail, if
    # any, which is then pending no more.
    def pending(trail, outcome)
      index = trail&.pending
      return if index.nil?

      record(trail.decision, index, outcome)
      trail.pending = nil
    end
  end
end
