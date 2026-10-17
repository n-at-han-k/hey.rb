# Copyright 2018 Google Inc. All Rights Reserved.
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

# Translated from requester/now_other.go (build tag: !windows).

module Hey
  module Requester
    # Process start, captured once, against which every measurement is taken.
    START_TIME = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    # now returns the elapsed duration, in seconds, using the stdlib monotonic
    # clock. The Go original returns a time.Duration; durations are plain
    # Floats of seconds throughout this port.
    def self.now
      Process.clock_gettime(Process::CLOCK_MONOTONIC) - START_TIME
    end
  end
end
