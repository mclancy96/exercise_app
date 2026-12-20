require "rails_helper"

RSpec.describe "User management screens", type: :request do
  let!(:admin) { make_user(username: "boss", admin: true) }
  let!(:sam) { make_user(username: "sam") }

  before { sign_in(admin) }

  it "lists everyone as tappable rows with Admin and You badges, in the app's own styling" do
    get admin_users_path
    doc = Nokogiri::HTML(response.body)
    rows = doc.css("a.user-row")
    expect(rows.map { |r| r.at_css("strong").text }).to match_array(%w[boss sam])
    expect(rows.map { |r| r["href"] }).to include(edit_admin_user_path(sam))
    boss = rows.find { |r| r.at_css("strong").text == "boss" }
    expect(boss.css(".pill").map(&:text)).to eq(%w[Admin You])
    expect(doc.at_css("a.btn-primary")["href"]).to eq(new_admin_user_path)
    # No Playbook cards or buttons, which stayed light and unreadable in dark mode.
    expect(response.body).not_to include("pb_card_kit", "pb_button_kit")
  end

  it "uses labelled fields and a checkbox for the admin flag" do
    get new_admin_user_path
    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".field label").map(&:text)).to eq(["Username", "Email (for password resets)",
                                                       "Password (8+ characters)", "Confirm password"])
    expect(doc.css(".field label").map { |l| l["for"] }).to all(satisfy { |id| doc.at_css("##{id}") })
    expect(doc.at_css(".check-row input[type=checkbox]")["name"]).to eq("user[admin]")
  end

  it "offers delete for other users but not for yourself" do
    get edit_admin_user_path(sam)
    expect(response.body).to include("Delete sam")
    get edit_admin_user_path(admin)
    expect(response.body).not_to include("Delete boss")
  end

  it "shows what's wrong with a bad form as readable text" do
    post admin_users_path, params: { user: { username: "x", email: "bad", password: "short" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(Nokogiri::HTML(response.body).at_css(".form-error").text).to be_present
  end
end
