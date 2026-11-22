module PathCoverage
  # The operators whose predicate picks an arm.
  CHOICES = %w[?: if unless].freeze

  # The operator of a when in a case with no subject: its patterns
  # are tested for truth, as an ||'s operands are, where a when's
  # in a case with a subject are matched against it. Its label is
  # when, as it is written.
  TRUTHY_WHEN = 'when truthy'.freeze

  # The operator of a safe-navigation chain, eg user&.account.
  SAFE = '&.'.freeze

  # The operator of a leaf with decisions inside it, eg
  # ids.select { |i| i.odd? }.any? as an operand of an &&: its
  # operands are those decisions' Conditions, then the leaf's own byte
  # range, whose outcome is the leaf's value.
  CONTAINS = 'contains'.freeze

  # A &. receiver's outcome: not nil, so the call is made, false
  # included, or nil, so the rest of the chain is skipped.
  PRESENCE = ['not nil', 'nil'].freeze

  # The writes whose target decides whether their right side
  # runs, as an unless or an if decides its arm: x ||= v runs v
  # when x is false, x &&= v when x is true.
  WRITES = %w[||= &&=].freeze

  # The predicate outcome on which each choice takes its then
  # arm: an unless's is false, as is a ||= write's, and an || or
  # or's, whose leaving right side, eg x or return t, runs when
  # the operand before it is false.
  THEN_ON = Hash.new(true).merge(
    'unless' => false, '||=' => false, '||' => false, 'or' => false
  ).freeze

  # The methods that call their block an item at a time until
  # it decides, its last answer deciding the result.
  STOP_EARLY = %w[
    any? all? none? find detect find_index take_while
  ].freeze

  # How many passes a loop made in a call, as a step of its
  # way: none, one, or two or more.
  ITEMS = ['0 items', '1 item', '2+ items'].freeze

  # Every path a stop-early block method's call can take: its
  # block's last answer. How many items the block was called
  # with is a loop's question, so the receiver's leaf is nil.
  STOP_EARLY_PATHS = [[nil, true], [nil, false]].freeze

  # The methods that call their block with every item.
  EVERY_ITEM = %w[
    select filter reject partition count filter_map
  ].freeze

  # A block's answers over every item it was called with.
  ANSWERS = ['all true', 'all false', 'both'].freeze

  # Every path an every-item block method's call can take: its
  # block's answers. How many items the block was called with
  # is a loop's question, so the receiver's leaf is nil.
  EVERY_ITEM_PATHS = ANSWERS.map { [nil, _1] }.freeze

  # The block methods whose value follows from their path alone:
  # all but find and detect, whose found item may itself be nil.
  VALUED = [*STOP_EARLY - %w[find detect], *EVERY_ITEM].freeze

  # Every block method whose call is a decision, by its paths.
  BLOCK_PATHS = [
    *STOP_EARLY.map { |name| [name, STOP_EARLY_PATHS] },
    *EVERY_ITEM.map { |name| [name, EVERY_ITEM_PATHS] }
  ].to_h.freeze

  # One arm of a ternary, an if or an unless: kind is :then or
  # :else, extent its byte range, nil for an arm with no
  # statements, and body the Condition it is, when it is one,
  # else nil for a plain value or statements, which decide
  # nothing; leaves is Leaving's word for its code, return or
  # raise, nil for an arm that does not leave the method.
  Arm = Data.define(:kind, :extent, :body, :leaves)

  # The members a Condition need not be given: no command-call
  # or fixed leaves, no extent and no site.
  CONDITION_OPTIONAL = {
    commands: [].freeze, flip_flops: [].freeze, fixed: {}.freeze,
    extent: nil, site: nil
  }.freeze

  # One decision's condition as the manifest found it: its operator
  # and its operands, each the byte range of a leaf or a nested
  # Condition. A decision's commands are the byte ranges of its
  # leaves that are command calls, eg `ok? id`; its flip_flops are
  # the byte ranges of its leaves that are flip-flops, eg
  # (i == 3)..(i == 5), which only a condition makes one, each
  # through any parentheses, ! or not around it; its fixed are
  # { byte range => :truthy } for leaves that can have that one
  # outcome only, eg `Clock.new`. Its extent is the byte range
  # of the whole condition as written, eg a ternary's from its
  # predicate to its else arm, which its leaves alone cannot
  # give. Its site is the node_id Prism gives the node it is the
  # decision of, the same in every parse of the same source, so
  # that node, and no other starting where it does, is known as
  # the decision; nil for a Condition that is no decision of its
  # own, eg one nested in another's leaf, which no node is. Its
  # whole is the byte range of its node from start to end: its
  # extent, but for a case, whose extent ends at its subject while
  # its arms run on to its end, so that what wraps the case as a
  # whole can.
  Condition = Data.define(
    :operator, :operands, :commands, :flip_flops, :fixed, :extent,
    :whole, :site
  ) do
    # A condition of operator and operands, each member of
    # CONDITION_OPTIONAL given, or else its default; whole, when
    # not given, its extent.
    def initialize(operator:, operands:, **given)
      members = CONDITION_OPTIONAL.merge(given)
      whole = members.fetch(:whole) { members[:extent] }
      super(operator:, operands:, **members.except(:whole), whole:)
    end

    # The byte range of every leaf operand, left to right, a
    # ternary's arms' after its predicate's; a leaf's index here
    # is the index it is recorded under.
    def leaves
      operands.flat_map do |operand|
        case operand
        when Condition then operand.leaves
        when Arm then arm_leaves(operand)
        else [operand]
        end
      end
    end

    # The leaves of arm's body, none for an arm whose body is no
    # condition.
    def arm_leaves(arm)
      body = arm.body
      body ? body.leaves : []
    end
  end
end
