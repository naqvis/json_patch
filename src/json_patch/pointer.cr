module JSONPatch
  module Pointer
    extend self

    def decode_token(token : String) : String
      token.gsub("~1", "/").gsub("~0", "~")
    end

    def tokens(pointer : String) : Array(String)?
      return [] of String if pointer.empty?
      return nil unless pointer.starts_with?('/')
      pointer[1..].split('/').map { |tok| decode_token(tok) }
    end

    def eval(doc : JSON::Any, pointer : String) : JSON::Any?
      toks = tokens(pointer)
      raise InvalidPointer.new("pointer must start with '/': #{pointer}") unless toks
      current = doc
      toks.each do |token|
        case raw = current.raw
        when Hash
          return nil unless raw.has_key?(token)
          current = raw[token]
        when Array
          return nil unless token == "-" || token.matches?(/^-?(0|[1-9]\d*)$/)
          idx = token == "-" ? raw.size - 1 : token.to_i
          return nil if idx < 0 || idx >= raw.size
          current = raw[idx]
        else
          return nil
        end
      end
      current
    end
  end
end
