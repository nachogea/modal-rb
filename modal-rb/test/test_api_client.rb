require_relative "test_helper"

class TestApiClient < Minitest::Test
  FakeStub = Struct.new(:response) do
    attr_reader :calls

    def app_list(request, call_options)
      @calls ||= []
      @calls << [request, call_options]
      response
    end
  end

  def test_api_client_initialization
    client = Modal::ApiClient.new
    assert_instance_of Modal::ApiClient, client
    assert_respond_to client, :call
    assert_respond_to client, :stub
    assert client.instance_variable_get(:@stub).is_a?(Modal::Client::ModalClient::Stub)
  end

  def test_modal_client_is_lazy
    assert_nil Modal.instance_variable_get(:@client)

    client = Modal.client

    assert_instance_of Modal::ApiClient, client
    assert_same client, Modal.client
  end

  def test_from_credentials_builds_independent_clients
    client_a = Modal::ApiClient.from_credentials(
      token_id: "ak-tenant-a",
      token_secret: "as-tenant-a"
    )
    client_b = Modal::ApiClient.from_credentials(
      token_id: "ak-tenant-b",
      token_secret: "as-tenant-b"
    )

    assert_equal "ak-tenant-a", client_a.profile[:token_id]
    assert_equal "as-tenant-a", client_a.profile[:token_secret]
    assert_equal "ak-tenant-b", client_b.profile[:token_id]
    assert_equal "as-tenant-b", client_b.profile[:token_secret]
  end

  def test_call_uses_explicit_client_credentials
    response = Object.new
    fake_stub = FakeStub.new(response)
    client = Modal::ApiClient.from_credentials(
      token_id: "ak-tenant-a",
      token_secret: "as-tenant-a"
    )
    client.instance_variable_set(:@stub, fake_stub)

    assert_same response, client.call(:app_list, Modal::Client::AppListRequest.new)

    _request, call_options = fake_stub.calls.first
    metadata = call_options[:metadata]
    assert_equal "ak-tenant-a", metadata["x-modal-token-id"]
    assert_equal "as-tenant-a", metadata["x-modal-token-secret"]
  end

  def test_mock_call
    with_mocked_client do
      mock_response = Minitest::Mock.new
      mock_response.expect(:status, 200)
      mock_response.expect(:body, {status: "success", data: []})

      mock_api_client.expect(:call, mock_response, [:app_list, Modal::Client::AppListRequest])

      response = mock_api_client.call(:app_list, Modal::Client::AppListRequest.new(
        environment_name: Modal::Config.environment_name
      ))

      assert_equal 200, response.status
      body = response.body
      assert_equal "success", body[:status]
      assert_instance_of Array, body[:data]
      assert_empty body[:data]

      mock_api_client.verify
    end
  end
end
