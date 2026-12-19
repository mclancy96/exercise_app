# Stamps created_by / updated_by with the signed-in user (Current.user) on every save.
module Auditable
  extend ActiveSupport::Concern

  included do
    belongs_to :created_by, class_name: "User", optional: true
    belongs_to :updated_by, class_name: "User", optional: true

    before_create { self.created_by ||= Current.user }
    before_save { self.updated_by = Current.user if Current.user && (new_record? || changed?) }
  end
end
