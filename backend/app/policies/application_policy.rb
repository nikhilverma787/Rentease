class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def update?
    false
  end

  def destroy?
    false
  end

  private

  def manages_property?(property_id)
    return false unless user&.property_admin? && property_id.present?

    user.property_admins.active.exists?(property_id: property_id)
  end

  def owns_occupancy?(occupancy)
    return false unless user&.primary_resident? && occupancy.present?

    occupancy.primary_resident_id == user.id
  end

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NoMethodError, "You must define #resolve in #{self.class}"
    end

    private

    attr_reader :user, :scope
  end
end
