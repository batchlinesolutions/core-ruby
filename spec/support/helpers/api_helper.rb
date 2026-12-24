module ApiHelper
  ADDRESS_API_RESPONSE = "spec/support/fixtures/address_response.json".freeze
  MENU_API_RESPONSE = "spec/support/fixtures/menu_response.json".freeze
  ORDER_API_RESPONSE = "spec/support/fixtures/order_response.json".freeze
  FULFILLMENT_API_RESPONSE =
    "spec/support/fixtures/fulfillment_response.json".freeze
  FULFILLMENTS_API_RESPONSE =
    "spec/support/fixtures/fulfillments_response.json".freeze
  ERROR_API_RESPONSE = "spec/support/fixtures/error_response.json".freeze
  V2_ERROR_API_RESPONSE =
    "spec/support/fixtures/error_response_v2.json".freeze
  INVENTORY_LEVELS_API_RESPONSE =
    "spec/support/fixtures/inventory_levels_response.json".freeze
  PRODUCT_API_RESPONSE =
    "spec/support/fixtures/product_response.json".freeze

  def authentication_response(access_token:)
    build_response body: { access_token: access_token }
  end

  def error_response(message: "Unknown error", http_status_code: 400, body: {})
    if body.blank?
      body = read_error_response
      body[:title] = message
    end
    build_response(body: body, http_status_code: http_status_code)
  end

  def stub_authentication(access_token: "indifferenttoken")
    response = authentication_response(access_token: access_token)
    stub_api_response response: response
  end

  def stub_partner_api_authentication(authenticated: true)
    api = Bls::Partner::Api.build
    allow(Bls::Partner::Api).to receive(:new).and_return(api)
    allow(api).to receive(:authenticated?).and_return(authenticated)
  end

  def stub_core_api_authentication(authenticated: true)
    api = Bls::Core::Api.build
    allow(Bls::Core::Api).to receive(:new).and_return(api)
    allow(api).to receive(:authenticated?).and_return(authenticated)
  end

  def stub_api_response(response: OpenStruct.new(body: "{}", code: 200),
                        http: double)
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request).and_return(response)
  end

  def build_stubbed_post(url: "http://example.com")
    request = Net::HTTP::Post.new(URI(url))
    allow(Net::HTTP::Post).to receive(:new).and_return(request)
    request
  end

  def build_stubbed_core_api_client
    client = Bls::Core::Api.build.client
    allow(Bls::ApiClient).to receive(:build).and_return(client)
    client
  end

  def build_response(body: {}, http_status_code: 200)
    OpenStruct.new(body: JSON.generate(body), code: http_status_code)
  end

  def build_encoded_token(id:, secret:)
    Base64.strict_encode64("#{id}:#{secret}")
  end

  def read_error_response
    parse_json_file(ERROR_API_RESPONSE)
  end

  def read_v2_error_response
    parse_json_file(V2_ERROR_API_RESPONSE)
  end

  def read_menu_api_response
    parse_json_file(MENU_API_RESPONSE)
  end

  def read_order_api_response
    parse_json_file(ORDER_API_RESPONSE)
  end

  def read_inventory_levels_api_response
    parse_json_file(INVENTORY_LEVELS_API_RESPONSE)
  end

  def read_product_api_response
    parse_json_file(PRODUCT_API_RESPONSE)
  end

  def build_menu_response(menu_id: "2023-01-01", menu_items: [])
    stubbed_response = read_menu_api_response
    stubbed_response[:id] = menu_id
    stubbed_response[:items] = menu_items
    stubbed_response
  end

  def build_order_response
    read_order_api_response
  end

  def build_address_response(valid: true)
    stubbed_response = parse_json_file(ADDRESS_API_RESPONSE)
    stubbed_response[:valid] = valid
    stubbed_response
  end

  def build_fulfillment_response(
    fulfillment_id: "65b597420cf24f90a541c19b3f003d04"
  )
    stubbed_response = parse_json_file(FULFILLMENT_API_RESPONSE)
    stubbed_response[:fulfillment_id] = fulfillment_id
    stubbed_response
  end

  def build_fulfillments_response
    parse_json_file(FULFILLMENTS_API_RESPONSE)
  end

  def build_inventory_levels_response
    read_inventory_levels_api_response
  end

  def build_product_response(product_id: "string")
    stubbed_response = read_product_api_response
    stubbed_response[:code] = product_id
    stubbed_response
  end

  def stubbed_menu_items
    response = read_menu_api_response
    response[:items]
  end

  def stub_menu_items(number_of_items: nil)
    response = stubbed_menu_items
    however_many_items = number_of_items || response.size
    response.first(however_many_items)
  end

  protected

  def parse_json_file(path)
    JSON.parse(File.read(path), symbolize_names: true)
  end
end
