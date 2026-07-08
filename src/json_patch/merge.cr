module JSONPatch
  def self.merge(target : JSON::Any, patch : JSON::Any) : JSON::Any
    return patch.clone if patch.raw.nil?
    return patch.clone unless target.as_h? && patch.as_h?

    result = target.as_h.clone
    patch.as_h.each do |k, v|
      if v.raw.nil?
        result.delete(k)
      else
        current = result[k]?
        result[k] = current && current.as_h? && v.as_h? ? merge(current, v) : v.clone
      end
    end
    JSON::Any.new(result)
  end

  def self.merge_patch(before : JSON::Any, after : JSON::Any) : JSON::Any
    bh = before.as_h?
    ah = after.as_h?
    if bh && ah
      result = Hash(String, JSON::Any).new
      bh.each do |k, v|
        if ah.has_key?(k)
          if v != ah[k]
            sub = merge_patch(v, ah[k])
            result[k] = sub unless sub.as_h? && sub.as_h.empty?
          end
        else
          result[k] = JSON::Any.new(nil)
        end
      end
      ah.each do |k, v|
        next if bh.has_key?(k)
        result[k] = v.clone
      end
      JSON::Any.new(result)
    else
      after.clone
    end
  end

  def self.compose(a : JSON::Any, b : JSON::Any) : JSON::Any
    return b.clone if b.raw.nil? || !b.as_h?
    return b.clone unless a.as_h?
    result = a.as_h.clone
    b.as_h.each do |k, v|
      if v.raw.nil?
        result.delete(k)
      else
        result[k] = v.clone
      end
    end
    JSON::Any.new(result)
  end
end
