# Copyright 2014 Google Inc. All Rights Reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Translated from hey_test.go.
#
# Loaded, not required: no .rb suffix. It only runs main when it is the
# program being executed, so this just defines Hey::CLI.
load File.expand_path("../exe/hey", __dir__)

RSpec.describe Hey::CLI do
  # Go returns (match, err); the Ruby port raises instead, so the "errored"
  # assertions become raise_error expectations.
  describe ".parse_input_with_regexp" do
    # Go: TestParseValidHeaderFlag
    it "parses a valid header flag" do
      match = described_class.parse_input_with_regexp(
        "X-Something: !Y10K:;(He@poverflow?)", described_class::HEADER_REGEXP
      )

      expect(match[1]).to eq("X-Something")
      expect(match[2]).to eq("!Y10K:;(He@poverflow?)")
    end

    # Go: TestParseInvalidHeaderFlag
    it "rejects an invalid header flag" do
      expect do
        described_class.parse_input_with_regexp(
          "X|oh|bad-input: badbadbad", described_class::HEADER_REGEXP
        )
      end.to raise_error(ArgumentError)
    end

    # Go: TestParseValidAuthFlag
    it "parses a valid auth flag" do
      match = described_class.parse_input_with_regexp(
        "_coo-kie_:!!bigmonster@1969sid", described_class::AUTH_REGEXP
      )

      expect(match[1]).to eq("_coo-kie_")
      expect(match[2]).to eq("!!bigmonster@1969sid")
    end

    # Go: TestParseInvalidAuthFlag
    #
    # The input's only colon is followed by a space, which authRegexp's second
    # group forbids, so it does not parse. (The Go test's failure message says
    # "want no errors", but what it asserts is that an error is returned.)
    it "rejects an invalid auth flag" do
      expect do
        described_class.parse_input_with_regexp(
          "X|oh|bad-input: badbadbad", described_class::AUTH_REGEXP
        )
      end.to raise_error(ArgumentError)
    end

    # Go: TestParseAuthMetaCharacters
    it "parses an auth flag whose username contains regexp metacharacters" do
      expect do
        described_class.parse_input_with_regexp("plus+$*{:boom", described_class::AUTH_REGEXP)
      end.not_to raise_error
    end
  end
end
