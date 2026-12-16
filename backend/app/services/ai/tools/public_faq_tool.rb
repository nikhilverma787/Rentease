module Ai
  module Tools
    class PublicFaqTool < RubyLLM::Tool
      description "Search curated public RentEase product FAQs and general rental terminology (no private property or resident data)."
      parameter :query, type: :string, description: "Search keyword or topic", required: true

      def execute(query:)
        term = "%#{ActiveRecord::Base.sanitize_sql_like(query.to_s.strip.downcase)}%"
        entries = CuratedKnowledgeEntry.published
          .where("LOWER(title) LIKE ? OR LOWER(content) LIKE ? OR LOWER(category) LIKE ?", term, term, term)
          .limit(5)

        if entries.empty?
          entries = CuratedKnowledgeEntry.published.limit(3)
        end

        {
          entries: entries.map { |e| { slug: e.slug, category: e.category, title: e.title, content: e.content } }
        }
      end
    end
  end
end
