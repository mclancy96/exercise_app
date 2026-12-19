class Exercise < ApplicationRecord
  include Auditable

  has_many :routine_exercises, dependent: :restrict_with_error

  validates :name, presence: true
  has_many :routines, through: :routine_exercises
end
