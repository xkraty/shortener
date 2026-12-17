class HomeController < ApplicationController
  RECENT_LINKS_COUNT = 5

  # Signed-out visitors get the landing page; signed-in users get the shortener.
  allow_unauthenticated_access only: %i[show]

  def show
    return render :landing unless authenticated?

    @recent_links = current_user.links.order(created_at: :desc).limit(RECENT_LINKS_COUNT)
    @more_links = current_user.links.count > RECENT_LINKS_COUNT
  end
end
