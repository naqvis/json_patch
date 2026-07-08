module JSONPatch
  def self.parse(input : String | IO) : Patch
    Patch.new(JSON.parse(input))
  end

  struct Patch
    include Enumerable(JSON::Any)

    private VALID_OPS = %w[add remove replace move copy test]

    @ops : Array(JSON::Any)

    def initialize(@ops : Array(JSON::Any))
    end

    delegate each, size, empty?, last, to_json, to: @ops

    def self.new(ops : JSON::Any)
      raise InvalidPatch.new("patch must be a JSON array") unless ops.as_a?
      array = ops.as_a
      array.each { |op| validate!(op) }
      new(array)
    end

    def apply_to(doc : JSON::Any) : JSON::Any
      work = doc.clone
      @ops.each { |op| work = apply_one(work, op) }
      work
    end

    private def self.validate!(op : JSON::Any) : Nil
      raise InvalidPatch.new("operation must be an object") unless op.as_h?
      h = op.as_h
      op_name = h["op"]?.try(&.as_s?) || raise InvalidPatch.new("operation missing 'op'")
      raise InvalidPatch.new("unsupported op: #{op_name}") unless VALID_OPS.includes?(op_name)
      raise InvalidPatch.new("operation missing 'path'") unless h["path"]?.try(&.as_s?)
      case op_name
      when "add", "replace", "test"
        raise InvalidPatch.new("op '#{op_name}' requires 'value'") unless h.has_key?("value")
      when "move", "copy"
        raise InvalidPatch.new("op '#{op_name}' requires 'from'") unless h["from"]?.try(&.as_s?)
      end
    end

    private def apply_one(work : JSON::Any, op : JSON::Any) : JSON::Any
      h = op.as_h
      case op_name = h["op"].as_s
      when "add"
        path = h["path"].as_s
        value = h["value"]
        return set_root(work, value) if path.empty?
        parent, key = parent_container(work, path)
        container_add(parent, key, value)
        work
      when "remove"
        path = h["path"].as_s
        raise MissingPath.new(path) if path.empty?
        parent, key = parent_container(work, path)
        container_remove(parent, key)
        work
      when "replace"
        path = h["path"].as_s
        value = h["value"]
        return set_root(work, value) if path.empty?
        parent, key = parent_container(work, path)
        container_set(parent, key, value)
        work
      when "move"
        apply_move(work, h)
      when "copy"
        apply_copy(work, h)
      when "test"
        apply_test(work, h)
        work
      else
        raise InvalidOperation.new("unsupported op: #{op_name}")
      end
    end

    private def apply_move(work : JSON::Any, h : Hash(String, JSON::Any)) : JSON::Any
      from = h["from"].as_s
      path = h["path"].as_s
      raise InvalidOperation.new("cannot move from root") if from.empty?
      src_parent, src_key = parent_container(work, from)
      value = child(src_parent, src_key) || raise MissingPath.new(from)
      container_remove(src_parent, src_key)
      if path.empty?
        set_root(work, value)
      else
        dst_parent, dst_key = parent_container(work, path)
        container_add(dst_parent, dst_key, value)
        work
      end
    end

    private def apply_copy(work : JSON::Any, h : Hash(String, JSON::Any)) : JSON::Any
      from = h["from"].as_s
      path = h["path"].as_s
      raise MissingPath.new(from) if from.empty?
      src_parent, src_key = parent_container(work, from)
      value = child(src_parent, src_key) || raise MissingPath.new(from)
      copy = value.clone
      if path.empty?
        set_root(work, copy)
      else
        dst_parent, dst_key = parent_container(work, path)
        container_add(dst_parent, dst_key, copy)
        work
      end
    end

    private def apply_test(work : JSON::Any, h : Hash(String, JSON::Any)) : Nil
      path = h["path"].as_s
      expected = h["value"]? || raise InvalidOperation.new("test op requires 'value'")
      actual = path.empty? ? work : child(*parent_container(work, path))
      raise TestFailed.new(path) unless actual && actual == expected
    end

    private def set_root(work : JSON::Any, value : JSON::Any) : JSON::Any
      JSON::Any.new(value.raw.dup)
    end

    private def parent_container(doc : JSON::Any, pointer : String) : {JSON::Any, String}
      toks = Pointer.tokens(pointer)
      raise InvalidPointer.new("pointer must start with '/': #{pointer}") unless toks
      raise MissingPath.new(pointer) if toks.empty?
      current = doc
      toks[0..-2].each do |token|
        raise MissingPath.new(pointer) unless current.raw.is_a?(Hash) || current.raw.is_a?(Array)
        current = child(current, token) || raise MissingPath.new(pointer)
      end
      {current, toks.last}
    end

    private def child(parent : JSON::Any, token : String) : JSON::Any?
      case raw = parent.raw
      when Hash
        raw[token]?
      when Array
        return nil unless token.matches?(/^-?(0|[1-9]\d*)$/)
        idx = token.to_i
        idx += raw.size if idx < 0
        return nil if idx < 0 || idx >= raw.size
        raw[idx]
      else
        nil
      end
    end

    private def container_add(parent : JSON::Any, key : String, value : JSON::Any) : Nil
      case raw = parent.raw
      when Hash
        raw[key] = value
      when Array
        if key == "-"
          raw << value
        else
          raise InvalidOperation.new("invalid array index: #{key}") unless key.matches?(/^-?(0|[1-9]\d*)$/)
          idx = key.to_i
          idx += raw.size if idx < 0
          raise InvalidOperation.new("index out of bounds: #{key}") if idx < 0 || idx > raw.size
          raw.insert(idx, value)
        end
      else
        raise InvalidOperation.new("cannot add to scalar")
      end
    end

    private def container_remove(parent : JSON::Any, key : String) : Nil
      case raw = parent.raw
      when Hash
        raise MissingPath.new(key) unless raw.has_key?(key)
        raw.delete(key)
      when Array
        raise InvalidOperation.new("invalid array index: #{key}") unless key.matches?(/^-?(0|[1-9]\d*)$/)
        idx = key.to_i
        idx += raw.size if idx < 0
        raise MissingPath.new(key) if idx < 0 || idx >= raw.size
        raw.delete_at(idx)
      else
        raise InvalidOperation.new("cannot remove from scalar")
      end
    end

    private def container_set(parent : JSON::Any, key : String, value : JSON::Any) : Nil
      case raw = parent.raw
      when Hash
        raise MissingPath.new(key) unless raw.has_key?(key)
        raw[key] = value
      when Array
        raise InvalidOperation.new("invalid array index: #{key}") unless key.matches?(/^-?(0|[1-9]\d*)$/)
        idx = key.to_i
        idx += raw.size if idx < 0
        raise MissingPath.new(key) if idx < 0 || idx >= raw.size
        raw[idx] = value
      else
        raise InvalidOperation.new("cannot set on scalar")
      end
    end
  end
end
