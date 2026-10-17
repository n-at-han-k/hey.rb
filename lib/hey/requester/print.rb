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

# Translated from requester/print.go.
#
# Hey supports two output formats: summary and CSV
#
# The summary output presents a number of statistics about the requests in a
# human-readable format, including:
# - general statistics: requests/second, total runtime, and average, fastest,
#   and slowest requests.
# - a response time histogram.
# - a percentile latency distribution.
# - statistics (average, fastest, slowest) on the stages of the requests.
#
# The comma-separated CSV format is proceeded by a header, and consists of the
# following columns:
# 1. response-time:  Total time taken for request (in seconds)
# 2. DNS+dialup:     Time taken to establish the TCP connection (in seconds)
# 3. DNS:            Time taken to do the DNS lookup (in seconds)
# 4. Request-write:  Time taken to write full request (in seconds)
# 5. Response-delay: Time taken to first byte received (in seconds)
# 6. Response-read:  Time taken to read full response (in seconds)
# 7. status-code:    HTTP status code of the response (e.g. 200)
# 8. offset:         The time since the start of the benchmark when the
#                    request was started. (in seconds)

require "erb"
require "json"

module Hey
  module Requester
    # Go's text/template becomes ERB here. The two built-in templates below are
    # transliterated from the Go originals, whitespace included, so the output
    # is byte-identical; ERB happens to treat the newline after a `<% %>` tag
    # the same way Go templates do for this layout.
    #
    # As in Go, an -o value other than "" or "csv" is itself treated as a
    # user-supplied template.
    def self.new_template(output)
      output_tmpl =
        case output
        when nil, "" then DEFAULT_TMPL
        when "csv" then CSV_TMPL
        else output
        end

      ERB.new(output_tmpl)
    end

    # The helper functions exposed to templates; the Go original registers
    # these in a template.FuncMap.
    module TemplateFunctions
      def jsonify(value)
        JSON.generate(value)
      rescue JSON::GeneratorError
        value.to_json
      end

      def format_number(duration)
        format("%4.4f", duration)
      end

      def format_number_int(duration)
        format("%d", duration)
      end

      def histogram(buckets)
        max = 0
        buckets.each do |b|
          v = b.count
          max = v if v > max
        end

        res = +""
        buckets.each_index do |i|
          # Normalize bar lengths.
          bar_len = 0
          bar_len = (buckets[i].count * 40 + max / 2) / max if max > 0
          res << format("  %4.3f [%s]\t|%s\n", buckets[i].mark, buckets[i].count,
                        BAR_CHAR * bar_len)
        end
        res
      end
    end

    # The object a template is evaluated against. It exposes the report
    # snapshot as `r` (Go's dot) alongside the helper functions.
    class TemplateContext
      include TemplateFunctions

      attr_reader :r

      def initialize(report)
        @r = report
      end

      def render(template)
        template.result(binding)
      end
    end

    DEFAULT_TMPL = <<~'TMPL'

      Summary:
        Total:	<%= format_number(r.total) %> secs
        Slowest:	<%= format_number(r.slowest) %> secs
        Fastest:	<%= format_number(r.fastest) %> secs
        Average:	<%= format_number(r.average) %> secs
        Requests/sec:	<%= format_number(r.rps) %>
        <% if r.size_total > 0 %>
        Total data:	<%= r.size_total %> bytes
        Size/request:	<%= r.size_req %> bytes<% end %>

      Response time histogram:
      <%= histogram(r.histogram) %>

      Latency distribution:<% r.latency_distribution.each do |d| %>
        <%= d.percentage %>%% in <%= format_number(d.latency) %> secs<% end %>

      Details (average, fastest, slowest):
        DNS+dialup:	<%= format_number(r.avg_conn) %> secs, <%= format_number(r.conn_max) %> secs, <%= format_number(r.conn_min) %> secs
        DNS-lookup:	<%= format_number(r.avg_dns) %> secs, <%= format_number(r.dns_max) %> secs, <%= format_number(r.dns_min) %> secs
        req write:	<%= format_number(r.avg_req) %> secs, <%= format_number(r.req_max) %> secs, <%= format_number(r.req_min) %> secs
        resp wait:	<%= format_number(r.avg_delay) %> secs, <%= format_number(r.delay_max) %> secs, <%= format_number(r.delay_min) %> secs
        resp read:	<%= format_number(r.avg_res) %> secs, <%= format_number(r.res_max) %> secs, <%= format_number(r.res_min) %> secs

      Status code distribution:<% r.status_code_dist.sort.each do |code, num| %>
        [<%= code %>]	<%= num %> responses<% end %>

      <% if r.error_dist.length > 0 %>Error distribution:<% r.error_dist.sort.each do |err, num| %>
        [<%= num %>]	<%= err %><% end %><% end %>
    TMPL

    CSV_TMPL = <<~'TMPL'.chomp
      response-time,DNS+dialup,DNS,Request-write,Response-delay,Response-read,status-code,offset<% r.lats.each_index do |i| %>
      <%= format_number(r.lats[i]) %>,<%= format_number(r.conn_lats[i]) %>,<%= format_number(r.dns_lats[i]) %>,<%= format_number(r.req_lats[i]) %>,<%= format_number(r.delay_lats[i]) %>,<%= format_number(r.res_lats[i]) %>,<%= format_number_int(r.status_codes[i]) %>,<%= format_number(r.offsets[i]) %><% end %>
    TMPL
  end
end
