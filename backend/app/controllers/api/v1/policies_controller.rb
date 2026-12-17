module Api
  module V1
    class PoliciesController < ApplicationController
      around_action :with_tenant_context

      def index
        policies = policy_scope(Policy).includes(:current_version, :policy_versions).order(updated_at: :desc)
        acks_by_version = if current_user.primary_resident? && current_occupancy.present?
          PolicyAcknowledgement.where(occupancy_id: current_occupancy.id, user_id: current_user.id).pluck(:policy_version_id, :acknowledged_at).to_h
        else
          {}
        end

        render_success(policies.map { |p| serialize_policy(p, acks_by_version) })
      end

      def show
        policy = policy_scope(Policy).includes(:current_version, :policy_versions).find(params[:id])
        authorize policy
        acks_by_version = if current_user.primary_resident? && current_occupancy.present?
          PolicyAcknowledgement.where(occupancy_id: current_occupancy.id, user_id: current_user.id).pluck(:policy_version_id, :acknowledged_at).to_h
        else
          {}
        end
        render_success(serialize_policy(policy, acks_by_version))
      end

      def create
        policy_attrs = params.require(:policy).permit(:title, :category, :requires_acknowledgement, :body, :effective_date)
        policy = Policy.new(
          property: current_property,
          title: policy_attrs[:title],
          category: policy_attrs[:category].presence || "general",
          requires_acknowledgement: policy_attrs.key?(:requires_acknowledgement) ? ActiveModel::Type::Boolean.new.cast(policy_attrs[:requires_acknowledgement]) : true,
          status: "draft",
          created_by: current_user
        )
        authorize policy

        ActiveRecord::Base.transaction do
          policy.save!
          version = PolicyVersion.create!(
            property: current_property,
            policy: policy,
            version_number: 1,
            title: policy.title,
            body: policy_attrs.require(:body),
            effective_date: policy_attrs[:effective_date].present? ? Date.parse(policy_attrs[:effective_date].to_s) : Date.current
          )
          policy.update!(current_version: version)
        end

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "policy_created",
          resource_type: "Policy",
          resource_id: policy.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_policy(policy.reload), status: :created)
      end

      def update
        policy = policy_scope(Policy).find(params[:id])
        authorize policy
        attrs = params.require(:policy).permit(:title, :category, :requires_acknowledgement, :body, :effective_date)

        ActiveRecord::Base.transaction do
          policy.update!(
            title: attrs[:title].presence || policy.title,
            category: attrs[:category].presence || policy.category,
            requires_acknowledgement: attrs.key?(:requires_acknowledgement) ? ActiveModel::Type::Boolean.new.cast(attrs[:requires_acknowledgement]) : policy.requires_acknowledgement
          )

          latest = policy.policy_versions.first
          if latest.present? && latest.published_at.nil?
            latest.update!(
              title: policy.title,
              body: attrs[:body].presence || latest.body,
              effective_date: attrs[:effective_date].present? ? Date.parse(attrs[:effective_date].to_s) : latest.effective_date
            )
          elsif attrs[:body].present?
            next_num = (latest&.version_number || 0) + 1
            PolicyVersion.create!(
              property: current_property,
              policy: policy,
              version_number: next_num,
              title: policy.title,
              body: attrs[:body],
              effective_date: attrs[:effective_date].present? ? Date.parse(attrs[:effective_date].to_s) : Date.current
            )
          end
        end

        render_success(serialize_policy(policy.reload))
      end

      def publish
        policy = policy_scope(Policy).find(params[:id])
        authorize policy, :publish?

        publish_params = params.fetch(:policy, {}).permit(:title, :body, :effective_date)
        published = Policies::PublishService.call(
          actor: current_user,
          policy: policy,
          title: publish_params[:title],
          body: publish_params[:body],
          effective_date: publish_params[:effective_date].present? ? Date.parse(publish_params[:effective_date].to_s) : nil,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_policy(published))
      end

      def archive
        policy = policy_scope(Policy).find(params[:id])
        authorize policy, :archive?
        policy.update!(status: "archived")
        render_success(serialize_policy(policy))
      end

      def versions
        policy = policy_scope(Policy).includes(:policy_versions).find(params[:id])
        authorize policy, :versions?
        render_success(policy.policy_versions.map do |v|
          {
            id: v.id,
            version_number: v.version_number,
            title: v.title,
            body: v.body,
            effective_date: v.effective_date.iso8601,
            published_at: v.published_at&.iso8601
          }
        end)
      end

      def acknowledge
        policy = policy_scope(Policy).find(params[:id])
        authorize policy, :acknowledge?

        unless current_occupancy&.status == "active"
          render_error(code: "inactive_occupancy", message: "An active occupancy is required to acknowledge policies.", status: :unprocessable_entity)
          return
        end

        version = policy.current_version
        unless version
          render_error(code: "no_published_version", message: "Policy has no published version.", status: :unprocessable_entity)
          return
        end

        ack = PolicyAcknowledgement.find_or_create_by!(
          property: current_property,
          policy_version: version,
          occupancy: current_occupancy,
          user: current_user
        ) do |a|
          a.acknowledged_at = Time.current
          a.ip_address = request.remote_ip
        end

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "policy_acknowledged",
          resource_type: "PolicyVersion",
          resource_id: version.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success({ policy_id: policy.id, policy_version_id: version.id, acknowledged_at: ack.acknowledged_at.iso8601 })
      end

      private

      def serialize_policy(p, acks_by_version = {})
        ver = p.current_version
        {
          id: p.id,
          property_id: p.property_id,
          title: p.title,
          category: p.category,
          status: p.status,
          requires_acknowledgement: p.requires_acknowledgement,
          current_version: ver && {
            id: ver.id,
            version_number: ver.version_number,
            title: ver.title,
            body: ver.body,
            effective_date: ver.effective_date.iso8601,
            published_at: ver.published_at&.iso8601,
            acknowledged_at: acks_by_version[ver.id]&.iso8601
          },
          versions_count: p.policy_versions.size,
          updated_at: p.updated_at.iso8601
        }
      end
    end
  end
end
