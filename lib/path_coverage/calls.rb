# The calls rewritten code makes, each handed to the kernel's
# one recorder. Like the kernel, this file loads before any
# covered file and is never itself instrumented.
module PathCoverage
  # The call rewritten code makes around each operand; returns
  # value unchanged.
  def self.record(decision, index, value)
    @recorder.record(decision, index, value)
  end

  # The call rewritten code makes before a decision's first leaf,
  # decision having size leaves; returns the evaluation's trail.
  def self.enter(decision, size)
    @recorder.enter(decision, size)
  end

  # The call rewritten code makes around a decision as a whole,
  # with the trail enter gave it; returns value unchanged.
  def self.leave(trail, value)
    @recorder.leave(trail, value)
  end

  # The call rewritten code makes around a case's pattern, the
  # index-th leaf of decision, noting it reached; returns pattern
  # unchanged, for the case to match or test as written.
  def self.tried(decision, index, pattern)
    @recorder.tried(decision, index, pattern)
  end

  # The call rewritten code makes first in a when arm of a case
  # that is decision, noting its pattern matched and deciding it.
  def self.took(decision)
    @recorder.took(decision)
  end

  # The call rewritten code splats after the last pattern of a case
  # that is decision, noting no pattern matched and deciding it;
  # returns no patterns.
  def self.missed(decision)
    @recorder.missed(decision)
  end

  # The call rewritten code makes first in a when arm of a case in
  # decision's leaf, noting its pattern matched.
  def self.took_within(decision)
    @recorder.took_within(decision)
  end

  # The call rewritten code splats after the last pattern of a case
  # in decision's leaf, noting no pattern matched; returns no
  # patterns.
  def self.missed_within(decision)
    @recorder.missed_within(decision)
  end

  # The call rewritten code makes around a case in decision, noting
  # a when arm with no statements matched; returns value, the
  # case's, unchanged.
  def self.settled(decision, value)
    @recorder.settled(decision, value)
  end

  # The call rewritten code makes around the right side of a
  # write nested in decision, its target the decision's at-th leaf,
  # outcome being the target's when it runs; returns value
  # unchanged.
  def self.written_at(decision, at, outcome, value)
    @recorder.written_at(decision, at, outcome, value)
  end

  # The call rewritten code makes around a write nested in decision,
  # its target the decision's at-th leaf, skipped being the target's
  # outcome when its right side never ran; returns value
  # unchanged.
  def self.settle(decision, at, skipped, value)
    @recorder.settle(decision, at, skipped, value)
  end

  # The call rewritten code makes before a block method's call
  # nested in decision runs, its receiver the decision's at-th leaf;
  # returns the decision's trail.
  def self.begin_items(decision, at)
    @recorder.begin_items(decision, at)
  end

  # The call rewritten code makes around the block's expression
  # of a stop-early block method nested in decision, its receiver the
  # decision's at-th leaf; returns value unchanged.
  def self.item_at(decision, at, value)
    @recorder.item_at(decision, at, value)
  end

  # The call rewritten code makes around the block's expression
  # of an every-item block method nested in decision, its receiver
  # the decision's at-th leaf; returns value unchanged.
  def self.answer_at(decision, at, value)
    @recorder.answer_at(decision, at, value)
  end

  # The call rewritten code makes around a block method's call
  # nested in decision, its receiver the decision's at-th leaf,
  # with the trail begin_items gave it; returns value unchanged.
  def self.end_items(decision, at, trail, value)
    @recorder.end_items(decision, at, trail, value)
  end

  # The call rewritten code makes around a &. receiver, the
  # index-th leaf of decision, its chain's leaves starting at first;
  # returns value unchanged.
  def self.present(decision, index, first, value)
    @recorder.present(decision, index, first, value)
  end

  # The call rewritten code makes around a &. chain's value, the
  # index-th leaf of decision, its chain's leaves starting at first;
  # returns value unchanged.
  def self.chained(decision, index, first, value)
    @recorder.chained(decision, index, first, value)
  end

  # The call rewritten code makes before each statement that is
  # no decision, counting its run.
  def self.reach(name)
    @recorder.reach(name)
  end

  # The call rewritten code makes first in each block body holding
  # a row: a pass of the loop named name.
  def self.pass(name)
    @recorder.pass(name)
  end

  # The call rewritten code makes around the last statement of a
  # body with a rescue. It notes that the fork named name
  # completed, its body running to its end. It returns value
  # unchanged.
  def self.completed(name, value)
    @recorder.completed(name, value)
  end

  # The call rewritten code makes first in the body of the rescue
  # numbered number of the rescue fork named name. It notes that
  # this rescue ran.
  def self.rescued(name, number)
    @recorder.rescued(name, number)
  end

  # The call rewritten code makes around the rescue of a rescue
  # modifier, its rescue numbered number of the rescue fork named
  # name. It notes that this rescue ran, and returns value
  # unchanged.
  def self.ran(name, number, value)
    @recorder.rescued(name, number)
    value
  end
end
