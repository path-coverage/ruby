require_relative 'base'
require_relative 'chain'

module PathCoverage
  module Kinds
    # A case, its operands its whens' and else's arms, each when
    # trying its patterns in turn until one matches. Ruby itself
    # matches each pattern, or tests it for truth in a case with no
    # subject, in the code's own frame, so $~ and a private ===
    # behave as written: the instrumentation only notes which
    # pattern each try reached and which arm the case took.
    module Case
      extend Base

      OPERATORS = %w[case].freeze

      # The ways node can be evaluated: as the chain of its whens'
      # conditions.
      def self.ways(node, fixed)
        whens = node.operands.filter_map(&:body)
        Chain.ways(node.with(operands: whens), fixed)
      end

      # What a case decision's leave call wraps: the whole case, to
      # its end, as its arms run inside it.
      def self.trailed(condition)
        condition.whole
      end

      # Its node in a decision's tree from its arms, built in order so
      # its whens' patterns pair with path entries left to right:
      # a when is taken on each path one of its patterns matched,
      # and the else on each none did. A case's value is that of
      # no choice, so is nil.
      def self.node(source, condition, outcomes, leaves)
        matched = []
        operands = condition.operands.map do |arm|
          arm_node(source, arm, matched, [outcomes, leaves])
        end
        cells = Array.new(outcomes.size)
        { operator: 'case', cells:, operands: }
      end

      # One arm's node, its cells whether each column took it;
      # matched holds the cells of each when before it, and a
      # when's own are added.
      def self.arm_node(source, arm, matched, (outcomes, leaves))
        condition = arm.body
        body = if condition
                 labelled(DecisionTree.node(source, condition,
                                            outcomes, leaves))
               end
        matched << body[:cells].map { |cell| cell == true } if body
        cells = body ? matched.last : unmatched(matched, outcomes)
        text = DecisionTree.text_of(source, arm)
        { arm: arm.kind, text:, leaves: arm.leaves, cells:, body: }
      end

      # body, a when's node, labelled when, as it is written, when
      # its operator is TRUTHY_WHEN.
      def self.labelled(body)
        return body unless body[:operator] == TRUTHY_WHEN

        body.merge(label: 'when')
      end

      # Whether each column matched none of its whens' patterns:
      # a when's cell is true where it matched.
      def self.unmatched(matched, outcomes)
        outcomes.each_index.map do |column|
          !matched.map { |taken| taken[column] }.include?(true)
        end
      end

      # Its patterns need pattern calls.
      def self.own_calls?
        true
      end

      # { pattern range => the opening of its tried call } for the
      # patterns of inner, a case whose patterns are among leaves,
      # decision's. The call notes its pattern reached and gives
      # back what it is passed, so the case takes the pattern, or a
      # splat's items, as written.
      def self.calls(decision, inner, leaves)
        inner.leaves.to_h do |range|
          index = leaves.index(range)
          [range,
           "PathCoverage.tried(#{decision.inspect}, #{index}, "]
        end
      end

      # The inserts besides its patterns' calls for inner, a case
      # in decision: a took first in each when arm with statements,
      # noting the pattern last reached matched before the arm
      # runs; a missed after the last pattern, which gives no
      # patterns, noting the pattern last reached did not match;
      # and a settled around the whole, noting the match of a when
      # arm with no statements, which neither notes. A case that
      # is decision itself decides it in took and missed, as its
      # arms may leave; one nested in a decision's leaf only notes
      # its patterns' outcomes, for that decision to decide.
      def self.inserts(decision, inner, _at, _commands)
        called = [decision.inspect, inner.site ? '' : '_within']
        whens = inner.operands.select(&:body)
        settled = "PathCoverage.settled(#{decision.inspect}, "
        [*took_inserts(whens, called),
         missed_insert(whens.last, called),
         *Rewriter.wrap(settled, inner.whole, :bare, :kind)]
      end

      # A took call, a statement of its own, first in each of whens
      # with statements, called being [the decision's name, the
      # calls' suffix]. It is outside the reach of the arm's first
      # statement, as the case is decided before its arm runs.
      def self.took_inserts(whens, (name, suffix))
        rank = [Float::INFINITY, Rewriter::LAYERS.index(:arm)]
        whens.select(&:extent).map do |arm|
          call = "PathCoverage.took#{suffix}(#{name}); "
          [arm.extent.begin, call, rank]
        end
      end

      # A missed call after the last pattern of last, a case's last
      # when, called being [the decision's name, the calls' suffix].
      def self.missed_insert(last, (name, suffix))
        call = ", *PathCoverage.missed#{suffix}(#{name})"
        [last.body.extent.end, call, [0, Rewriter::LAYERS.index(:leaf)]]
      end
    end
  end
end
