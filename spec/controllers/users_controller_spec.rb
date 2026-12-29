require 'rails_helper'

describe UsersController, type: :controller do
  let!(:taro) { create(:user, name: 'Yamada Taro') }
  let!(:hanako) { create(:user, name: 'Suzuki Hanako') }

  describe "GET #index" do
    context "when signed in" do
      before { sign_in hanako }

      it "returns users whose name partially matches, ignoring case" do
        get :index, params: { user: { name: 'yamada t' } }
        expect(JSON.parse(response.body).map { |user| user['id'] }).to eq [taro.id]
      end

      it "returns only id and name" do
        get :index, params: { user: { name: 'Taro' } }
        expect(JSON.parse(response.body)).to eq [{ 'id' => taro.id, 'name' => 'Yamada Taro' }]
      end
    end

    it "requires sign in" do
      get :index, params: { user: { name: 'Taro' } }
      expect(response).to redirect_to new_user_session_path
    end
  end
end
