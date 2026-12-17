class AddTitleToLinks < ActiveRecord::Migration[8.1]
  def change
    # Optional, user-facing label for a link; nil when the user doesn't set one.
    add_column :links, :title, :string
  end
end
