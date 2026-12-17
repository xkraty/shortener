require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  def setup
    @user = User.create!(email_address: "chris@example.com", password: "supersecretpass")
    @other_user = User.create!(email_address: "other@example.com", password: "supersecretpass")
    @link = @other_user.links.create!(original_url: "https://example.com", slug: "other1")
  end

  def sign_in_as(user)
    post session_path, params: { email_address: user.email_address, password: "supersecretpass" }
  end

  test "home shows a landing page when signed out" do
    get root_path

    assert_response :success
    assert_select "a[href=?]", new_session_path
    assert_select "a[href=?]", new_registration_path
  end

  test "home only shows the current user's links" do
    own_link = @user.links.create!(original_url: "https://example.com", slug: "mine12")
    sign_in_as(@user)

    get root_path

    assert_response :success
    assert_match own_link.slug, response.body
    assert_no_match @link.slug, response.body
  end

  test "home shows a link's title" do
    @user.links.create!(original_url: "https://example.com", slug: "titled", title: "Reading list")
    sign_in_as(@user)

    get root_path

    assert_match "Reading list", response.body
  end

  test "home shows only the most recent links and a View all link when there are more" do
    links = 6.times.map { |i| @user.links.create!(original_url: "https://example.com/#{i}", slug: "rec00#{i}", created_at: i.hours.ago) }
    sign_in_as(@user)

    get root_path

    links.first(5).each { |link| assert_match link.slug, response.body }
    assert_no_match links.last.slug, response.body
    assert_select "a#view_all_links[href=?]:not(.hidden)", links_path
  end

  test "home hides View all when every link already fits" do
    @user.links.create!(original_url: "https://example.com", slug: "only01")
    sign_in_as(@user)

    get root_path

    assert_select "a#view_all_links.hidden"
  end
end
