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

# Translated from requester/now_windows.go.
#
# The Go original reaches into kernel32.dll for QueryPerformanceCounter and
# QueryPerformanceFrequency, because Go's time.Now() on Windows used to have
# only millisecond resolution -- far too coarse for per-request latencies.
#
# CRuby does not have that problem: on Windows, Process::CLOCK_MONOTONIC is
# itself implemented on top of QueryPerformanceCounter, scaled by
# QueryPerformanceFrequency. So the correct translation of the Go file is to
# use the monotonic clock directly rather than to re-bind the DLL through
# Fiddle. The frequency is read here only so the resolution is reportable.

module Hey
  module Requester
    # Ticks per second of the underlying performance counter.
    QPC_FREQUENCY = begin
      resolution = Process.clock_getres(Process::CLOCK_MONOTONIC)
      resolution.positive? ? (1.0 / resolution).round : 0
    rescue StandardError
      0
    end

    # Process start, captured once, against which every measurement is taken.
    START_TIME = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    # now returns the elapsed duration, in seconds, using the
    # QueryPerformanceCounter-backed monotonic clock.
    def self.now
      Process.clock_gettime(Process::CLOCK_MONOTONIC) - START_TIME
    end
  end
end
