struct JSON::Any
  def at(pointer : String) : JSON::Any
    value = at?(pointer)
    raise JSONPatch::MissingPath.new(pointer) unless value
    value
  end

  def at?(pointer : String) : JSON::Any?
    JSONPatch::Pointer.eval(self, pointer)
  end

  def has?(pointer : String) : Bool
    !at?(pointer).nil?
  end

  def merge(patch : JSON::Any) : JSON::Any
    JSONPatch.merge(self, patch)
  end

  def apply(patch : JSON::Any | JSONPatch::Patch) : JSON::Any
    resolved = patch.is_a?(JSONPatch::Patch) ? patch : JSONPatch::Patch.new(patch)
    resolved.apply_to(self)
  end

  def diff(after : JSON::Any) : JSONPatch::Patch
    JSONPatch.diff(self, after)
  end
end
