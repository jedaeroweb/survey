class Admin::OperatorsController < Admin::AdminController
    include AdminEnableToggle
    before_action :set_operator, only: [:show, :edit, :update, :destroy]

    def initialize(*params)
        super(*params)

        @category = t(:menu_user)
        @sub_menu = t(:submenu_operator)
        @controller_name = t('activerecord.models.operator')
    end

    # GET /operators
    # GET /operators.json
    def index
        @operators = Operator.includes(:user, :roles).order('admins.id desc').page(params[:page]).per(10)

        respond_to do |format|
            format.html # index.html.erb
            format.json { render json: @operators }
        end
    end

    def show; end

    # GET /operators/new
    # GET /operators/new.json
    def new
        @operator = Operator.new

        respond_to do |format|
            format.html # new.html.erb
            format.json { render json: @operator }
        end
    end

    # GET /operators/1/edit
    def edit; end

    # POST /operators
    # POST /operators.json
    def create
        @operator = Operator.new(operator_params)

        respond_to do |format|
            if @operator.save
                format.html { redirect_to admin_operator_path(@operator), notice: @controller_name + t(:message_success_insert) }
                format.json { render json: @operator, status: :created, location: @operator }
            else
                format.html { render action: 'new' }
                format.json { render json: @operator.errors, status: :unprocessable_entity }
            end
        end
    end

    # PUT /operators/1
    # PUT /operators/1.json
    def update
        respond_to do |format|
            if @operator.update(operator_params)
                format.html { redirect_to admin_operator_path(@operator), notice: @controller_name + t(:message_success_update) }
                format.json { head :no_content }
            else
                format.html { render action: 'edit' }
                format.json { render json: @operator.errors, status: :unprocessable_entity }
            end
        end
    end

    # DELETE /operators/1
    # DELETE /operators/1.json
    def destroy
        # 관리자가 아무도 남지 않는 일을 막는다.
        if @operator.id == current_admin.id
            return redirect_to admin_operators_path, alert: t('auth.operators.cannot_delete_self'), status: :see_other
        end

        @operator.destroy

        respond_to do |format|
            format.html { redirect_to admin_operators_path, status: :see_other }
            format.json { head :no_content }
        end
    end

    # 자기 자신을 꺼서 관리자 화면에서 쫓겨나는 일을 막는다.
    def toggle_enable
        return head :forbidden if params[:id].to_i == current_admin.id

        super
    end

    private

    # Use callbacks to share common setup or constraints between actions.
    def set_operator
        @operator = Operator.find(params[:id])
    end

    # Never trust parameters from the scary internet, only allow the white list through.
    def operator_params
        permitted = params.fetch(:operator, {}).permit(:email, :role_id, :enable)
        # 이메일은 등록할 때만 정하고, 자기 자신의 역할과 사용여부는 바꿀 수 없다.
        permitted = permitted.except(:email) if params[:id]
        permitted = permitted.except(:role_id, :enable) if params[:id].to_i == current_admin.id
        permitted
    end
end
