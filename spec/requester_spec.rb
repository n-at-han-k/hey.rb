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

# Translated from requester/requester_test.go.

require "stringio"

require "async"
require "async/http/server"
require "async/http/endpoint"
require "io/endpoint/bound_endpoint"

require "hey/requester"

RSpec.describe Hey::Requester::Work do
  # Stands in for Go's httptest.NewServer: binds an ephemeral port, serves
  # `handler`, yields the URL, and tears the server down afterwards.
  def with_server(task, handler)
    bound = Async::HTTP::Endpoint.parse("http://127.0.0.1:0").bound
    port = bound.sockets.first.local_address.ip_port
    url = "http://127.0.0.1:#{port}"

    endpoint = Async::HTTP::Endpoint.new(
      URI.parse(url), bound, protocol: Async::HTTP::Protocol::HTTP11
    )
    server = Async::HTTP::Server.new(handler, endpoint)
    server_task = task.async { server.run }

    begin
      yield url
    ensure
      server_task.stop
      bound.close
    end
  end

  # Go's handlers return 200 with an empty body.
  def ok_response
    ::Protocol::HTTP::Response[200, {}, []]
  end

  # Mirrors Go's Header.Get, which returns only the first value.
  def header_get(headers, name)
    value = headers[name]
    value.is_a?(Array) ? value.first : value
  end

  # Go: TestN
  it "sends exactly N requests" do
    Sync do |task|
      count = 0
      handler = lambda do |request|
        request.finish
        count += 1
        ok_response
      end

      with_server(task, handler) do |url|
        req = Hey::Requester::Request.new("GET", url)
        # Go lets the summary go to stdout; captured here to keep spec output
        # readable. Nothing else about the run changes.
        w = described_class.new(request: req, n: 20, c: 2, writer: StringIO.new)
        w.run

        expect(count).to eq(20)
      end
    end
  end

  # Go: TestQps
  it "honours the QPS rate limit" do
    Sync do |task|
      count = 0
      handler = lambda do |request|
        request.finish
        count += 1
        ok_response
      end

      with_server(task, handler) do |url|
        req = Hey::Requester::Request.new("GET", url)
        w = described_class.new(request: req, n: 20, c: 2, qps: 1, writer: StringIO.new)

        work = task.async { w.run }
        # Go schedules the assertion with time.AfterFunc and waits on a
        # WaitGroup; here the example simply sleeps for the same second.
        sleep(1)
        expect(count).to be <= 2

        work.stop
      end
    end
  end

  # Go: TestRequest
  it "sends the configured URI, headers and basic auth" do
    Sync do |task|
      uri = nil
      content_type = nil
      some = nil
      auth = nil

      handler = lambda do |request|
        request.finish
        uri = request.path
        content_type = header_get(request.headers, "content-type")
        some = header_get(request.headers, "x-some")
        auth = header_get(request.headers, "authorization")
        ok_response
      end

      with_server(task, handler) do |url|
        header = ::Protocol::HTTP::Headers.new
        header.add("Content-type", "text/html")
        header.add("X-some", "value")
        req = Hey::Requester::Request.new("GET", url)
        req.headers = header
        req.set_basic_auth("username", "password")

        w = described_class.new(request: req, n: 1, c: 1, writer: StringIO.new)
        w.run

        expect(uri).to eq("/")
        expect(content_type).to eq("text/html")
        expect(some).to eq("value")
        expect(auth).to eq("Basic dXNlcm5hbWU6cGFzc3dvcmQ=")
      end
    end
  end

  # Go: TestBody
  it "sends the request body on every request" do
    Sync do |task|
      count = 0
      handler = lambda do |request|
        body = request.body&.join
        count += 1 if body == "Body"
        ok_response
      end

      with_server(task, handler) do |url|
        req = Hey::Requester::Request.new("POST", url, "Body")
        w = described_class.new(
          request: req, request_body: "Body", n: 10, c: 1, writer: StringIO.new
        )
        w.run

        expect(count).to eq(10)
      end
    end
  end
end
