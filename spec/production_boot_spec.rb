require "rails_helper"
require "open3"
require "tmpdir"

# Starts the app the way the Docker image does and uses the cache, which backs the sign-in rate limit. Production once
# used a database cache whose table was never created, so every sign-in was a 500 that no test environment showed.
RSpec.describe "Production boot" do
  it "can use the cache that sign-in rate limiting relies on" do
    Dir.mktmpdir do |dir|
      env = { "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1",
              "DATABASE_PATH" => "#{dir}/production.sqlite3", "RUBYOPT" => nil }
      script = 'Rails.cache.write("probe", 1); Rails.cache.increment("count"); print Rails.cache.read("probe")'
      _out, prepare = Open3.capture2e(env, "bin/rails", "db:prepare", chdir: Rails.root.to_s)
      out, status = Open3.capture2e(env, "bin/rails", "runner", script, chdir: Rails.root.to_s)
      expect(prepare).to be_success
      expect(status).to be_success, out
      expect(out.lines.last.to_s).to end_with("1")
    end
  end
end
