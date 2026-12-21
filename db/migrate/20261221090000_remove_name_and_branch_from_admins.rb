# 관리자의 이름과 지점은 연결된 회원(user_admins → users)의 것을 쓴다.
class RemoveNameAndBranchFromAdmins < ActiveRecord::Migration[8.1]
  def up
    drop_table :admin_translations
    remove_reference :admins, :branch
  end

  # 지워진 원래 이름은 되살릴 수 없어 회원의 이름과 지점으로 채운다.
  def down
    add_reference :admins, :branch
    execute <<~SQL
      UPDATE admins SET branch_id = COALESCE(
        (SELECT users.branch_id FROM users JOIN user_admins ON user_admins.user_id = users.id WHERE user_admins.admin_id = admins.id LIMIT 1),
        (SELECT MIN(id) FROM branches))
    SQL
    change_column_null :admins, :branch_id, false

    create_table :admin_translations do |t|
      t.references :admin, null: false
      t.string :locale, null: false, index: true
      t.timestamps null: false
      t.string :name
    end
    execute <<~SQL
      INSERT INTO admin_translations (admin_id, locale, name, created_at, updated_at)
      SELECT user_admins.admin_id, '#{I18n.default_locale}', users.name, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM user_admins JOIN users ON users.id = user_admins.user_id
    SQL
  end
end
