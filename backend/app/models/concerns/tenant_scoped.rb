module TenantScoped
  extend ActiveSupport::Concern

  included do
    acts_as_tenant :property
    validates :property_id, presence: true
  end
end
