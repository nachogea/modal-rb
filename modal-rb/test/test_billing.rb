require_relative "test_helper"

class TestBilling < Minitest::Test
  FakeClient = Struct.new(:response) do
    attr_reader :method_name, :request

    def call(method_name, request)
      @method_name = method_name
      @request = request
      response
    end
  end

  def test_workspace_billing_report_builds_request_and_maps_response
    interval_start = Time.utc(2026, 6, 1, 0, 0, 0)
    item = Modal::Client::WorkspaceBillingReportItem.new(
      object_id: "ap-123",
      description: "test app",
      environment_name: "main",
      cost: "12.34",
      tags: {"team" => "infra"}
    )
    item.interval = Google::Protobuf::Timestamp.new(seconds: interval_start.to_i, nanos: interval_start.nsec)

    client = FakeClient.new([item])
    rows = Modal::Billing.workspace_billing_report(
      start: Time.utc(2026, 6, 1, 0, 0, 0),
      finish: Time.utc(2026, 6, 2, 0, 0, 0),
      resolution: "h",
      tag_names: ["team"],
      client: client
    )

    assert_equal :workspace_billing_report, client.method_name
    assert_instance_of Modal::Client::WorkspaceBillingReportRequest, client.request
    assert_equal Time.utc(2026, 6, 1, 0, 0, 0).to_i, client.request.start_timestamp.seconds
    assert_equal Time.utc(2026, 6, 2, 0, 0, 0).to_i, client.request.end_timestamp.seconds
    assert_equal "h", client.request.resolution
    assert_equal ["team"], client.request.tag_names

    assert_equal(
      [
        {
          object_id: "ap-123",
          description: "test app",
          environment_name: "main",
          interval_start: interval_start,
          cost: BigDecimal("12.34"),
          tags: {"team" => "infra"}
        }
      ],
      rows
    )
  end
end
