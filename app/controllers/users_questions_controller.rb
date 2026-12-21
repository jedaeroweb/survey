class UsersQuestionsController < ApplicationController
    before_action :require_authentication
    before_action :set_users_questions, only: [ :edit, :update ]

    def new
        @users_question = UsersQuestion.new
        @question = Question.find(params[:question_id])

        total_var
    end

    # GET /user_answers/1/edit
    def edit
        @question = @users_question.question
        total_var
    end

    # POST /user_answers
    # POST /user_answers.json
    def create
        total_var

        # unless params[:users_question][:users_questions_answers_attributes].present?
        #    respond_to do |format|
        #        format.html { redirect_back fallback_location: root_path, alert: t(:not_submit_user_id) }
        #        format.json { head :no_content }
        #    end
        #    return false
        # end

        @users_question = UsersQuestion.new(users_questions_params)
        respond_to do |format|
            if @users_question.save

                if get_next_question_id
                    format.html { redirect_to question_path(get_next_question_id) }
                    format.json { render json: @users_question, status: :created, location: @users_question }
                else
                    format.html { redirect_to questions_complete_path }
                    format.json { render json: @users_question, status: :created, location: @users_question }
                end
            else
                format.html { redirect_back fallback_location: root_path, alert: t(:not_submit_answer_id) }
                format.json { render json: @users_question.errors, status: :unprocessable_entity }
            end
        end
    end

    # PATCH/PUT /user_answers/1
    # PATCH/PUT /user_answers/1.json
    def update
        respond_to do |format|
            if replace_answers
                format.html { redirect_to question_category_path(@users_question.question.question_category), notice: t('activerecord.models.users_question') + t(:message_success_update) }
                format.json { render :show, status: :ok, location: @users_question }
            else
                @question = @users_question.question
                total_var
                flash.now[:alert] = t(:not_submit_answer_id)
                format.html { render :edit, status: :unprocessable_entity }
                format.json { render json: @users_question.errors, status: :unprocessable_entity }
            end
        end
    end

    private

    # 답변을 바꾸면 딸린 하위 답변과 직접 입력도 달라지므로, 고치지 않고 새로 저장한다. 실패하면 되돌린다.
    def replace_answers
        saved = false
        UsersQuestion.transaction do
            @users_question.users_questions_answers.destroy_all
            saved = @users_question.update(users_questions_params.except(:id, :question_id))
            raise ActiveRecord::Rollback unless saved
        end
        saved
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_users_questions
        @users_question = current_user.users_questions.find(params[:id])
    end

    # Never trust parameters from the scary internet, only allow the white list through.
    def users_questions_params
        params.require(:users_question).permit(:id, :question_id, answer_ids: [], users_questions_answers_attributes: [:id, :users_questions_id, :answer_id, users_questions_answers_custom_answers_attributes: [:id, :users_questions_answer_id, :title, :enable], users_questions_answers_sub_questions_attributes: [:id, :users_questions_answer_id, :sub_question_id, users_questions_answers_sub_questions_sub_answers_attributes: [:id, :users_questions_answers_sub_question_id, :sub_answer_id, users_questions_answers_sub_questions_sub_answers_custom_answers_attributes: [:id, :users_questions_sub_questions_sub_answer_id, :title, :enable]]]]).merge(user_id: current_user.id)
    end
end
