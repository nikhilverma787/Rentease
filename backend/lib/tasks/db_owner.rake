namespace :rentease do
  desc "Grant table and sequence permissions to the non-owner rentease_app role"
  task grant_app_permissions: :environment do
    app_role = ENV.fetch("RENTEASE_APP_DB_USER", "rentease_app")
    owner_role = ENV.fetch("RENTEASE_OWNER_DB_USER", "rails")
    conn = ActiveRecord::Base.connection

    current_db_user = conn.select_value("SELECT current_user")
    if current_db_user == app_role
      puts "Skipping rentease:grant_app_permissions (connected as non-owner #{app_role})."
      next
    end

    conn.execute("GRANT USAGE ON SCHEMA public TO #{conn.quote_column_name(app_role)};")
    conn.execute("GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO #{conn.quote_column_name(app_role)};")
    conn.execute("GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO #{conn.quote_column_name(app_role)};")
    conn.execute(<<~SQL)
      ALTER DEFAULT PRIVILEGES FOR ROLE #{conn.quote_column_name(owner_role)} IN SCHEMA public
        GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO #{conn.quote_column_name(app_role)};
      ALTER DEFAULT PRIVILEGES FOR ROLE #{conn.quote_column_name(owner_role)} IN SCHEMA public
        GRANT USAGE, SELECT ON SEQUENCES TO #{conn.quote_column_name(app_role)};
    SQL

    if conn.table_exists?("audit_logs")
      conn.execute("REVOKE UPDATE, DELETE ON audit_logs FROM #{conn.quote_column_name(app_role)};")
    end
  end
end

%w[db:migrate db:structure:load db:schema:load db:prepare].each do |task_name|
  if Rake::Task.task_defined?(task_name)
    Rake::Task[task_name].enhance do
      Rake::Task["rentease:grant_app_permissions"].invoke
    end
  end
end

if Rake::Task.task_defined?("db:structure:dump")
  Rake::Task["db:structure:dump"].enhance do
    structure_file = Rails.root.join("db/structure.sql")
    if File.exist?(structure_file)
      content = File.read(structure_file)
      cleaned = content.gsub(/^SET transaction_timeout = 0;\n/, "")
      File.write(structure_file, cleaned) if cleaned != content
    end
  end
end
