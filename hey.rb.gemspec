# frozen_string_literal: true

require_relative "lib/hey/version"

Gem::Specification.new do |spec|
  spec.name = "hey.rb"
  spec.version = Hey::VERSION
  spec.authors = ["Nathan Kidd"]
  spec.email = ["nathankidd@hey.com"]
  spec.license = "Apache-2.0"

  spec.summary = "An HTTP load generator. A Ruby port of rakyll/hey, built on async-http."
  spec.description = "hey sends load to a web application and reports a latency " \
    "histogram, percentile distribution and per-phase timings. A file-by-file Ruby " \
    "port of rakyll/hey: goroutines and channels become Async tasks and queues, and " \
    "net/http becomes async-http. The gem is named hey.rb because hey was taken."
  spec.homepage = "https://github.com/n-at-han-k/hey.rb"

  spec.required_ruby_version = ">= 3.2"

  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  # LICENSE and NOTICE ship because the Apache License asks for both: section
  # 4(a) wants every recipient given a copy of the licence, and 4(d) wants the
  # attribution notices carried along with it. The notice is what credits the
  # Go original this was translated from.
  spec.files = Dir.glob(
    ["{exe,lib}/**/*", "LICENSE", "NOTICE", "README.md", "CHANGELOG.md"],
    base: __dir__,
  )

  spec.bindir = "exe"
  spec.executables = ["hey"]
  spec.require_paths = ["lib"]

  spec.add_dependency "async", "~> 2.46"
  spec.add_dependency "async-http", "~> 0.105"
  spec.add_dependency "base64", "~> 0.3"
  # Ruby 3.4 ships erb 4, and 6 is current; the API used here is the same in
  # both. Bounded rather than open-ended, which `gem build` warns about.
  spec.add_dependency "erb", ">= 4.0", "< 7"
  spec.add_dependency "io-endpoint", "~> 0.19"
  spec.add_dependency "protocol-http", "~> 0.72"

  # GemKit::Deprecate declares a deprecation as a dated promise: the
  # replacement, and the version the old name stops existing in.
  spec.add_dependency "gem_kit", "~> 0.2"
end
