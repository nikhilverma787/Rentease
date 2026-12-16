class CuratedKnowledgeEntry < ApplicationRecord
  validates :slug, presence: true, uniqueness: true
  validates :category, presence: true
  validates :title, presence: true
  validates :content, presence: true

  scope :published, -> { where(published: true) }
end
