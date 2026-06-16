require "bigdecimal"

module Modal
  module Billing
    def self.workspace_billing_report(start:, finish: Time.now.utc, resolution: "d", tag_names: nil, client: Modal.client)
      request = Modal::Client::WorkspaceBillingReportRequest.new(
        resolution: resolution,
        tag_names: tag_names || []
      )
      request.start_timestamp = timestamp_from_time(start)
      request.end_timestamp = timestamp_from_time(finish)

      client.call(:workspace_billing_report, request).map do |item|
        {
          object_id: item["object_id"],
          description: item.description,
          environment_name: item.environment_name,
          interval_start: timestamp_to_time(item.interval),
          cost: BigDecimal(item.cost),
          tags: item.tags.to_h
        }
      end
    end

    def self.timestamp_from_time(value)
      time = to_utc_time(value)
      Google::Protobuf::Timestamp.new(seconds: time.to_i, nanos: time.nsec)
    end
    private_class_method :timestamp_from_time

    def self.to_utc_time(value)
      return value.utc if value.respond_to?(:utc)

      value.to_time.utc
    end
    private_class_method :to_utc_time

    def self.timestamp_to_time(timestamp)
      Time.at(timestamp.seconds, timestamp.nanos, :nanosecond).utc
    end
    private_class_method :timestamp_to_time
  end
end
