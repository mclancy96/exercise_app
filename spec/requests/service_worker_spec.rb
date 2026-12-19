require "rails_helper"

RSpec.describe "Service worker and installability", type: :request do
  it "serves the service worker without signing in, as JavaScript" do
    get pwa_service_worker_path
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/javascript")
    expect(response.body).to include("/offline.html", "/assets/")
  end

  it "never stores pages or other people's data: only static files are cached" do
    get pwa_service_worker_path
    navigation = response.body.split('request.mode === "navigate"').last
    expect(navigation).not_to include("put(")
    expect(response.body).to include('request.method !== "GET"')
  end

  it "serves the Home Screen manifest at /manifest and /manifest.json" do
    ["/manifest", "/manifest.json"].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to include("display" => "standalone")
    end
  end

  it "ships the offline page it falls back to" do
    html = Rails.public_path.join("offline.html").read
    expect(html).to include("Try again")
  end

  it "registers the worker from the app script, only in a secure context" do
    js = Rails.root.join("app/javascript/application.js").read
    expect(js).to include("isSecureContext", 'register("/service-worker"')
  end
end
