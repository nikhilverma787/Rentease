module Documents
  class GenerateRequestsService
    def self.call_for_requirement!(requirement:)
      return [] unless requirement.status == "active"

      created = []
      Occupancy.includes(:unit, :family_members, :primary_resident).where(property_id: requirement.property_id).find_each do |occ|
        next unless requirement.applies_to_occupancy?(occ)

        created.concat(ensure_requests_for(requirement: requirement, occupancy: occ))
      end
      created
    end

    def self.call_for_occupancy!(occupancy:)
      created = []
      DocumentRequirement.active.where(property_id: occupancy.property_id).find_each do |req|
        next unless req.applies_to_occupancy?(occupancy)

        created.concat(ensure_requests_for(requirement: req, occupancy: occupancy))
      end
      created
    end

    def self.call_for_family_member!(family_member:)
      occupancy = family_member.occupancy
      created = []
      DocumentRequirement.active.where(property_id: occupancy.property_id, target_type: "family_member").find_each do |req|
        next unless req.applies_to_occupancy?(occupancy)

        request_record = DocumentRequest.find_or_create_by!(
          property_id: occupancy.property_id,
          document_requirement_id: req.id,
          occupancy_id: occupancy.id,
          target_type: "family_member",
          target_family_member_id: family_member.id,
          target_user_id: nil
        ) do |r|
          r.due_date = req.deadline
          r.status = "pending"
        end
        created << request_record if request_record.previously_new_record?
      end
      created
    end

    def self.ensure_requests_for(requirement:, occupancy:)
      created = []
      case requirement.target_type
      when "primary_resident"
        req = DocumentRequest.find_or_create_by!(
          property_id: occupancy.property_id,
          document_requirement_id: requirement.id,
          occupancy_id: occupancy.id,
          target_type: "primary_resident",
          target_user_id: occupancy.primary_resident_id,
          target_family_member_id: nil
        ) do |r|
          r.due_date = requirement.deadline
          r.status = "pending"
        end
        created << req if req.previously_new_record?
      when "household"
        req = DocumentRequest.find_or_create_by!(
          property_id: occupancy.property_id,
          document_requirement_id: requirement.id,
          occupancy_id: occupancy.id,
          target_type: "household",
          target_user_id: nil,
          target_family_member_id: nil
        ) do |r|
          r.due_date = requirement.deadline
          r.status = "pending"
        end
        created << req if req.previously_new_record?
      when "family_member"
        occupancy.family_members.active.each do |fm|
          req = DocumentRequest.find_or_create_by!(
            property_id: occupancy.property_id,
            document_requirement_id: requirement.id,
            occupancy_id: occupancy.id,
            target_type: "family_member",
            target_family_member_id: fm.id,
            target_user_id: nil
          ) do |r|
            r.due_date = requirement.deadline
            r.status = "pending"
          end
          created << req if req.previously_new_record?
        end
      end
      created
    end
  end
end
