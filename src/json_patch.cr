require "json"

module JSONPatch
  VERSION = {{ `shards version "#{__DIR__}"`.chomp.stringify }}

  class Error < Exception; end

  class InvalidPatch < Error; end

  class InvalidOperation < Error; end

  class InvalidPointer < Error; end

  class MissingPath < Error
    getter path : String

    def initialize(@path : String, message : String? = nil)
      super(message || "path does not exist: #{@path}")
    end
  end

  class TestFailed < Error
    getter path : String

    def initialize(@path : String, message : String? = nil)
      super(message || "test failed at path: #{@path}")
    end
  end
end

require "./json_patch/pointer"
require "./json_patch/patch"
require "./json_patch/diff"
require "./json_patch/merge"
require "./ext/any"
