require "test_helper"

class LinksControllerTest < ActionDispatch::IntegrationTest
  def setup
    @user = User.create!(email_address: "chris@example.com", password: "supersecretpass")
    @other_user = User.create!(email_address: "other@example.com", password: "supersecretpass")
    @link = @other_user.links.create!(original_url: "https://example.com", slug: "other1")
  end

  def sign_in_as(user)
    post session_path, params: { email_address: user.email_address, password: "supersecretpass" }
  end

  test "create requires sign-in" do
    post links_path, params: { link: { original_url: "https://example.com" } }

    assert_redirected_to new_session_path
  end

  test "create assigns the new link to the current user" do
    sign_in_as(@user)

    assert_difference "@user.links.count", 1 do
      post links_path, params: { link: { original_url: "https://example.com" } }
    end
  end

  test "redirect works without signing in and counts a click" do
    assert_difference "@link.reload.clicks", 1 do
      get short_path(@link.slug)
    end

    assert_redirected_to @link.original_url
  end

  test "create saves an optional title" do
    sign_in_as(@user)

    post links_path, params: { link: { original_url: "https://example.com", title: "My blog post" } }

    assert_equal "My blog post", @user.links.last.title
  end

  test "edit shows the title form for your own link" do
    link = @user.links.create!(original_url: "https://example.com", slug: "edit01", title: "Old")
    sign_in_as(@user)

    get edit_link_path(link)

    assert_response :success
    assert_select "input[name=?][value=?]", "link[title]", "Old"
  end

  test "update changes the title of a previous link" do
    link = @user.links.create!(original_url: "https://example.com", slug: "edit02")
    sign_in_as(@user)

    patch link_path(link), params: { link: { title: "New title" } }

    assert_response :success
    assert_equal "New title", link.reload.title
    assert_match "New title", response.body
  end

  test "update with a blank title removes it" do
    link = @user.links.create!(original_url: "https://example.com", slug: "edit03", title: "Old")
    sign_in_as(@user)

    patch link_path(link), params: { link: { title: "  " } }

    assert_nil link.reload.title
  end

  test "update ignores changes to the original URL" do
    link = @user.links.create!(original_url: "https://example.com", slug: "edit04")
    sign_in_as(@user)

    patch link_path(link), params: { link: { title: "T", original_url: "https://evil.example" } }

    assert_equal "https://example.com", link.reload.original_url
  end

  test "update re-renders the form when the title is too long" do
    link = @user.links.create!(original_url: "https://example.com", slug: "edit05", title: "Old")
    sign_in_as(@user)

    patch link_path(link), params: { link: { title: "a" * 256 } }

    assert_response :unprocessable_entity
    assert_equal "Old", link.reload.title
  end

  test "cannot edit or update another user's link" do
    sign_in_as(@user)

    get edit_link_path(@link)
    assert_response :not_found

    patch link_path(@link), params: { link: { title: "Hijacked" } }
    assert_response :not_found
    assert_nil @link.reload.title
  end

  test "update requires sign-in" do
    patch link_path(@link), params: { link: { title: "Nope" } }

    assert_redirected_to new_session_path
  end

  test "index requires sign-in" do
    get links_path

    assert_redirected_to new_session_path
  end

  test "index lists every one of your links, not just the recent ones" do
    links = 7.times.map { |i| @user.links.create!(original_url: "https://example.com/#{i}", slug: "all00#{i}") }
    sign_in_as(@user)

    get links_path

    assert_response :success
    links.each { |link| assert_match link.slug, response.body }
    assert_no_match @link.slug, response.body
  end

  test "create removes the oldest card from the homepage and reveals View all once past the recent count" do
    oldest = @user.links.create!(original_url: "https://example.com/0", slug: "old000", created_at: 1.day.ago)
    4.times { |i| @user.links.create!(original_url: "https://example.com/#{i}", slug: "new00#{i}") }
    sign_in_as(@user)

    post links_path, params: { link: { original_url: "https://example.com/new" } }

    assert_match %(<turbo-stream action="remove" target="#{ActionView::RecordIdentifier.dom_id(oldest)}">), response.body
    assert_match %(<turbo-stream action="replace" target="view_all_links">), response.body
  end

  test "create leaves the homepage list alone while under the recent count" do
    sign_in_as(@user)

    post links_path, params: { link: { original_url: "https://example.com/new" } }

    assert_no_match "view_all_links", response.body
  end
end
