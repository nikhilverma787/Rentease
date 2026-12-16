class Current < ActiveSupport::CurrentAttributes
  attribute :user, :property, :occupancy, :request_id, :ip_address
end
