# frozen_string_literal: true

RSpec.describe Bls::ApiClient do
  describe ".build" do
    it "sets the api" do
      api = Bls::Partner::Api.new

      result = Bls::ApiClient.build(api)

      expect(result.api).to eq(api)
    end

    it "sets the authentication" do
      api = Bls::Partner::Api.new
      auth = Bls::Authorization::Bearer.new(token: "1234")
      allow(api).to receive(:authentication).and_return(auth)

      result = Bls::ApiClient.build(api)

      expect(result.authentication).to eq(auth)
    end
  end

  describe "#execute_request" do
    it "sets the authorization bearer header" do
      stub_api_response
      request = build_stubbed_post
      api = Bls::Partner::Api.new
      auth = Bls::Authorization::Bearer.new(token: "1234")
      client = Bls::ApiClient.new(api: api,
                                               authentication: auth)
      allow(Bls::Authorization::Bearer).to receive(:new).
        and_return(auth)
      header = "Bearer 1234"

      client.execute_request(request: request, uri: request.uri)

      expect(request["Authorization"]).to eq(header)
    end

    it "makes the request" do
      request = build_stubbed_post
      http_client = double
      allow(http_client).to receive(:request)
      stub_api_response http: http_client
      client = Bls::ApiClient.new

      client.execute_request(request: request, uri: request.uri)

      expect(http_client).to have_received(:request).with(request).once
    end

    it "parses the response body as JSON" do
      request = build_stubbed_post
      http_client = double
      response = OpenStruct.new(code: 200)
      stub_api_response response: response, http: http_client
      client = Bls::ApiClient.new
      allow(JSON).to receive(:parse)

      client.execute_request(request: request, uri: request.uri)

      expect(JSON).to have_received(:parse)
    end

    it "returns the HTTP status of the response" do
      request = build_stubbed_post
      stub_api_response response: build_response(http_status_code: 422)
      client = Bls::ApiClient.new

      result = client.execute_request(request: request, uri: request.uri)

      expect(result.status).to eq(422)
    end

    context "the response code is 204" do
      it "does not attempt to parse to response body as JSON" do
        request = build_stubbed_post
        http_client = double
        response = OpenStruct.new(code: 204)
        stub_api_response response: response, http: http_client
        client = Bls::ApiClient.new
        allow(JSON).to receive(:parse)

        client.execute_request(request: request, uri: request.uri)

        expect(JSON).not_to have_received(:parse)
      end
    end

    context "the response code is 301" do
      it "does not attempt to parse to response body as JSON" do
        request = build_stubbed_post
        http_client = double
        response = OpenStruct.new(code: 301)
        stub_api_response response: response, http: http_client
        client = Bls::ApiClient.new
        allow(JSON).to receive(:parse)

        client.execute_request(request: request, uri: request.uri)

        expect(JSON).not_to have_received(:parse)
      end
    end

    context "the response code is 401" do
      it "raises a Bls::AuthenticationError" do
        request = build_stubbed_post
        http_client = double
        response = OpenStruct.new(code: 401)
        stub_api_response response: response, http: http_client
        api = Bls::Partner::Api.new
        client = Bls::ApiClient.new(api: api)

        expect {
          client.execute_request(request: request, uri: request.uri)
        }.to raise_error(Bls::AuthenticationError)
      end

      it "resets the apis authentication" do
        request = build_stubbed_post
        http_client = double
        response = OpenStruct.new(code: 401)
        stub_api_response response: response, http: http_client
        api = Bls::Partner::Api.new
        client = Bls::ApiClient.new(api: api)
        allow(api).to receive(:reset_authentication)

        begin
          client.execute_request(request: request, uri: request.uri)
        rescue Bls::AuthenticationError
        end

        expect(api).to have_received(:reset_authentication)
      end
    end
  end

  describe "#post" do
    it "performs a post request" do
      stub_api_response
      body = { test: "yes" }
      client = Bls::ApiClient.new
      allow(Net::HTTP::Post).to receive(:new).and_call_original

      client.post(path: "http://test.com/orders", body: body)

      expect(Net::HTTP::Post).to have_received(:new)
    end

    it "assigns a body to the request" do
      stub_api_response
      body = { test: "yes" }
      client = Bls::ApiClient.new
      path = "http://test.com/orders"
      request = Net::HTTP::Post.new(URI(path))
      allow(Net::HTTP::Post).to receive(:new).and_return(request)

      client.post(path: path, body: body)

      expect(request.body).to eq(body.to_json)
    end

    it "assigns the given headers to the request" do
      stub_api_response
      client = Bls::ApiClient.new
      request = build_stubbed_post(url: "http://test.com/orders")

      client.post(path: "http://test.com/orders", body: {},
                  headers: { "X-Idempotency-Key" => "key-1" })

      expect(request["X-Idempotency-Key"]).to eq("key-1")
    end

    it "executes the request" do
      stub_api_response
      body = { test: "yes" }
      client = Bls::ApiClient.new
      allow(client).to receive(:execute_request).and_call_original

      client.post(path: "http://test.com/orders", body: body)

      expect(client).to have_received(:execute_request)
    end

    context "when authorization is provided" do
      it "executes the request with authorization" do
        stub_api_response
        body = { test: "yes" }
        auth = Bls::Authorization::Bearer.new(token: "1234")
        client = Bls::ApiClient.new(authentication: auth)
        request = Net::HTTP::Post.new(URI("http://test.com/orders"))
        allow(Net::HTTP::Post).to receive(:new).and_return(request)

        client.post(path: "http://test.com/orders", body: body)

        expect(request["Authorization"]).to eq(auth.header)
      end
    end
  end

  describe "#delete" do
    it "performs a delete request" do
      stub_api_response
      client = Bls::ApiClient.new
      allow(Net::HTTP::Delete).to receive(:new).and_call_original

      client.delete(path: "http://test.com/orders/1")

      expect(Net::HTTP::Delete).to have_received(:new)
    end

    context "when authorization is provided" do
      it "executes the request with authorization" do
        stub_api_response
        auth = Bls::Authorization::Bearer.new(token: "1234")
        client = Bls::ApiClient.new(authentication: auth)
        request = Net::HTTP::Delete.new(URI("http://test.com/orders/1"))
        allow(Net::HTTP::Delete).to receive(:new).and_return(request)

        client.delete(path: "http://test.com/orders/1")

        expect(request["Authorization"]).to eq(auth.header)
      end
    end
  end

  describe "#get" do
    it "performs a get request" do
      stub_api_response
      client = Bls::ApiClient.new
      allow(Net::HTTP::Get).to receive(:new).and_call_original

      client.get(path: "http://test.com/orders/1")

      expect(Net::HTTP::Get).to have_received(:new)
    end

    context "when authorization is provided" do
      it "executes the request with authorization" do
        stub_api_response
        auth = Bls::Authorization::Bearer.new(token: "1234")
        client = Bls::ApiClient.new(authentication: auth)
        request = Net::HTTP::Get.new(URI("http://test.com/orders/1"))
        allow(Net::HTTP::Get).to receive(:new).and_return(request)

        client.get(path: "http://test.com/orders/1", authorization: auth)

        expect(request["Authorization"]).to eq(auth.header)
      end
    end

    context "when no params are provided" do
      it "requests the path without a query string" do
        stub_api_response
        client = Bls::ApiClient.new
        allow(Net::HTTP::Get).to receive(:new).and_call_original

        client.get(path: "http://test.com/api/fulfillments")

        expect(Net::HTTP::Get).to have_received(:new).with(
          URI("http://test.com/api/fulfillments")
        )
      end
    end

    context "when params are provided" do
      it "adds the params as part of the query string" do
        stub_api_response
        client = Bls::ApiClient.new
        allow(Net::HTTP::Get).to receive(:new).and_call_original

        client.get(path: "http://test.com/api/fulfillments",
                   params: { delivery_date_from: "2024-02-13",
                             delivery_date_to: nil, order_id: "abc" })

        expect(Net::HTTP::Get).to have_received(:new).with(
          URI("http://test.com/api/fulfillments?" \
              "delivery_date_from=2024-02-13&order_id=abc")
        )
      end
    end

    context "when the path already has a query string" do
      it "keeps the query string alongside the params" do
        stub_api_response
        client = Bls::ApiClient.new
        allow(Net::HTTP::Get).to receive(:new).and_call_original

        client.get(path: "http://test.com/api/fulfillments?page=1",
                   params: { order_id: "abc" })

        expect(Net::HTTP::Get).to have_received(:new).with(
          URI("http://test.com/api/fulfillments?page=1&order_id=abc")
        )
      end
    end

    context "when the params are nil" do
      it "requests the path without a query string" do
        stub_api_response
        client = Bls::ApiClient.new
        allow(Net::HTTP::Get).to receive(:new).and_call_original

        client.get(path: "http://test.com/api/fulfillments", params: nil)

        expect(Net::HTTP::Get).to have_received(:new).with(
          URI("http://test.com/api/fulfillments")
        )
      end
    end
  end
end
