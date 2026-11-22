module PathCoverage
  # Names a condition by where it starts in its file, so the
  # rewriter and the manifest agree on which decision is which.
  module Decision
    # "path:line:column" of node, eg "k.rb:2:2".
    def self.of(path, node)
      at(path, node.location)
    end

    # "path:line:column" of where loc starts, eg an if's keyword,
    # which a modifier if's statement comes before.
    def self.at(path, loc)
      "#{path}:#{loc.start_line}:#{loc.start_column}"
    end

    # Example: "src/a:b.rb" for "src/a:b.rb:2:2".
    # The path name names a decision in, all of it before its
    # line and column, a colon in the path kept.
    def self.path_of(name)
      name.sub(/:\d+:\d+\z/, '')
    end
  end
end
