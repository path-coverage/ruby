require 'prism'
require_relative 'condition'
require_relative 'evaluated'
require_relative 'leaving'
require_relative 'manifest_blocks'
require_relative 'manifest_case'
require_relative 'manifest_chains'
require_relative 'manifest_choices'
require_relative 'manifest_disabled'
require_relative 'manifest_folding'
require_relative 'manifest_ignoring'
require_relative 'manifest_writes'
require_relative 'decision'

module PathCoverage
  # Finds every condition decision in source without running it: each
  # outermost &&, ||, and or or, each ternary, if, unless and case,
  # with the conditions nested in it.
  module Manifest
    # { decision => Condition } for each decision in source, none of
    # them named by an operator in ignored; a call to a method
    # named in present, as a &.'s receiver, is never nil, and a
    # call to one named in nonempty, eg any?, is true exactly
    # when its receiver has items. None is on a line not
    # analysed, as ManifestDisabled.lines gives them.
    def self.decisions(source, path, ignored = [], present = [],
                       nonempty = [])
      collector = ConditionSites.new(path, ignored,
                                     [present, nonempty])
      parsed = Prism.parse(source)
      parsed.value.accept(collector)
      disabled = ManifestDisabled.lines(source, parsed, path)
      collector.decisions.reject do |name, _|
        disabled.include?(name.split(':')[-2].to_i)
      end
    end

    # The source and decisions of the covered file at full_path.
    def self.parse(full_path, config)
      source = source_of(full_path)
      path = config.relative(full_path)
      treated = %w[present nonempty].map { config.treated(_1, path) }
      ignored = config.ignored
      { source:,
        decisions: decisions(source, path, ignored, *treated) }
    end

    # The text of the file at full_path, its bytes as written, in
    # the encoding Ruby reads it in, its magic comment's, else
    # UTF-8, as Prism finds it: so byte offsets index it, and its
    # characters count as Ruby counts them. Bytes that encoding
    # cannot read, as in a file Ruby could not load, are binary
    # text, each byte a character of its own.
    def self.source_of(full_path)
      bytes = File.binread(full_path)
      encoding = Prism.parse(bytes).source.encoding
      text = bytes.dup.force_encoding(encoding)
      text.valid_encoding? ? text : bytes
    end

    # True for a leaf tested for truth that is a flip-flop, eg
    # (i == 3)..(i == 5), or one through parentheses, a ! or not,
    # an && or an ||, each of which a condition passes through: so
    # its condition alone makes it a flip-flop, which, passed to a
    # call, would build a Range. A flip-flop under an if or ?:
    # inside the leaf, or in a block, has a condition of its own.
    def self.flip_flop?(node)
      node.type == :flip_flop_node ||
        conditioned(node).any? { flip_flop?(_1) }
    end

    # The expressions a condition on node passes into: the
    # statements in parentheses, both sides of an && or ||, and the
    # receiver of a ! or not; none for any other node.
    def self.conditioned(node)
      case node.type
      when *PASSING then node.compact_child_nodes
      when :call_node then negated(node)
      else []
      end
    end

    # The nodes a condition passes into each child of.
    PASSING = %i[
      parentheses_node statements_node and_node or_node
    ].freeze

    # [the receiver of node, a call, when it is a ! or not], none
    # for any other call.
    def self.negated(node)
      node.name == :! ? [node.receiver].compact : []
    end

    # True for an expression that is no bare argument, so a
    # rewrite wrapping it in another call must parenthesise it.
    # Prism decides: the expression is bare only when, as a call's
    # argument after another, it parses whole, eg `id.size == 6`,
    # but not `id.include? 'N'`, `not x`, `x in y` or `x if y`.
    # After another, since a rewrite's call passes it last, and a
    # lone argument may be a command call where a later one may not.
    def self.bare_less?(node)
      Prism.parse("f(0, #{node.slice})").errors.any?
    end

    # Literals and lambdas, whose value is truthy by their form;
    # a constant is not among them, as it can hold nil or false.
    TRUTHY_TYPES = %i[
      string_node integer_node symbol_node array_node hash_node
      true_node lambda_node
    ].freeze
    FALSY_TYPES = %i[nil_node false_node].freeze

    # Ruby raises TypeError on assigning nil or false to these.
    TRUTHY_GLOBALS = %i[$stdout $stderr].freeze

    # The one outcome a leaf can have, eg :truthy for `Clock.new`
    # or a literal, :falsy for `nil`; nil for a leaf that can
    # have either.
    def self.fixed_outcome(node)
      return :falsy if FALSY_TYPES.include?(node.type)

      :truthy if truthy_only?(node)
    end

    # True for a leaf that can never be falsy.
    def self.truthy_only?(node)
      TRUTHY_TYPES.include?(node.type) || new_call?(node) ||
        truthy_global?(node)
    end

    # True for a call to new, eg `Clock.new`.
    def self.new_call?(node)
      node.type == :call_node && node.name == :new
    end

    # True for $stdout or $stderr, which can never be falsy.
    def self.truthy_global?(node)
      node.type == :global_variable_read_node &&
        TRUTHY_GLOBALS.include?(node.name)
    end

    # Collects each decision and its Condition.
    class ConditionSites < Prism::Visitor
      include Evaluated::Visitor
      include ManifestBlocks
      include ManifestCase
      include ManifestChains
      include ManifestChoices
      include ManifestFolding
      include ManifestIgnoring
      include ManifestWrites

      # Starts with no decisions found, to find none named by an
      # operator in ignored, and to take a call to a method named
      # in present as never nil, and to one in nonempty as true
      # exactly when its receiver has items.
      def initialize(path, ignored, (present, nonempty))
        @path = path
        @ignored = ignored
        @present = present
        @nonempty = nonempty
        @decisions = {}
        @notes = nil
        @inner = nil
        super()
      end

      # The decisions found so far.
      attr_reader :decisions

      OPERATOR_TYPES = %i[and_node or_node].freeze

      # Notes an && or and decision.
      def visit_and_node(node)
        add_decision(node)
      end

      # Notes an || or or decision.
      def visit_or_node(node)
        add_decision(node)
      end

      # Notes a ternary or an if decision, a modifier if included,
      # its arms included.
      def visit_if_node(node)
        add_decision(node)
      end

      # Notes an unless decision, a modifier unless included, its
      # arms included.
      def visit_unless_node(node)
        add_decision(node)
      end

      # Notes a case decision: every case is one.
      def visit_case_node(node)
        add_decision(node)
      end

      # Notes a &. chain as a decision, or a block method's call, when
      # its block's every call can be seen; any other call is no
      # decision, though a condition inside it may be.
      def visit_call_node(node)
        return add_decision(node) if safe_chain?(node)
        return super unless block_decision?(node)

        add_decision(node)
      end

      # Notes node as a decision, named where it starts: an if or an
      # unless at its keyword; its site node's node_id, so node is
      # the one node known as it. It claims its place first, so a
      # decision found inside one of its leaves or arms follows it.
      # While a leaf is being visited, any decision is collected as
      # part of that leaf instead, as it is part of one expression.
      def add_decision(node)
        return visit_child_nodes(node) if ignored?(node)
        return @inner << nested_condition_of(node) if @inner

        decision = Decision.at(@path, decision_loc(node))
        @decisions[decision] = nil
        outer = @notes
        @notes = { commands: [], flip_flops: [], fixed: {} }
        condition = scoped { condition_of(node) }
        @decisions[decision] =
          condition.with(**@notes, site: node.node_id)
        @notes = outer
      end

      # node as a Condition, operands and all, named by its
      # operator as written; a ternary is named ?:, an if if and
      # an unless unless, their operands a predicate and arms; a
      # case case, its operands its arms; a write ||= or &&=, its
      # operands its target and its right side; a &. chain &., its
      # operands its receivers.
      def condition_of(node)
        return write_condition(node) if write?(node)
        return choice_of(node) if CHOICE_TYPES.include?(node.type)
        return case_condition(node) if node.type == :case_node
        return call_condition(node) if node.type == :call_node

        Condition.new(
          operator: node.operator, operands: operands_of(node),
          extent: extent_of(node)
        )
      end

      # node's operands: a chain of the same operator flattened
      # into one list, the other operator nested as a Condition,
      # as is a &. chain, its value its last leaf, an operand that
      # leaves the method an Arm, eg return t in x or return t,
      # anything else a leaf's byte range.
      def operands_of(node)
        [node.left, node.right].flat_map { operands_in(_1, node) }
      end

      # The operands written, one side of node, stands for, as
      # operands_of gives them.
      def operands_in(written, node)
        operand = grouped(written)
        return [leaf(operand)] if ignored?(operand)
        return [Leaving.arm(operand)] if Leaving.word(operand)
        return operands_of(operand) if operand.type == node.type
        return [condition_of(operand)] if operator?(operand)
        if safe_chain?(operand)
          return [chain_condition(operand, value: true)]
        end

        [leaf(operand)]
      end

      # The byte range of node as written.
      def extent_of(node)
        loc = node.location
        loc.start_offset...loc.end_offset
      end

      # True for an &&, ||, and or or node.
      def operator?(node)
        OPERATOR_TYPES.include?(node.type)
      end

      # The byte range of a leaf operand, noted among its decision's
      # commands and fixed leaves where it is one; or, when decisions
      # that fold are found inside it, the leaf with them nested.
      def leaf(operand)
        inner = leaf_decisions(operand)
        loc = operand.location
        range = loc.start_offset...loc.end_offset
        note_leaf(operand, range, tested: true)
        nonempty = nonempty_call?(operand, inner)
        contained(inner, range, nonempty:)
      end

      # The one statement inside a parenthesised operand, or the
      # operand itself.
      def grouped(operand)
        return operand unless operand.type == :parentheses_node

        body = operand.body
        statements = body ? body.body : []
        statements.size == 1 ? statements.first : operand
      end
    end
  end
end
