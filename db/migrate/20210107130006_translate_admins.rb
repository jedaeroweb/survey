class TranslateAdmins < ActiveRecord::Migration[6.0]
    # 지금의 Admin 모델에는 번역되는 이름이 없으므로 당시 모습을 따로 둔다.
    class Admin < ActiveRecord::Base
        self.table_name = 'admins'
        translates :name
    end

    def change
        reversible do |dir|
            dir.up do
                Admin.create_translation_table!({ name: :string }, migrate_data: true)
                remove_column :admins, :name
            end

            dir.down do
                Admin.drop_translation_table! migrate_data: true
            end
        end
    end
end
