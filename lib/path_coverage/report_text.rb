module PathCoverage
  # The text the reports write, in UTF-8 as JSON and the console
  # take it. A covered file's text is read in its own source
  # encoding, so every string cut from it is transcoded here, where
  # it leaves the gem, and nowhere else.
  module ReportText
    # value with every String in it, at any depth of Hashes and
    # Arrays, in UTF-8: each character as written, and each byte
    # its encoding cannot read, or UTF-8 cannot hold, U+FFFD, so
    # characters still count as they did.
    def self.utf8(value)
      case value
      when String
        value.encode(Encoding::UTF_8, invalid: :replace,
                                      undef: :replace).scrub
      when Array then value.map { utf8(_1) }
      when Hash
        value.to_h { |key, item| [utf8(key), utf8(item)] }
      else value
      end
    end
  end
end
