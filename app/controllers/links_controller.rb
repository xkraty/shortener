class LinksController < ApplicationController
  # Anyone can follow a short link — everything else requires an account.
  allow_unauthenticated_access only: %i[redirect]

  before_action :set_link, only: %i[redirect]
  before_action :set_own_link, only: %i[show edit update]

  def index
    @links = current_user.links.order(created_at: :desc)
  end

  def create
    @link = current_user.links.new(link_params)
    @link.generate_slug

    if @link.save
      streams = [
        turbo_stream.remove("links_empty_state"),
        turbo_stream.prepend("links_list_content", partial: "links/link", locals: { link: @link }),
        turbo_stream.update("url_form", partial: "links/form", locals: { link: Link.new }),
        turbo_stream.update("generated_link", partial: "links/generated_link", locals: { link: @link })
      ]

      # Keep the homepage at its recent-links count: drop the card that just fell off and reveal "View all".
      if (dropped = current_user.links.order(created_at: :desc).offset(HomeController::RECENT_LINKS_COUNT).first)
        streams << turbo_stream.remove(dropped)
        streams << turbo_stream.replace("view_all_links", partial: "home/view_all_link", locals: { visible: true })
      end

      render turbo_stream: streams
    else
      render turbo_stream: turbo_stream.update("url_form", partial: "links/form", locals: { link: @link })
    end
  end

  # Renders the link card alone; the inline title editor's "Cancel" lands here.
  def show
    render partial: "links/link", locals: { link: @link }
  end

  def edit
  end

  def update
    if @link.update(title_params)
      render partial: "links/link", locals: { link: @link }
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def redirect
    @link.increment!(:clicks)

    redirect_to @link.original_url, allow_other_host: true, status: :moved_permanently
  end

  private

  def link_params
    params.require(:link).permit(:original_url, :title)
  end

  # Only the title is editable after creation: changing the URL would silently
  # repoint a short link that may already be shared.
  def title_params
    params.require(:link).permit(:title)
  end

  def set_link
    @link = Link.find_by!(slug: params[:slug])
  end

  def set_own_link
    @link = current_user.links.find(params[:id])
  end
end
