module JSONPatch
  def self.diff(before : JSON::Any, after : JSON::Any) : Patch
    ops = [] of JSON::Any
    append_diff(ops, "", before, after)
    Patch.new(ops)
  end

  private def self.append_diff(ops : Array(JSON::Any), path : String, before : JSON::Any, after : JSON::Any) : Nil
    return if before == after

    bh = before.as_h?
    ah = after.as_h?
    if bh && ah
      append_object_diff(ops, path, bh, ah)
      return
    end

    ba = before.as_a?
    aa = after.as_a?
    if ba && aa
      append_array_diff(ops, path, ba, aa)
      return
    end

    ops << op_object("replace", path, after)
  end

  private def self.append_object_diff(ops, path, before, after) : Nil
    before.each do |key, old_val|
      child = "#{path}/#{escape_segment(key)}"
      if new_val = after[key]?
        append_diff(ops, child, old_val, new_val)
      else
        ops << op_object("remove", child)
      end
    end
    after.each do |key, new_val|
      next if before.has_key?(key)
      ops << op_object("add", "#{path}/#{escape_segment(key)}", new_val)
    end
  end

  private def self.append_array_diff(ops, path, before, after) : Nil
    common = {before.size, after.size}.min
    common.times { |i| append_diff(ops, "#{path}/#{i}", before[i], after[i]) }
    (before.size - 1).downto(after.size) { |i| ops << op_object("remove", "#{path}/#{i}") }
    (common...after.size).each { |i| ops << op_object("add", "#{path}/#{i}", after[i]) }
  end

  private def self.op_object(op : String, path : String, value : JSON::Any? = nil) : JSON::Any
    h = {"op" => JSON::Any.new(op), "path" => JSON::Any.new(path)} of String => JSON::Any
    h["value"] = value if value
    JSON::Any.new(h)
  end

  private def self.escape_segment(segment : String) : String
    segment.gsub("~", "~0").gsub("/", "~1")
  end
end
