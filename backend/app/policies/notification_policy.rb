class NotificationPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def mark_read?
    record.user_id == user.id
  end

  class Scope < Scope
    def resolve
      scope.where(user_id: user.id)
    end
  end
end
