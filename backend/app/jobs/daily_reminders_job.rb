class DailyRemindersJob < ApplicationJob
  queue_as :default

  def perform
    TenantContext.with_rls_bypass do
      send_document_deadline_reminders
      send_bill_due_reminders
    end
  end

  private

  def send_document_deadline_reminders
    target_date = Date.current + 3.days
    DocumentRequest.includes(:document_requirement, :property, occupancy: :primary_resident)
      .where(status: %w[pending resubmission_required], due_date: ..target_date)
      .find_each do |req|
        next unless req.occupancy.status == "active"

        Notifications::DispatchService.notify!(
          user: req.occupancy.primary_resident,
          property: req.property,
          event_type: "document_deadline_reminder",
          title: "Document Reminder: #{req.document_requirement.name}",
          body: "Your document '#{req.document_requirement.name}' is due on #{req.due_date}.",
          idempotency_key: "doc_due_reminder:#{req.id}:#{Date.current}"
        )
      end
  end

  def send_bill_due_reminders
    target_date = Date.current + 3.days
    Billing.includes(:property, :primary_resident)
      .where(status: %w[issued partially_paid], due_date: ..target_date)
      .where("outstanding_paise > 0")
      .find_each do |bill|
        Notifications::DispatchService.notify!(
          user: bill.primary_resident,
          property: bill.property,
          event_type: "bill_due_reminder",
          title: "Bill Due Reminder: #{bill.bill_number}",
          body: "Bill #{bill.bill_number} has an outstanding balance due on #{bill.due_date}.",
          idempotency_key: "bill_due_reminder:#{bill.id}:#{Date.current}"
        )
      end
  end
end
